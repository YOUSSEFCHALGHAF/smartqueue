from rest_framework import serializers
from .models import Commerce, FileAttente, Ticket


class CommerceSerializer(serializers.ModelSerializer):
    class Meta:
        model = Commerce
        fields = ("id", "proprietaire", "nom", "description", "categorie", "adresse")
        read_only_fields = ("proprietaire",)


class FileAttenteSerializer(serializers.ModelSerializer):
    nb_en_attente = serializers.SerializerMethodField()
    temps_attente_estime = serializers.IntegerField(read_only=True)

    class Meta:
        model = FileAttente
        fields = ("id", "commerce", "nom", "statut", "prise_ticket_distance",
                  "temps_moyen_service", "nb_en_attente", "temps_attente_estime")

    def get_nb_en_attente(self, obj):
        return obj.tickets_en_attente().count()

    def validate_commerce(self, commerce):
        if commerce.proprietaire_id != self.context["request"].user.id:
            raise serializers.ValidationError("Ce commerce ne vous appartient pas.")
        return commerce


class TicketSerializer(serializers.ModelSerializer):
    temps_attente = serializers.SerializerMethodField()
    personnes_devant = serializers.SerializerMethodField()

    class Meta:
        model = Ticket
        fields = ("id", "file", "numero", "statut", "date_creation",
                  "personnes_devant", "temps_attente")
        read_only_fields = ("numero", "statut", "date_creation")

    def get_temps_attente(self, obj):
        return obj.calculer_temps_attente() if obj.statut == Ticket.Statut.EN_ATTENTE else 0

    def get_personnes_devant(self, obj):
        if obj.statut != Ticket.Statut.EN_ATTENTE:
            return 0
        return obj.file.tickets.filter(
            statut=Ticket.Statut.EN_ATTENTE, numero__lt=obj.numero
        ).count()