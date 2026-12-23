from django.urls import path

from .consumers import FileConsumer

websocket_urlpatterns = [
    path("ws/files/<int:file_id>/", FileConsumer.as_asgi()),
]