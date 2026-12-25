from asgiref.sync import async_to_sync
from channels.layers import get_channel_layer
from django.db import transaction
from django.db.models import Max
from django.shortcuts import get_object_or_404
from django.utils import timezone
from rest_framework.exceptions import ValidationError

from .models import FileAttente, Notification, Ticket
from .notifications import notifier, seuil_initial
S = Ticket.Statut


def etat_file(file):
    """État public d'une file, envoyé par l'API et par le WebSocket."""
    en_cours = file.tickets.filter(statut=S.EN_COURS).first()
    return {
        "file_id": file.id,
        "nom": file.nom,
        "en_attente": file.nb_en_attente(),
        "en_cours": en_cours.code if en_cours else None,
        "attente_estimee": file.attente_estimee(),
        "prise_distance_active": file.prise_distance_active,
    }


def diffuser_etat(file):
    layer = get_channel_layer()
    async_to_sync(layer.group_send)(
        f"file_{file.id}", {"type": "file.update", "data": etat_file(file)}
    )


@transaction.atomic
def creer_ticket(file_id, client):
    # Verrou : deux clients simultanés n'obtiennent jamais le même numéro.
    file = get_object_or_404(
        FileAttente.objects.select_for_update(of=("self",)).select_related("commerce"),
        pk=file_id,
    )
    if not (file.active and file.prise_distance_active and file.commerce.statut == "valide"):
        raise ValidationError("Cette file n'accepte pas de nouveaux tickets.")
    if file.tickets.filter(client=client, statut__in=[S.EN_ATTENTE, S.EN_COURS]).exists():
        raise ValidationError("Vous avez déjà un ticket actif dans cette file.")
    if file.nb_en_attente() >= file.capacite_max:
        raise ValidationError("La file est complète.")

    dernier = file.tickets.aggregate(m=Max("numero"))["m"] or 0
    ticket = Ticket.objects.create(file=file, client=client, numero=dernier + 1)
    attente = ticket.attente_estimee()
    ticket.dernier_rappel = seuil_initial(attente)
    ticket.save(update_fields=["dernier_rappel"])
    notifier(
        client,
        "Ticket pris",
        f"Ticket {ticket.code} chez {file.commerce.nom} : environ {attente} min d'attente.",
        {"type": "ticket_pris", "ticket_id": ticket.id},
    )
    transaction.on_commit(lambda: diffuser_etat(file))
    return ticket


@transaction.atomic
def ticket_suivant(file):
    """Termine le ticket en cours et appelle le suivant. Renvoie le ticket appelé ou None."""
    file = FileAttente.objects.select_for_update().get(pk=file.pk)
    maintenant = timezone.now()
    file.tickets.filter(statut=S.EN_COURS).update(statut=S.TRAITE, date_fin=maintenant)

    appele = file.tickets.filter(statut=S.EN_ATTENTE).order_by("numero").first()
    if appele:
        appele.statut = S.EN_COURS
        appele.date_appel = maintenant
        appele.save(update_fields=["statut", "date_appel"])
        notifier(
            appele.client,
            "C'est votre tour !",
            f"Ticket {appele.code} : presentez-vous chez {file.commerce.nom}.",
            {"type": "votre_tour", "ticket_id": appele.id},
        )

        prochain = file.tickets.filter(statut=S.EN_ATTENTE).order_by("numero").first()
        if prochain:
            notifier(
                prochain.client,
                "Votre tour approche !",
                f"Ticket {prochain.code} : vous etes le prochain dans la file {file.nom}.",
                {"type": "tour_proche", "ticket_id": prochain.id},
            )
    transaction.on_commit(lambda: diffuser_etat(file))
    return appele


@transaction.atomic
def annuler_ticket(ticket):
    if ticket.statut not in (S.EN_ATTENTE, S.EN_COURS):
        raise ValidationError("Ce ticket ne peut plus être annulé.")
    ticket.statut = S.ANNULE
    ticket.date_fin = timezone.now()
    ticket.save(update_fields=["statut", "date_fin"])
    transaction.on_commit(lambda: diffuser_etat(ticket.file))
    return ticket