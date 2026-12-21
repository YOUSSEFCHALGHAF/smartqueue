from django.db import transaction
from django.db.models import Max
from rest_framework import mixins, viewsets, status
from rest_framework.decorators import action
from rest_framework.response import Response

from .models import Commerce, FileAttente, Ticket
from .permissions import IsCommercantOrReadOnly, IsOwnerOrReadOnly
from .serializers import CommerceSerializer, FileAttenteSerializer, TicketSerializer
from .realtime import broadcast_file

class CommerceViewSet(viewsets.ModelViewSet):
    queryset = Commerce.objects.all()
    serializer_class = CommerceSerializer
    permission_classes = [IsCommercantOrReadOnly, IsOwnerOrReadOnly]

    def get_queryset(self):
        qs = super().get_queryset()
        if self.request.query_params.get("mine") == "true":
            qs = qs.filter(proprietaire=self.request.user)
        categorie = self.request.query_params.get("categorie")
        return qs.filter(categorie=categorie) if categorie else qs

    def perform_create(self, serializer):
        serializer.save(proprietaire=self.request.user)


class FileAttenteViewSet(viewsets.ModelViewSet):
    queryset = FileAttente.objects.select_related("commerce")
    serializer_class = FileAttenteSerializer
    permission_classes = [IsCommercantOrReadOnly, IsOwnerOrReadOnly]

    def get_queryset(self):
        qs = super().get_queryset()
        commerce = self.request.query_params.get("commerce")
        return qs.filter(commerce_id=commerce) if commerce else qs

        def perform_update(self, serializer):
            super().perform_update(serializer)
        broadcast_file(serializer.instance)      # statut ou prise de ticket modifiés

    @action(detail=True, methods=["post"])
    def suivant(self, request, pk=None):
        """Termine le ticket en cours et appelle le suivant."""
        file = self.get_object()
        with transaction.atomic():
            file.tickets.filter(statut=Ticket.Statut.APPELE).update(statut=Ticket.Statut.TRAITE)
            ticket = (file.tickets.select_for_update()
                      .filter(statut=Ticket.Statut.EN_ATTENTE)
                      .order_by("numero").first())
            if ticket is not None:
                ticket.statut = Ticket.Statut.APPELE
                ticket.save(update_fields=["statut"])
            transaction.on_commit(lambda: broadcast_file(file))

        if ticket is None:
            return Response({"detail": "Aucun ticket en attente."})
        return Response(TicketSerializer(ticket).data)


class TicketViewSet(mixins.CreateModelMixin, mixins.ListModelMixin,
                    mixins.RetrieveModelMixin, viewsets.GenericViewSet):
    serializer_class = TicketSerializer

    def get_queryset(self):
        user = self.request.user
        qs = Ticket.objects.select_related("file__commerce")
        if user.role == "client":
            qs = qs.filter(client=user)
        elif user.role == "commercant":
            qs = qs.filter(file__commerce__proprietaire=user)
        statut = self.request.query_params.get("statut")
        return qs.filter(statut=statut) if statut else qs.order_by("-date_creation")

    def create(self, request, *args, **kwargs):
        if request.user.role != "client":
            return Response({"detail": "Réservé aux clients."}, status=status.HTTP_403_FORBIDDEN)

        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        file_id = serializer.validated_data["file"].id

        with transaction.atomic():
            # verrouille la ligne de la file : deux requêtes simultanées passent l'une après l'autre
            file = FileAttente.objects.select_for_update().get(pk=file_id)

            if file.statut != FileAttente.Statut.ACTIF or not file.prise_ticket_distance:
                return Response({"detail": "La prise de ticket est désactivée pour cette file."},
                                status=status.HTTP_400_BAD_REQUEST)

            deja = Ticket.objects.filter(
                file=file, client=request.user,
                statut__in=[Ticket.Statut.EN_ATTENTE, Ticket.Statut.APPELE],
            ).exists()
            if deja:
                return Response({"detail": "Vous avez déjà un ticket actif dans cette file."},
                                status=status.HTTP_400_BAD_REQUEST)

            dernier = Ticket.objects.filter(file=file).aggregate(m=Max("numero"))["m"] or 0
            ticket = Ticket.objects.create(file=file, client=request.user, numero=dernier + 1)
            transaction.on_commit(lambda: broadcast_file(file))

        return Response(self.get_serializer(ticket).data, status=status.HTTP_201_CREATED)

    @action(detail=True, methods=["post"])
    def annuler(self, request, pk=None):
        ticket = self.get_object()
        if ticket.client != request.user:
            return Response({"detail": "Ce ticket n'est pas le vôtre."}, status=status.HTTP_403_FORBIDDEN)
        if ticket.statut != Ticket.Statut.EN_ATTENTE:
            return Response({"detail": "Seul un ticket en attente peut être annulé."},
                            status=status.HTTP_400_BAD_REQUEST)
        ticket.statut = Ticket.Statut.ANNULE
        ticket.save(update_fields=["statut"])
        broadcast_file(ticket.file)
        return Response(self.get_serializer(ticket).data)  