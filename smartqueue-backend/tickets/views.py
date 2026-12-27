from datetime import timedelta

from django.db.models import Avg, Count, F
from django.db.models.functions import TruncDate
from django.shortcuts import get_object_or_404
from django.utils import timezone
from rest_framework import generics, request, viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import ValidationError
from rest_framework.response import Response
from rest_framework.views import APIView

from accounts.models import User
from accounts.permissions import EstAdmin, EstClient, EstCommercant

from . import services
from .models import Commerce, FileAttente, Notification, Ticket
from .serializers import (
    CommerceAdminSerializer, CommerceSerializer, FileAttenteSerializer,
    NotificationSerializer, TicketSerializer,
)
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import DeviceToken, Notification
from .geo import verifier_distance
S = Ticket.Statut


# ---------- Client ----------
class CommerceListView(generics.ListAPIView):
    serializer_class = CommerceSerializer

    def get_queryset(self):
        qs = Commerce.objects.filter(statut=Commerce.Statut.VALIDE).prefetch_related("files")
        categorie = self.request.query_params.get("categorie")
        q = self.request.query_params.get("q")
        if categorie:
            qs = qs.filter(categorie__iexact=categorie)
        if q:
            qs = qs.filter(nom__icontains=q)
        return qs.order_by("nom")


class CommerceDetailView(generics.RetrieveAPIView):
    serializer_class = CommerceSerializer
    queryset = Commerce.objects.filter(statut=Commerce.Statut.VALIDE)


class CreerTicketView(APIView):
    permission_classes = [EstClient]

    def post(self, request, file_id):
        file = get_object_or_404(
            FileAttente.objects.select_related("commerce"), pk=file_id
        )
        # ... la file est déjà chargée dans la variable `file` ...
        verifier_distance(file.commerce, request.data)
        ticket = services.creer_ticket(file_id, request.user)
        return Response(TicketSerializer(ticket).data, status=201)


class MesTicketsView(generics.ListAPIView):
    serializer_class = TicketSerializer
    permission_classes = [EstClient]

    def get_queryset(self):
        return (
            Ticket.objects.filter(client=self.request.user)
            .select_related("file__commerce", "client")
            .order_by("-date_creation")
        )


class TicketDetailView(generics.RetrieveAPIView):
    serializer_class = TicketSerializer
    permission_classes = [EstClient]

    def get_queryset(self):
        return Ticket.objects.filter(client=self.request.user)


class AnnulerTicketView(APIView):
    permission_classes = [EstClient]

    def post(self, request, pk):
        ticket = get_object_or_404(Ticket, pk=pk, client=request.user)
        services.annuler_ticket(ticket)
        return Response(TicketSerializer(ticket).data)


class MesNotificationsView(generics.ListAPIView):
    serializer_class = NotificationSerializer

    def get_queryset(self):
        return Notification.objects.filter(utilisateur=self.request.user)


# ---------- Commerçant ----------
class MonCommerceView(APIView):
    permission_classes = [EstCommercant]

    def get(self, request):
        commerce = getattr(request.user, "commerce", None)
        if not commerce:
            return Response({"detail": "Aucun commerce enregistré."}, status=404)
        return Response(CommerceSerializer(commerce).data)

    def post(self, request):
        if getattr(request.user, "commerce", None):
            raise ValidationError("Vous avez déjà un commerce.")
        serializer = CommerceSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save(proprietaire=request.user)  # statut = en_attente de validation
        return Response(serializer.data, status=201)


