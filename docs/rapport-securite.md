## Partie 1 – Un conteneur sans root

| Vérification                   | Avant     | Après     |
|--------------------------------|-----------|-----------|
| docker compose exec web whoami | root      | appuser   |
| Page http://localhost:5000     | Fonctionne | Fonctionne |

Problème : le conteneur tournait en root. Un pirate qui prend le contrôle
de l'application aurait eu tous les droits dans le conteneur.

Correction : dans le Dockerfile, création de l'utilisateur appuser (uid 1000),
puis instruction USER appuser avant la commande de démarrage.

## Partie 2 – Scan de l'image avec Trivy

| Gravité   | Avant  | Après  |
|-----------|--------|--------|
| CRITICAL  | 0      | 0      |
| HIGH      | 56     | 47     |
| **Total** | **56** | **47** |

Corrections :

- paquets Debian mis à jour (apt-get upgrade) ;
- pip supprimé de l'image après l'installation des bibliothèques ;
- versions Python fixées avec == dans requirements.txt.

Les 47 failles restantes viennent des paquets Debian, pas du code de CertiChain.

Rapports complets : rapports/trivy-avant.txt et rapports/trivy-apres.txt

## Partie 3 – Dépendances Python avec pip-audit

| Vérification                | Résultat                       |
|-----------------------------|--------------------------------|
| Bibliothèques analysées     | 5, et leurs dépendances        |
| Versions fixées avec ==     | Oui                            |
| Failles connues             | No known vulnerabilities found |

Intérêt : une version exacte donne la même bibliothèque à chaque construction,
et pip-audit sait précisément quelle version vérifier.

Rapport complet : rapports/pip-audit.txt

## Partie 4 – Durcissement Kubernetes

| Protection          | Avant              | Après                             |
|---------------------|--------------------|-----------------------------------|
| Utilisateur         | root               | appuser (web), uid 999 (redis)    |
| Système de fichiers | Écriture partout   | Lecture seule, sauf /tmp et /data |
| Droits Linux        | Droits par défaut  | Tous retirés (drop ALL)           |
| Ressources          | Aucune limite      | CPU et mémoire limités            |
| Mots de passe       | Absents du cluster | Secret certichain-secrets         |
| Accès à Redis       | Tous les Pods      | Seulement app: web, port 6379     |

Test de la NetworkPolicy : un Pod sans l'étiquette app: web est bloqué,
un Pod avec l'étiquette app: web reçoit PONG.

## Partie 5 – Pipeline sécurisé

| Protection     | Avant                      | Après                                      |
|----------------|----------------------------|--------------------------------------------|
| Actions GitHub | Versions modifiables (@v4) | Épinglées par SHA                          |
| Permissions    | Réglage par défaut         | contents: read                             |
| Contrôles      | Aucun                      | Semgrep, Bandit, pip-audit, Trivy          |
| Publication    | À chaque push sur main     | Sur main, si le job securite est vert      |
| Mises à jour   | À la main                  | Dependabot, chaque semaine (délai 7 jours) |

Faux positif exclu : la règle Semgrep django-no-csrf-token signale les 3 formulaires.
Elle cherche la syntaxe de Django. CertiChain utilise Flask-WTF, et chaque formulaire
contient bien {{ csrf_token() }}.

Trivy ignore les failles sans correctif (--ignore-unfixed) : elles sont suivies dans ce rapport.

## Partie 6 – Test de la quality gate

| Élément           | Résultat                                   |
|-------------------|--------------------------------------------|
| Branche d'essai   | essai/gate (supprimée après le test)       |
| Faille volontaire | Flask==2.3.1                               |
| Détectée par      | pip-audit (PYSEC-2023-62, PYSEC-2026-2151) |
| Job securite      | Rouge                                      |
| Job image         | Sauté (Skipped) : aucune image publiée     |

Conclusion : la quality gate bloque bien une version vulnérable avant sa publication.

## Partie 7 – SBOM et bilan avant / après

| Contrôle                       | Avant                         | Après                          |
|--------------------------------|-------------------------------|--------------------------------|
| Alertes Semgrep                | 12                            | 0                              |
| Trivy CRITICAL                 | 0                             | 0                              |
| Trivy HIGH                     | 56                            | 47                             |
| Alertes pip-audit              | Non contrôlé                  | 0                              |
| whoami dans le conteneur       | root                          | appuser                        |
| whoami dans le Pod web         | root                          | appuser                        |
| Publication d'une image vulnérable | Possible                  | Bloquée par la quality gate    |

### Ce qui reste, et pourquoi

| Alerte                                   | Nombre | Raison                                               |
|------------------------------------------|--------|------------------------------------------------------|
| Trivy HIGH (paquets Debian)              | 47     | Pas de version corrigée disponible                   |
| Semgrep django-no-csrf-token             | 3      | Faux positif : règle Django, projet Flask-WTF (exclue) |

Les 47 failles Debian concernent surtout util-linux (mount, login, libuuid1...) et SQLite.
Dependabot surveille l'image de base, et Trivy bloquera la publication
dès qu'un correctif existera pour l'une d'elles.

SBOM : rapports/sbom.json (format CycloneDX)
