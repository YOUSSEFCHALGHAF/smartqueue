from rest_framework.permissions import BasePermission, SAFE_METHODS


class IsCommercantOrReadOnly(BasePermission):
    """Lecture pour tout utilisateur connecté, écriture réservée aux commerçants."""

    def has_permission(self, request, view):
        if not request.user.is_authenticated:
            return False
        if request.method in SAFE_METHODS:
            return True
        return request.user.role == "commercant"


class IsOwnerOrReadOnly(BasePermission):
    """Seul le propriétaire du commerce peut modifier ou supprimer."""

    def has_object_permission(self, request, view, obj):
        if request.method in SAFE_METHODS:
            return True
        proprietaire = obj.proprietaire if hasattr(obj, "proprietaire") else obj.commerce.proprietaire
        return proprietaire == request.user