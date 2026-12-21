from django.conf import settings
from django.db import models


class Commerce(models.Model):
    proprietaire = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="commerces",
        limit_choices_to={"role": "commercant"},
    )
    nom = models.CharField(max_length=150)
    description = models.TextField(blank=True)
    categorie = models.CharField(max_length=60, blank=True)   # santé, coiffeur, administration...
    adresse = models.CharField(max_length=255, blank=True)

    def __str__(self):
        return self.nom


class FileAttente(models.Model):
    class Statut(models.TextChoices):
        ACTIF = "actif", "Actif"
        INACTIF = "inactif", "Inactif"

    commerce = models.ForeignKey(Commerce, on_delete=models.CASCADE, related_name="files")
    nom = models.CharField(max_length=120)
    statut = models.CharField(max_length=10, choices=Statut.choices, default=Statut.ACTIF)
    prise_ticket_distance = models.BooleanField(default=True)
    temps_moyen_service = models.PositiveIntegerField(default=5, help_text="minutes par client")

    def tickets_en_attente(self):
        return self.tickets.filter(statut=Ticket.Statut.EN_ATTENTE)

    @property
    def temps_attente_estime(self):
        return self.tickets_en_attente().count() * self.temps_moyen_service

    def __str__(self):
        return f"{self.commerce.nom} – {self.nom}"


class Ticket(models.Model):
    class Statut(models.TextChoices):
        EN_ATTENTE = "en_attente", "En attente"
        APPELE = "appele", "Appelé"
        TRAITE = "traite", "Traité"
        ANNULE = "annule", "Annulé"

    file = models.ForeignKey(FileAttente, on_delete=models.CASCADE, related_name="tickets")
    client = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="tickets")
    numero = models.PositiveIntegerField()
    statut = models.CharField(max_length=12, choices=Statut.choices, default=Statut.EN_ATTENTE)
    date_creation = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ("file", "numero")
        ordering = ["numero"]

    def calculer_temps_attente(self):
        devant = self.file.tickets.filter(
            statut=Ticket.Statut.EN_ATTENTE, numero__lt=self.numero
        ).count()
        return devant * self.file.temps_moyen_service

    def __str__(self):
        return f"Ticket {self.numero} – {self.file}"


class Notification(models.Model):
    utilisateur = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="notifications")
    message = models.CharField(max_length=255)
    date_envoi = models.DateTimeField(auto_now_add=True)
    lue = models.BooleanField(default=False)

    class Meta:
        ordering = ["-date_envoi"]


class DeviceToken(models.Model):
    """Token FCM de l'appareil du client (utilisé à l'étape Firebase)."""
    utilisateur = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="devices")
    token = models.CharField(max_length=255, unique=True)
    date_creation = models.DateTimeField(auto_now_add=True)