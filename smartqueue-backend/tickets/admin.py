from django.contrib import admin

from .models import Commerce, DeviceToken, FileAttente, Notification, Ticket


@admin.register(Commerce)
class CommerceAdmin(admin.ModelAdmin):
    list_display = ("nom", "categorie", "statut", "siret", "abonnement_premium")
    list_filter = ("statut", "categorie")
    search_fields = ("nom", "siret")


@admin.register(FileAttente)
class FileAttenteAdmin(admin.ModelAdmin):
    list_display = ("nom", "commerce", "temps_moyen", "prise_distance_active", "active")


@admin.register(Ticket)
class TicketAdmin(admin.ModelAdmin):
    list_display = ("code", "file", "client", "statut", "date_creation")
    list_filter = ("statut",)


admin.site.register(Notification)
admin.site.register(DeviceToken)