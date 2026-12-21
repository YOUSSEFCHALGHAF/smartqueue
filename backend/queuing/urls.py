from rest_framework.routers import DefaultRouter
from .views import CommerceViewSet, FileAttenteViewSet, TicketViewSet

router = DefaultRouter()
router.register("commerces", CommerceViewSet)
router.register("files", FileAttenteViewSet)
router.register("tickets", TicketViewSet, basename="ticket")

urlpatterns = router.urls