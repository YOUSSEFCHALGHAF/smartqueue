# Smart Queue - Backend

API Django + PostgreSQL de l'application de gestion de files d'attente.

## Installation
1. `python -m venv venv` puis activer l'environnement
2. `pip install -r requirements.txt`
3. Copier `.env.example` en `.env` et renseigner vos valeurs
4. Créer la base PostgreSQL `smartqueue`
5. `python manage.py migrate` puis `python manage.py createsuperuser`
6. `python manage.py runserver`

## Tests
`python manage.py test`