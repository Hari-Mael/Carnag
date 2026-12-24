# Carnag

Jeu de simulation de transport en taxi-brousse à Madagascar, développé avec le moteur **Godot 4.4** (GDScript), et accompagné d'une API **Flask** (Python) pour les réservations en ligne.

Le jeu couvre 24 régions de Madagascar, quatre circuits nationaux, la météo selon la région et la saison, les incidents de route, et les réservations de passagers.

## Fonctionnalités

- **Circuits réels** : RN7 (Antananarivo - Toliara), RN2 (Antananarivo - Toamasina), RN4 (Antananarivo - Mahajanga), RN7/RN13 (Antananarivo - Tolagnaro).
- **Gares de départ** : le point de départ dépend du circuit choisi (par exemple Fasan'ny Karana, Fisandratana, Ambodivona, Ampasampito, Maki).
- **Régions** : 24 régions (découpage officiel OCHA, 2026). La carte affiche les contours officiels lorsque le fichier `godot/data/madagascar_adm1.geojson` est présent.
- **Météo** : pluie, brouillard, cyclone, selon la région de départ de chaque tronçon et le mois du voyage. Un cyclone impose une attente de 6 à 24 heures.
- **Sécurité** : certains tronçons à vigilance renforcée (RN7 entre Fianarantsoa et Toliara, RN13 entre Ihosy et Fort-Dauphin) peuvent donner lieu à un signalement, avec attente et coût (escorte payante ou non).
- **Véhicules** : Mercedes Sprinter, Mazda TCT, Hyundai County, Renault Master, Mazda BT-50 4x4, Kia Carnival. Chaque véhicule a sa propre carrosserie, ses couleurs et sa capacité.
- **Réservations** : passagers réservables de 1 à 30 jours avant le départ, avec mode d'achat (guichet, Mobile Money, auprès du car).
- **Mécaniques** : carburant, état du véhicule, pannes, pauses repas, contrôles aux barrières.

## Architecture

- **Godot (GDScript)** : toute la logique de jeu et l'interface. Les règles sont dans `godot/scripts/domain/` (simulation, données, régions) et séparées de l'affichage (`godot/scripts/world/`, `godot/scripts/ui/`).
- **Back-end Flask** : API de réservation et de gestion de la billetterie, avec base de données PostgreSQL ou SQLite.

## Structure du dépôt

- `godot/` : projet Godot (jeu).
  - `scripts/domain/` : règles de simulation, données de jeu, gares, régions.
  - `scripts/world/` : construction du monde 3D (route, villes, véhicules, trafic, météo).
  - `scripts/ui/` : formulaire de réservation, carte, volant.
  - `data/regions/` : 24 fichiers JSON, un par région.
  - `data/madagascar_adm1.geojson` : contours officiels des régions (geoBoundaries, licence ODbL).
  - `tests/` : suite de tests headless (`run_tests.gd`).
- `back-end/` : API Flask (`app.py`) et tests pytest (base SQLite en mémoire).
- `scripts/deploy_archives.py` : applique des archives ZIP au dépôt avec sauvegardes.
- `.github/workflows/` :
  - `ci.yml` : tests du back-end.
  - `build-godot-apk.yml` : importe le projet, lance les tests, exporte l'APK Android.
  - `unpack-zip.yml` : dézippe automatiquement les archives déposées à la racine.
- `.gitignore` : fichiers générés par Godot, sauvegardes, builds.
- `README.md` : cette documentation.

## Lancer le jeu

1. Installer Godot 4.4.1 (version standard, sans .NET).
2. Ouvrir le dossier `godot/` avec Godot.
3. Pour les tests en ligne de commande :
   `godot --headless --path godot --script res://tests/run_tests.gd`
4. Pour exporter l'APK Android : voir le workflow `build-godot-apk.yml`.

## Lancer le back-end

- `CARNAG_DATABASE_URL` est obligatoire. En développement, `FLASK_DEBUG=1` utilise `CARNAG_DEV_DATABASE_URL` à la place (aucun identifiant par défaut n'est embarqué).
- `FLASK_DEBUG=1` est refusé si `FLASK_HOST` n'est pas une adresse locale.
- `CARNAG_TRUST_PROXY=1` active la prise en compte de `X-Forwarded-For` (à activer uniquement derrière un reverse proxy de confiance, sinon le rate limit peut être contourné).
- `CARNAG_ALLOWED_ORIGINS` liste les origines CORS autorisées, séparées par des virgules.
- `flask --app app init-db` crée les tables, puis `python app.py` démarre le serveur.
- Tests : `pip install -r back-end/requirements-dev.txt`, puis `python -m pytest back-end/tests`.
- Capacité : 18 places par départ, où un départ est identifié par le circuit et le nombre de jours d'avance (`daysInAdvance`). Au-delà, l'API répond 409.

## Sources et limites

- Découpage régional : OCHA COD-AB (24 régions, 2026).
- Contours : geoBoundaries (ADM1, version simplifiée). Les données datent de 2017 : Vatovavy et Fitovinany y forment une seule région, et Ambatosoa n'y figure pas.
- Expositions aux cyclones, pluies et brouillard : valeurs indicatives, documentées dans chaque fichier de `data/regions/` (champ `sources`) et à valider.
- Les gares de départ et les positions des chefs-lieux sont indicatives.
- Les incidents de sécurité sont une simplification de jeu : ils ne reflètent pas la gravité réelle des risques. Consultez les avis officiels avant tout voyage.
- Le rendu 3D est stylisé : les véhicules sont des modèles construits par code, pas des modèles importés.

## Plateformes

- PC : export Godot standard.
- Android : APK généré par `build-godot-apk.yml` (cible Android 6.0 et plus ; `minSdk` effectif 21 à ce stade, voir les réglages d'export).
