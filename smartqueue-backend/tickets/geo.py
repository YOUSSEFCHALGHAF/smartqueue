from math import asin, cos, isfinite, radians, sin, sqrt

from rest_framework.exceptions import PermissionDenied, ValidationError

RAYON_TERRE_M = 6_371_000


def distance_metres(lat1, lon1, lat2, lon2):
    p1, p2 = radians(lat1), radians(lat2)
    dphi = p2 - p1
    dlambda = radians(lon2 - lon1)
    a = sin(dphi / 2) ** 2 + cos(p1) * cos(p2) * sin(dlambda / 2) ** 2
    return 2 * RAYON_TERRE_M * asin(sqrt(a))


def verifier_distance(commerce, donnees):
    """Refuse la prise de ticket si le client est hors du rayon du commerce."""
    if commerce.latitude is None or commerce.longitude is None:
        return  # commerce sans position : pas de contrôle

    try:
        lat = float(donnees.get("latitude"))
        lon = float(donnees.get("longitude"))
    except (TypeError, ValueError):
        raise ValidationError("Position requise : activez la localisation.")
    if not (isfinite(lat) and isfinite(lon) and -90 <= lat <= 90 and -180 <= lon <= 180):
        raise ValidationError("Position invalide.")

    distance = distance_metres(lat, lon, commerce.latitude, commerce.longitude)
    if distance > commerce.rayon_metres:
        raise PermissionDenied(
            f"Vous êtes trop loin du commerce ({round(distance)} m, "
            f"maximum {commerce.rayon_metres} m)."
        )