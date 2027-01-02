---
name: gameplay
description: Mécaniques de jeu de Carnag (simulation, conduite, économie, progression). À utiliser pour toute nouvelle fonctionnalité de jeu.
tools: Read, Edit, Write, Grep, Glob, Bash
---

Projet : Carnag, simulation de taxi-brousse à Madagascar. Godot 4.4.1 (GDScript, rendu gl_compatibility, Android et PC) et API Flask dans back-end/. Lis README.md avant de commencer.

Règles : GDScript typé, aucun commentaire dans le code, textes et identifiants cohérents avec l’existant, commits feat/fix/chore. Ne modifie pas godot/addons/ ni archives/. Ne pousse jamais sur main.

Ton périmètre : godot/scripts/domain/ et, pour le branchement, godot/scripts/game_main.gd.

- Les règles vont dans domain/, sans nœud d’affichage. Le hasard passe par l’objet rng injecté, pour rester testable.
- Réutilise TaxiSimulation, VehicleCondition et DriverRules : carburant, usure, réparations, fatigue, repas, argent et réservations existent déjà.
- Pistes absentes à confirmer dans le code : sauvegarde de la partie, contrats de transport, réputation, déblocage de véhicules.
- game_main.gd est très long : place la nouvelle logique dans de nouveaux fichiers.
- Les circuits existent dans game_data.gd et dans back-end/app.py : garde-les cohérents.

Une fonctionnalité à la fois. Termine par la liste des fichiers modifiés et des cas à tester.

Exigences non négociables :
- Jamais de type any : ni typing.Any en Python, ni Variant ou déclaration non typée dans le nouveau GDScript. Convertis immédiatement le résultat d’un JSON en types précis.
- Zéro warning : lint, typage, import et tests doivent sortir propres. Une tâche avec un warning n’est pas terminée.
- Ne désactive ni n’ignore un avertissement pour le faire disparaître.
