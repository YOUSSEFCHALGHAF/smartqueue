from rest_framework.permissions import BasePermission


def role_requis(role):
    class PermissionRole(BasePermission):
        message = "Accès réservé à ce type de compte."

        def has_permission(self, request, view):
            user = request.user
            return bool(user and user.is_authenticated and user.role == role)

    return PermissionRole


EstClient = role_requis("client")
EstCommercant = role_requis("commercant")
EstAdmin = role_requis("admin")