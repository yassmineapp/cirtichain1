# Dockerfile : la « recette » qui fabrique l'image de CertiChain

# 1. Image de départ : Python 3.12 officiel, version « slim » (allégée, donc plus petite)
FROM python:3.12-slim

# 2. TP 4 : installer les correctifs de sécurité de Debian, puis effacer les listes de paquets
RUN apt-get update && apt-get upgrade -y && rm -rf /var/lib/apt/lists/*

# 3. Dossier de travail dans le conteneur : toutes les commandes suivantes s'exécutent dans /app
WORKDIR /app

# 4. Copier d'abord la liste des bibliothèques seule (le point "." = le dossier courant, /app)
COPY requirements.txt .

# 5. Installer les bibliothèques, puis supprimer pip : l'application n'en a plus besoin
#    --no-cache-dir évite de garder des fichiers inutiles dans l'image
RUN pip install --no-cache-dir -r requirements.txt && pip uninstall -y pip

# 6. Copier le code, rangé en MVC : le point d'entrée, le Modèle, les Contrôleurs
COPY app.py .
COPY models/ models/
COPY controllers/ controllers/
COPY extensions.py .

# 7. Copier les Vues (les pages HTML)
COPY views/ views/

# Version affichée en bas de page (le pipeline y mettra l'identifiant du commit)
ARG VERSION=dev
ENV APP_VERSION=$VERSION

# 8. Indiquer que l'application écoute sur le port 5000 (documentation pour qui lit l'image)
EXPOSE 5000

# 9. TP 4 : créer un utilisateur sans droits (numéro 1000), puis passer dessus
#    L'application tourne en appuser et plus en root
RUN useradd --create-home --uid 1000 appuser
USER appuser

# 10. Commande lancée au démarrage : Gunicorn, un serveur fait pour la production
#    --bind 0.0.0.0:5000 : écouter sur le port 5000, accessible depuis l'extérieur du conteneur
#    --workers 1 --threads 4 : un processus qui répond à 4 visiteurs à la fois
#                              (un seul processus : le compteur d'essais de connexion est partagé)
#    app:app             : dans le fichier app.py, l'objet app
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "1", "--threads", "4", "app:app"]
