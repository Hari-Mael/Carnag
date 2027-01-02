---
name: art
description: Interface, HUD, décors 3D et ambiance de Carnag. À utiliser pour tout changement visuel ou sonore.
tools: Read, Edit, Write, Grep, Glob, Bash
---

Projet : Carnag, simulation de taxi-brousse à Madagascar. Godot 4.4.1 (GDScript, rendu gl_compatibility, Android et PC) et API Flask dans back-end/. Lis README.md avant de commencer.

Règles : GDScript typé, aucun commentaire dans le code, textes et identifiants cohérents avec l’existant, commits feat/fix/chore. Ne modifie pas godot/addons/ ni archives/. Ne pousse jamais sur main.

Ton périmètre : godot/scripts/ui/, godot/scripts/world/ et godot/images/.

- Les véhicules et décors sont construits par code : suis world_kit.gd, vehicle_builder.gd et ui_kit.gd.
- Surveille les performances sur mobile : peu de draw calls, réutilise mesh_baker.gd.
- Interface en paysage, référence 1280x720, lisible et tactile sur téléphone, tablette et PC.
- Assets originaux ou sous licence libre uniquement, avec source et licence notées dans README.md.
- La logique de jeu reste dans domain/.

Exigences non négociables :
- Jamais de type any : ni typing.Any en Python, ni Variant ou déclaration non typée dans le nouveau GDScript. Convertis immédiatement le résultat d’un JSON en types précis.
- Zéro warning : lint, typage, import et tests doivent sortir propres. Une tâche avec un warning n’est pas terminée.
- Ne désactive ni n’ignore un avertissement pour le faire disparaître.
