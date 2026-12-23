from rest_framework import generics, permissions, viewsets

from .models import User
from .permissions import EstAdmin
from .serializers import AdminCreateUserSerializer, RegisterSerializer, UserSerializer


class RegisterView(generics.CreateAPIView):
    queryset = User.objects.all()
    serializer_class = RegisterSerializer
    permission_classes = [permissions.AllowAny]


class MeView(generics.RetrieveAPIView):
    serializer_class = UserSerializer

    def get_object(self):
        return self.request.user


class UtilisateurAdminViewSet(viewsets.ModelViewSet):
    """Gestion des comptes par l'administrateur (ajouter, modifier, supprimer, consulter)."""

    permission_classes = [EstAdmin]

    def get_queryset(self):
        qs = User.objects.order_by("-date_joined")
        role = self.request.query_params.get("role")
        return qs.filter(role=role) if role else qs

    def get_serializer_class(self):
        return AdminCreateUserSerializer if self.action == "create" else UserSerializer