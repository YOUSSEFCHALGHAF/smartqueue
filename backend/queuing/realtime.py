from asgiref.sync import async_to_sync
from channels.layers import get_channel_layer

from .models import Ticket


def file_state(file):
    """État public d'une file, identique pour tous les clients."""
    en_attente = list(
        file.tickets.filter(statut=Ticket.Statut.EN_ATTENTE)
        .order_by("numero").values_list("numero", flat=True)
    )
    en_cours = (
        file.tickets.filter(statut=Ticket.Statut.APPELE)
        .order_by("-numero").values_list("numero", flat=True).first()
    )
    return {
        "type": "file.update",
        "file_id": file.id,
        "statut": file.statut,
        "prise_ticket_distance": file.prise_ticket_distance,
        "temps_moyen_service": file.temps_moyen_service,
        "ticket_en_cours": en_cours,
        "en_attente": en_attente,
        "nb_en_attente": len(en_attente),
    }


def broadcast_file(file):
    file.refresh_from_db()
    layer = get_channel_layer()
    async_to_sync(layer.group_send)(
        f"file_{file.id}", {"type": "file.update", "state": file_state(file)}
    )