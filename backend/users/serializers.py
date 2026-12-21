from rest_framework import serializers
from .models import User


class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, min_length=8)
    # le rôle admin ne peut pas être demandé à l'inscription
    role = serializers.ChoiceField(choices=["client", "commercant"], default="client")

    class Meta:
        model = User
        fields = ("id", "email", "nom", "password", "role")

    def create(self, validated_data):
        return User.objects.create_user(**validated_data)


class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ("id", "email", "nom", "role")