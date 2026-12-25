import time

from django.core.management.base import BaseCommand

from tickets.models import Ticket
from tickets.notifications import notifier, seuil_a_notifier


class Command(BaseCommand):
    help = "Envoie les rappels d'attente (45, 30 et 15 minutes)."

    def add_arguments(self, parser):
        parser.add_argument(
            "--boucle", type=int, default=0,
            help="Repeter toutes les N secondes (0 = une seule passe, pour cron).",
        )

    def handle(self, *args, **options):
        pause = options["boucle"]
        while True:
            envoyes = self.passe()
            self.stdout.write(f"{envoyes} rappel(s) envoye(s).")
            if not pause:
                break
            time.sleep(pause)

    def passe(self):
        envoyes = 0
        tickets = Ticket.objects.filter(
            statut=Ticket.Statut.EN_ATTENTE, file__active=True
        ).select_related("file__commerce", "client")
        for ticket in tickets:
            seuil = seuil_a_notifier(ticket.attente_estimee(), ticket.dernier_rappel)
            if seuil is None:
                continue
            ticket.dernier_rappel = seuil
            ticket.save(update_fields=["dernier_rappel"])
            notifier(
                ticket.client,
                f"Plus que {seuil} min",
                f"Ticket {ticket.code} chez {ticket.file.commerce.nom} : "
                f"votre tour est dans moins de {seuil} minutes.",
                {"type": "rappel", "ticket_id": ticket.id},
            )
            envoyes += 1
        return envoyes