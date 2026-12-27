from django.conf import settings
from django.core.validators import MaxValueValidator, MinValueValidator
from django.db import models


class Commerce(models.Model):
    class Statut(models.TextChoices):
        EN_ATTENTE = "en_attente", "En attente de validation"
        VALIDE = "valide", "Validé"
        SUSPENDU = "suspendu", "Suspendu"

    proprietaire = models.OneToOneField(
        settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="commerce"
    )
    nom = models.CharField(max_length=150)
    categorie = models.CharField(max_length=60)
    adresse = models.CharField(max_length=255)
    description = models.TextField(blank=True)
    siret = models.CharField("SIRET / matricule fiscal", max_length=30, unique=True)
    latitude = models.FloatField(
        null=True, blank=True,
        validators=[MinValueValidator(-90), MaxValueValidator(90)],
    )
    longitude = models.FloatField(
        null=True, blank=True,
        validators=[MinValueValidator(-180), MaxValueValidator(180)],
    )
    rayon_metres = models.PositiveIntegerField(
        default=500,
        validators=[MinValueValidator(50), MaxValueValidator(50000)],
    )
    abonnement_premium = models.BooleanField(default=False)
    statut = models.CharField(max_length=20, choices=Statut.choices, default=Statut.EN_ATTENTE)
    date_creation = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return self.nom


class FileAttente(models.Model):
    commerce = models.ForeignKey(Commerce, on_delete=models.CASCADE, related_name="files")
    nom = models.CharField(max_length=100)
    temps_moyen = models.PositiveIntegerField("Temps moyen par ticket (min)", default=10)
    capacite_max = models.PositiveIntegerField(default=50)
    rayon_metres = models.PositiveIntegerField("Rayon de géolocalisation (m)", default=500)
    prise_distance_active = models.BooleanField(default=True)
    active = models.BooleanField(default=True)

    def __str__(self):
        return f"{self.commerce.nom} - {self.nom}"

    @property
    def prefixe(self):
        return (self.nom[:1] or "T").upper()

    def nb_en_attente(self):
        return self.tickets.filter(statut=Ticket.Statut.EN_ATTENTE).count()

    def attente_estimee(self):
        """Minutes d'attente pour un nouvel arrivant."""
        return (self.nb_en_attente() + 1) * self.temps_moyen


class Ticket(models.Model):
    class Statut(models.TextChoices):
        EN_ATTENTE = "en_attente", "En attente"
        EN_COURS = "en_cours", "En cours"
        TRAITE = "traite", "Traité"
        ANNULE = "annule", "Annulé"

    file = models.ForeignKey(FileAttente, on_delete=models.CASCADE, related_name="tickets")
    client = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="tickets"
    )
    numero = models.PositiveIntegerField()
    statut = models.CharField(max_length=20, choices=Statut.choices, default=Statut.EN_ATTENTE)
    date_creation = models.DateTimeField(auto_now_add=True)
    date_appel = models.DateTimeField(null=True, blank=True)
    date_fin = models.DateTimeField(null=True, blank=True)
    dernier_rappel = models.PositiveSmallIntegerField(null=True, blank=True)

    class Meta:
        ordering = ["numero"]
        constraints = [
            models.UniqueConstraint(fields=["file", "numero"], name="ticket_numero_unique_par_file")
        ]

    def __str__(self):
        return self.code

    @property
    def code(self):
        return f"{self.file.prefixe}-{self.numero:03d}"

    @property
    def personnes_devant(self):
        if self.statut != self.Statut.EN_ATTENTE:
            return None
        return self.file.tickets.filter(
            statut=self.Statut.EN_ATTENTE, numero__lt=self.numero
        ).count()

    def attente_estimee(self):
        """Minutes avant le tour : (personnes devant + le ticket en cours) x temps moyen."""
        if self.statut != self.Statut.EN_ATTENTE:
            return 0
        return (self.personnes_devant + 1) * self.file.temps_moyen


class Notification(models.Model):
    utilisateur = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="notifications"
    )
    titre = models.CharField(max_length=150)
    message = models.TextField()
    lue = models.BooleanField(default=False)
    date_envoi = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-date_envoi"]


class DeviceToken(models.Model):
    utilisateur = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="appareils"
    )
    token = models.CharField(max_length=255, unique=True)
    plateforme = models.CharField(max_length=20, default="android")
    date_creation = models.DateTimeField(auto_now_add=True)