class FileCommercantViewSet(viewsets.ModelViewSet):
    serializer_class = FileAttenteSerializer
    permission_classes = [EstCommercant]

    def get_queryset(self):
        return FileAttente.objects.filter(commerce__proprietaire=self.request.user)

    def perform_create(self, serializer):
        commerce = getattr(self.request.user, "commerce", None)
        if not commerce:
            raise ValidationError("Créez d'abord votre commerce.")
        if commerce.statut != Commerce.Statut.VALIDE:
            raise ValidationError("Votre commerce doit être validé par un administrateur.")
        serializer.save(commerce=commerce)

    def perform_update(self, serializer):
        file = serializer.save()
        services.diffuser_etat(file)  # prévisions ou prise à distance modifiées

    @action(detail=True, methods=["get"])
    def tickets(self, request, pk=None):
        file = self.get_object()
        actifs = file.tickets.filter(statut__in=[S.EN_ATTENTE, S.EN_COURS]).select_related(
            "client", "file__commerce"
        )
        return Response(TicketSerializer(actifs, many=True).data)

    @action(detail=True, methods=["post"])
    def suivant(self, request, pk=None):
        ticket = services.ticket_suivant(self.get_object())
        if ticket is None:
            return Response({"detail": "Aucun ticket en attente."})
        return Response(TicketSerializer(ticket).data)


class AnnulerTicketCommercantView(APIView):
    permission_classes = [EstCommercant]

    def post(self, request, pk):
        ticket = get_object_or_404(Ticket, pk=pk, file__commerce__proprietaire=request.user)
        services.annuler_ticket(ticket)
        return Response(TicketSerializer(ticket).data)


# ---------- Administrateur ----------
class CommerceAdminViewSet(viewsets.ModelViewSet):
    serializer_class = CommerceAdminSerializer
    permission_classes = [EstAdmin]
    http_method_names = ["get", "patch", "delete", "head", "options"]

    def get_queryset(self):
        qs = Commerce.objects.select_related("proprietaire").order_by("-date_creation")
        statut = self.request.query_params.get("statut")
        return qs.filter(statut=statut) if statut else qs


class StatsAdminView(APIView):
    permission_classes = [EstAdmin]

    def get(self, request):
        aujourdhui = timezone.localdate()
        attente = Ticket.objects.filter(date_appel__isnull=False).aggregate(
            moyenne=Avg(F("date_appel") - F("date_creation"))
        )["moyenne"]
        par_jour = (
            Ticket.objects.filter(date_creation__date__gte=aujourdhui - timedelta(days=6))
            .annotate(jour=TruncDate("date_creation"))
            .values("jour")
            .annotate(total=Count("id"))
            .order_by("jour")
        )
        return Response({
            "commerces_actifs": Commerce.objects.filter(statut=Commerce.Statut.VALIDE).count(),
            "commerces_a_valider": Commerce.objects.filter(statut=Commerce.Statut.EN_ATTENTE).count(),
            "clients": User.objects.filter(role=User.Role.CLIENT).count(),
            "tickets_aujourdhui": Ticket.objects.filter(date_creation__date=aujourdhui).count(),
            "tickets_traites": Ticket.objects.filter(statut=S.TRAITE).count(),
            "attente_moyenne_min": round(attente.total_seconds() / 60, 1) if attente else 0,
            "tickets_par_jour": list(par_jour),
        })
class AppareilView(APIView):
    """POST : enregistre le jeton FCM de l'appareil."""

    permission_classes = [IsAuthenticated]

    def post(self, request):
        token = (request.data.get("token") or "").strip()
        if not token:
            return Response({"detail": "Le jeton est obligatoire."}, status=status.HTTP_400_BAD_REQUEST)
        plateforme = request.data.get("plateforme") or "android"
        DeviceToken.objects.update_or_create(
            token=token,
            defaults={"utilisateur": request.user, "plateforme": plateforme},
        )
        return Response(status=status.HTTP_204_NO_CONTENT)



class AppareilRetraitView(APIView):
    """POST : retire le jeton de l'appareil (appelé à la déconnexion)."""

    permission_classes = [IsAuthenticated]

    def post(self, request):
        token = (request.data.get("token") or "").strip()
        DeviceToken.objects.filter(utilisateur=request.user, token=token).delete()
        return Response(status=status.HTTP_204_NO_CONTENT)


class NotificationsLuesView(APIView):
    """POST : marque toutes les notifications de l'utilisateur comme lues."""

    permission_classes = [IsAuthenticated]

    def post(self, request):
        Notification.objects.filter(utilisateur=request.user, lue=False).update(lue=True)
        return Response(status=status.HTTP_204_NO_CONTENT)