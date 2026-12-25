from django.urls import include, path
from rest_framework.routers import DefaultRouter

from accounts.views import UtilisateurAdminViewSet

from . import views

router = DefaultRouter()
router.register("commercant/files", views.FileCommercantViewSet, basename="commercant-files")
router.register("admin/commerces", views.CommerceAdminViewSet, basename="admin-commerces")
router.register("admin/utilisateurs", UtilisateurAdminViewSet, basename="admin-utilisateurs")

urlpatterns = [
    path("commerces/", views.CommerceListView.as_view()),
    path("commerces/<int:pk>/", views.CommerceDetailView.as_view()),
    path("files/<int:file_id>/tickets/", views.CreerTicketView.as_view()),
    path("tickets/mes/", views.MesTicketsView.as_view()),
    path("tickets/<int:pk>/", views.TicketDetailView.as_view()),
    path("tickets/<int:pk>/annuler/", views.AnnulerTicketView.as_view()),
    path("notifications/", views.MesNotificationsView.as_view()),
    path("commercant/commerce/", views.MonCommerceView.as_view()),
    path("commercant/tickets/<int:pk>/annuler/", views.AnnulerTicketCommercantView.as_view()),
    path("admin/stats/", views.StatsAdminView.as_view()),
    path("", include(router.urls)),
    path("appareils/", views.AppareilView.as_view()),
    path("appareils/retirer/", views.AppareilRetraitView.as_view()),
    path("notifications/lues/", views.NotificationsLuesView.as_view()),
]