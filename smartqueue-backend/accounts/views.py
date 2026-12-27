from rest_framework import generics, permissions, viewsets

from .models import User
from .permissions import EstAdmin
from .serializers import AdminCreateUserSerializer, RegisterSerializer, UserSerializer
from firebase_admin import auth as firebase_auth
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework_simplejwt.tokens import RefreshToken

from tickets.notifications import _app_firebase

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
class SocialLoginView(APIView):
    """Connexion via Google ou Facebook, à partir d'un jeton d'identité Firebase."""

    permission_classes = [permissions.AllowAny]
    authentication_classes = []  # un ancien en-tête Authorization ne doit pas faire échouer la route

    def post(self, request):
        id_token = request.data.get("id_token")
        if not id_token:
            return Response({"detail": "Jeton manquant."}, status=400)

        app = _app_firebase()
        if app is None:
            return Response(
                {"detail": "La connexion sociale n'est pas configurée sur le serveur."}, status=503
            )
        try:
            claims = firebase_auth.verify_id_token(id_token, app=app)
        except firebase_auth.CertificateFetchError:
            return Response({"detail": "Vérification momentanément impossible."}, status=503)
        except (ValueError, firebase_auth.InvalidIdTokenError, firebase_auth.ExpiredIdTokenError):
            return Response({"detail": "Jeton Firebase invalide."}, status=401)

        fournisseur = claims.get("firebase", {}).get("sign_in_provider")
        if fournisseur not in ("google.com", "facebook.com"):
            return Response({"detail": "Fournisseur non autorisé."}, status=403)

        email = (claims.get("email") or "").strip().lower()
        if not email:
            return Response(
                {"detail": "Ce compte ne partage pas d'adresse e-mail. Utilisez l'inscription classique."},
                status=400,
            )

        user = User.objects.filter(email__iexact=email).first()
        if user is None:
            user = User(
                username=email,
                email=email,
                nom=claims.get("name") or email.split("@")[0],
                role=User.Role.CLIENT,
            )
            user.set_unusable_password()
            user.save()
        elif not claims.get("email_verified") and user.has_usable_password():
            return Response(
                {"detail": "Un compte existe déjà avec cette adresse. Connectez-vous avec votre mot de passe ou avec Google."},
                status=403,
            )

        if user.role == User.Role.ADMIN:
            return Response({"detail": "Les administrateurs se connectent avec leur mot de passe."}, status=403)
        if not user.is_active:
            return Response({"detail": "Ce compte est désactivé."}, status=403)

        refresh = RefreshToken.for_user(user)
        return Response({"access": str(refresh.access_token), "refresh": str(refresh)})