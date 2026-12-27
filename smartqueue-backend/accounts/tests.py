from unittest.mock import patch

from django.contrib.auth import get_user_model
from rest_framework.test import APITestCase

User = get_user_model()
URL = "/api/auth/social/"


def jeton(email, fournisseur="google.com", verifie=True):
    return {
        "email": email,
        "email_verified": verifie,
        "firebase": {"sign_in_provider": fournisseur},
    }


@patch("accounts.views._app_firebase", return_value=object())
class ConnexionSocialeTests(APITestCase):
    def test_jeton_manquant(self, _app):
        r = self.client.post(URL, {}, format="json")
        self.assertEqual(r.status_code, 400)

    def test_jeton_invalide(self, _app):
        with patch("accounts.views.firebase_auth.verify_id_token", side_effect=ValueError):
            r = self.client.post(URL, {"id_token": "abc"}, format="json")
        self.assertEqual(r.status_code, 401)

    def test_nouveau_compte_google_est_un_client(self, _app):
        with patch("accounts.views.firebase_auth.verify_id_token",
                   return_value=jeton("nouveau@example.com")):
            r = self.client.post(URL, {"id_token": "ok"}, format="json")
        self.assertEqual(r.status_code, 200)
        self.assertIn("access", r.data)
        user = User.objects.get(email="nouveau@example.com")
        self.assertEqual(user.role, "client")
        self.assertFalse(user.has_usable_password())

    def test_facebook_ne_prend_pas_un_compte_avec_mot_de_passe(self, _app):
        User.objects.create_user(
            username="a@example.com", email="a@example.com", password="Secret12345"
        )
        with patch("accounts.views.firebase_auth.verify_id_token",
                   return_value=jeton("a@example.com", "facebook.com", verifie=False)):
            r = self.client.post(URL, {"id_token": "ok"}, format="json")
        self.assertEqual(r.status_code, 403)

    def test_admin_refuse(self, _app):
        User.objects.create_user(
            username="root@example.com", email="root@example.com",
            password="Secret12345", role="admin",
        )
        with patch("accounts.views.firebase_auth.verify_id_token",
                   return_value=jeton("root@example.com")):
            r = self.client.post(URL, {"id_token": "ok"}, format="json")
        self.assertEqual(r.status_code, 403)