from django.contrib import admin
from .models import User

@admin.register(User)
class UserAdmin(admin.ModelAdmin):
    list_display = ("email", "nom", "role", "is_active")
    list_filter = ("role", "is_active")
    search_fields = ("email", "nom")