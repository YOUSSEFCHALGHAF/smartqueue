from channels.db import database_sync_to_async
from channels.generic.websocket import AsyncJsonWebsocketConsumer

from .models import FileAttente
from .realtime import file_state


class FileConsumer(AsyncJsonWebsocketConsumer):
    async def connect(self):
        # utilisateur non authentifié : connexion refusée (403)
        if not self.scope["user"].is_authenticated:
            await self.close()
            return

        self.file_id = int(self.scope["url_route"]["kwargs"]["file_id"])
        state = await self.get_state()
        if state is None:          # file inexistante
            await self.close()
            return

        self.group = f"file_{self.file_id}"
        await self.channel_layer.group_add(self.group, self.channel_name)
        await self.accept()
        await self.send_json(state)        # état initial dès la connexion

    async def disconnect(self, code):
        if hasattr(self, "group"):
            await self.channel_layer.group_discard(self.group, self.channel_name)

    async def file_update(self, event):    # appelé pour type "file.update"
        await self.send_json(event["state"])

    @database_sync_to_async
    def get_state(self):
        try:
            return file_state(FileAttente.objects.get(pk=self.file_id))
        except FileAttente.DoesNotExist:
            return None