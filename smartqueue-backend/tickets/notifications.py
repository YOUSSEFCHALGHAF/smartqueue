import logging

import firebase_admin
from django.conf import settings
from django.db import transaction
from firebase_admin import credentials, messaging

from .models import DeviceToken, Notification

logger = logging.getLogger(__name__)

SEUILS_RAPPEL = (45, 30, 15)  # minutes avant l'appel


def _app_firebase():
    """Initialise Firebase une seule fois. Renvoie None si la clé est absente."""
    try:
        return firebase_admin.get_app()
    except ValueError:
        pass
    chemin = settings.FIREBASE_CREDENTIALS
    if not chemin.exists():
        logger.warning("Clé Firebase introuvable (%s) : push désactivé.", chemin)
        return None
    return firebase_admin.initialize_app(credentials.Certificate(str(chemin)))


def envoyer_push(utilisateur, titre, message, data=None):
    app = _app_firebase()
    if app is None:
        return
    tokens = list(
        DeviceToken.objects.filter(utilisateur=utilisateur).values_list("token", flat=True)
    )
    if not tokens:
        return
    envoi = messaging.MulticastMessage(
        tokens=tokens,
        notification=messaging.Notification(title=titre, body=message),
        data={k: str(v) for k, v in (data or {}).items()},  # FCM n'accepte que des chaînes
        android=messaging.AndroidConfig(priority="high"),
    )
    reponse = messaging.send_each_for_multicast(envoi, app=app)
    for token, r in zip(tokens, reponse.responses):
        if r.success:
            continue
        if isinstance(r.exception, (messaging.UnregisteredError, messaging.SenderIdMismatchError)):
            # Application désinstallée ou jeton périmé : on nettoie la base.
            DeviceToken.objects.filter(token=token).delete()
        else:
            logger.warning("Echec d'envoi FCM : %s", r.exception)


def _envoyer_sans_risque(utilisateur, titre, message, data):
    try:
        envoyer_push(utilisateur, titre, message, data)
    except Exception:  # noqa: BLE001 - un push raté ne doit jamais casser le métier
        logger.exception("Erreur lors de l'envoi du push")


def notifier(utilisateur, titre, message, data=None):
    """Enregistre la notification, puis envoie le push après validation de la transaction."""
    notification = Notification.objects.create(utilisateur=utilisateur, titre=titre, message=message)
    payload = {"notification_id": notification.id, **(data or {})}
    transaction.on_commit(lambda: _envoyer_sans_risque(utilisateur, titre, message, payload))
    return notification


def seuil_initial(attente):
    """Plus petit seuil déjà franchi à la création du ticket (None si l'attente dépasse 45 min)."""
    franchis = [s for s in SEUILS_RAPPEL if attente <= s]
    return min(franchis) if franchis else None


def seuil_a_notifier(attente, dernier):
    """Nouveau seuil franchi depuis le dernier rappel, ou None."""
    candidats = [s for s in SEUILS_RAPPEL if attente <= s and (dernier is None or s < dernier)]
    return min(candidats) if candidats else None