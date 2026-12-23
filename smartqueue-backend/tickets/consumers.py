from channels.db import database_sync_to_async
from channels.generic.websocket import AsyncJsonWebsocketConsumer

from .models import FileAttente
from .services import etat_file


class FileConsumer(AsyncJsonWebsocketConsumer):
    async def connect(self):
        self.file_id = self.scope["url_route"]["kwargs"]["file_id"]
        self.groupe = f"file_{self.file_id}"
        await self.channel_layer.group_add(self.groupe, self.channel_name)
        await self.accept()
        etat = await self.lire_etat()
        if etat:
            await self.send_json(etat)  # état initial dès la connexion

    async def disconnect(self, code):
        await self.channel_layer.group_discard(self.groupe, self.channel_name)

    async def file_update(self, event):
        # Méthode appelée par group_send avec "type": "file.update"
        await self.send_json(event["data"])

    @database_sync_to_async
    def lire_etat(self):
        file = FileAttente.objects.filter(pk=self.file_id).first()
        return etat_file(file) if file else None