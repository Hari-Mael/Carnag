Carnag

Un jeu de simulation multiplateforme (PC & Mobile) développé sous Unity (C#), soutenu par une API Python et des scripts utilitaires JavaScript front-end, reflétant les réalités opérationnelles du transport en taxi-brousse à travers les 23 régions de Madagascar.

Fonctionnalités Clés et Mécaniques Réalistes

* **Trajets et Régions Réels** : Simule les principales routes nationales (telles que la RN7 : Antananarivo - Toliara) en couvrant les zones géographiques, les distances et les contraintes régionales.
* **Flotte de Véhicules et Trafic** : Intègre des véhicules standard de coopérative (Mercedes-Benz Sprinter, Mazda TCT, Hyundai County, Renault Master) et des rencontres dynamiques sur la route (semi-remorques, 4x4, charrettes à zébus).
* **État des Routes** : Intègre des états de route variables (goudron, bosses, nids-de-poule, pistes boueuses) ayant un impact direct sur l'état du véhicule et la consommation de carburant.
* **Contraintes Opérationnelles** : 
  * Contrôles obligatoires aux barrières (frais de *pajak/barazy*).
  * Frais de station de coopérative et structures de prix des billets selon la destination.
  * Pauses repas contrôlées (1 à 1,5 heure) lors des longs trajets.
  * Risques de pannes mécaniques avec des temps de réparation réalistes allant de 3 heures jusqu'à 1 journée complète.
* **Réservations** : Système de réservation pour les passagers prenant en charge des réservations à l'avance de 1 à 30 jours avant le départ.

Architecture du Projet et Technologies

* **Unity (C#)** : Logique de jeu principale, gestion des routes, physique/état du véhicule et interactions utilisateur.
* **Python (Flask)** : API back-end pour la gestion des données de route, de la billetterie et des réservations de passagers.
* **JavaScript** : Scripts utilitaires front-end pour l'intégration du tableau de bord Web et la communication avec l'API.

Structure des Fichiers

* `MadagascarTaxiBrousseGame.cs` - Script C# principal Unity gérant la boucle de gameplay et les règles de simulation.
* `back-end/app.py` - Service back-end Flask pour les requêtes API et la gestion de la base de données.
* `back-end/tests/` - Tests pytest de l'API (base SQLite en mémoire).
* `script.js` - Gestionnaires d'intégration JavaScript.
* `.github/workflows/ci.yml` - Intégration continue (tests back-end, vérification de `script.js`).
* `.gitignore` - Configuration des fichiers à ignorer (Unity et Python).
* `README.md` - Documentation du projet.

Lancer le back-end

* `CARNAG_DATABASE_URL` est obligatoire. En développement, `FLASK_DEBUG=1` utilise `CARNAG_DEV_DATABASE_URL` à la place (aucun identifiant par défaut n'est embarqué).
* `FLASK_DEBUG=1` est refusé si `FLASK_HOST` n'est pas une adresse locale.
* `CARNAG_TRUST_PROXY=1` active la prise en compte de `X-Forwarded-For` (à activer uniquement derrière un reverse proxy de confiance, sinon le rate limit peut être contourné).
* `CARNAG_ALLOWED_ORIGINS` liste les origines CORS autorisées, séparées par des virgules.
* `flask --app app init-db` crée les tables, puis `python app.py` démarre le serveur.
* Tests : `pip install -r back-end/requirements-dev.txt` puis `python -m pytest back-end/tests`.
* Capacité : 18 places par départ, où un départ est identifié par le circuit et le nombre de jours d'avance (`daysInAdvance`). Au-delà, l'API répond 409.

Support Multiplateforme
Conçu pour un déploiement multiplateforme ciblant :
* **Ordinateur (PC / Windows)** via un Build Standalone Unity.
* **Mobile (Smartphones Android)** optimisé pour un déploiement de build mobile (`.apk`).
