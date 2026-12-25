from django.test import SimpleTestCase

from tickets.notifications import seuil_a_notifier, seuil_initial


class SeuilsRappelTest(SimpleTestCase):
    def test_seuil_initial(self):
        self.assertIsNone(seuil_initial(60))
        self.assertEqual(seuil_initial(40), 45)
        self.assertEqual(seuil_initial(30), 30)
        self.assertEqual(seuil_initial(10), 15)

    def test_seuil_a_notifier(self):
        self.assertIsNone(seuil_a_notifier(50, None))
        self.assertEqual(seuil_a_notifier(40, None), 45)
        self.assertEqual(seuil_a_notifier(20, 45), 30)
        self.assertIsNone(seuil_a_notifier(20, 30))
        self.assertEqual(seuil_a_notifier(10, None), 15)