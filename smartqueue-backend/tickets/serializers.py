from rest_framework import serializers

from .models import Commerce, FileAttente, Notification, Ticket


class FileAttenteSerializer(serializers.ModelSerializer):
    en_attente = serializers.SerializerMethodField()
    attente_estimee = serializers.SerializerMethodField()

    class Meta:
        model = FileAttente
        fields = [
            "id", "commerce", "nom", "temps_moyen", "capacite_max", "rayon_metres",
            "prise_distance_active", "active", "en_attente", "attente_estimee",
        ]
        read_only_fields = ["commerce"]

    def get_en_attente(self, obj):
        return obj.nb_en_attente()

    def get_attente_estimee(self, obj):
        return obj.attente_estimee()


class CommerceSerializer(serializers.ModelSerializer):
    files = serializers.SerializerMethodField()

    class Meta:
        model = Commerce
        fields = [
            "id", "nom", "categorie", "adresse", "description", "siret",
            "latitude", "longitude", "rayon_metres", "statut", "files",
        ]
        read_only_fields = ["statut"]
        extra_kwargs = {"siret": {"write_only": True}}

    def get_files(self, obj):
        return FileAttenteSerializer(obj.files.filter(active=True), many=True).data


class CommerceAdminSerializer(serializers.ModelSerializer):
    proprietaire_email = serializers.CharField(source="proprietaire.email", read_only=True)

    class Meta:
        model = Commerce
        fields = "__all__"


class TicketSerializer(serializers.ModelSerializer):
    code = serializers.CharField(read_only=True)
    file_nom = serializers.CharField(source="file.nom", read_only=True)
    commerce_nom = serializers.CharField(source="file.commerce.nom", read_only=True)
    client_nom = serializers.CharField(source="client.nom", read_only=True)
    personnes_devant = serializers.SerializerMethodField()
    attente_estimee = serializers.SerializerMethodField()

    class Meta:
        model = Ticket
        fields = [
            "id", "code", "numero", "file", "file_nom", "commerce_nom", "client_nom",
            "statut", "personnes_devant", "attente_estimee",
            "date_creation", "date_appel", "date_fin",
        ]

    def get_personnes_devant(self, obj):
        return obj.personnes_devant

    def get_attente_estimee(self, obj):
        return obj.attente_estimee()


class NotificationSerializer(serializers.ModelSerializer):
    class Meta:
        model = Notification
        fields = ["id", "titre", "message", "lue", "date_envoi"]