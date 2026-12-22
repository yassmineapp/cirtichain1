# Liste des bibliothèques Python à installer dans l'image Docker
# (lue par la ligne "RUN pip install -r requirements.txt" du Dockerfile)
# TP 4 : versions exactes (==), pour obtenir la même version à chaque construction

Flask==3.1.3           # cadre web : crée l'application, les pages et les adresses (routes)
redis==8.2.1           # client Redis : lire et écrire dans la base de données
gunicorn==27.0.1       # serveur web de production
Flask-WTF==1.3.0       # protection CSRF : un jeton secret dans chaque formulaire
Flask-Limiter==4.1.1   # limite le nombre de requêtes (5 essais de connexion par minute)
