from django.contrib import admin
from .models import Commerce, FileAttente, Ticket, Notification, DeviceToken

admin.site.register(Commerce)
admin.site.register(FileAttente)
admin.site.register(Ticket)
admin.site.register(Notification)
admin.site.register(DeviceToken)