# Données de la carte

Les régions sont dans `regions/` (24 fichiers JSON, champ `statut` : « à valider »).

## Contours officiels (à télécharger une fois)

La carte utilise les contours administratifs si le fichier `madagascar_adm1.geojson` est présent dans ce dossier. Sinon, elle affiche une silhouette approximative.

Source recommandée : geoBoundaries gbOpen, niveau ADM1, version simplifiée pour le web.
- Licence : ODbL 1.0 (partage à l'identique). Il faut citer geoBoundaries et OpenStreetMap, et conserver la licence sur les données dérivées.
- Ou : OCHA COD-AB Madagascar (24 régions, 2026), licence CC BY-IGO.

Nommez le fichier `madagascar_adm1.geojson` et placez-le dans ce dossier. Chaque entité doit avoir une propriété `shapeName` ou `name` correspondant au nom de la région.
