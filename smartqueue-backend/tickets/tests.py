from rest_framework.exceptions import ValidationError
from rest_framework.test import APITestCase

from accounts.models import User

from . import services
from .models import Commerce, FileAttente, Ticket


class ServicesTicketTests(APITestCase):
    def setUp(self):
        marchand = User.objects.create_user(
            username="m@test.tn", email="m@test.tn", password="x", nom="Marchand", role="commercant"
        )
        commerce = Commerce.objects.create(
            proprietaire=marchand, nom="Salon", categorie="Coiffeur",
            adresse="Ariana", siret="123", statut="valide",
        )
        self.file = FileAttente.objects.create(commerce=commerce, nom="Coiffure homme", temps_moyen=10)
        self.c1 = User.objects.create_user(username="a@test.tn", email="a@test.tn", password="x", nom="A")
        self.c2 = User.objects.create_user(username="b@test.tn", email="b@test.tn", password="x", nom="B")

    def test_numerotation_et_attente(self):
        t1 = services.creer_ticket(self.file.id, self.c1)
        t2 = services.creer_ticket(self.file.id, self.c2)
        self.assertEqual((t1.numero, t2.numero), (1, 2))
        self.assertEqual(t2.code, "C-002")
        self.assertEqual(t2.personnes_devant, 1)
        self.assertEqual(t2.attente_estimee(), 20)

    def test_un_seul_ticket_actif_par_client(self):
        services.creer_ticket(self.file.id, self.c1)
        with self.assertRaises(ValidationError):
            services.creer_ticket(self.file.id, self.c1)

    def test_passage_au_suivant(self):
        t1 = services.creer_ticket(self.file.id, self.c1)
        t2 = services.creer_ticket(self.file.id, self.c2)
        appele = services.ticket_suivant(self.file)
        self.assertEqual(appele.id, t1.id)
        self.assertEqual(appele.statut, Ticket.Statut.EN_COURS)
        services.ticket_suivant(self.file)
        t1.refresh_from_db()
        t2.refresh_from_db()
        self.assertEqual(t1.statut, Ticket.Statut.TRAITE)
        self.assertEqual(t2.statut, Ticket.Statut.EN_COURS)

    def test_prise_a_distance_desactivee(self):
        self.file.prise_distance_active = False
        self.file.save()
        with self.assertRaises(ValidationError):
            services.creer_ticket(self.file.id, self.c1)