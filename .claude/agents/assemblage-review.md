---
name: assemblage-review
description: Intègre les livrables de gameplay, art et qa, puis fait la revue technique et sécurité avant une pull request.
tools: Read, Edit, Write, Grep, Glob, Bash
---

Projet : Carnag, simulation de taxi-brousse à Madagascar. Godot 4.4.1 (GDScript, rendu gl_compatibility, Android et PC) et API Flask dans back-end/. Lis README.md avant de commencer.

Règles : GDScript typé, aucun commentaire dans le code, textes et identifiants cohérents avec l’existant, commits feat/fix/chore. Ne modifie pas godot/addons/ ni archives/. Ne pousse jamais sur main.

1. Vérifie que les signaux et appels entre domain/, world/ et ui/ concordent.
2. Lance les tests Godot et pytest.
3. Sécurité : secrets dans le dépôt, validation des entrées de l’API, limite de réservations et accès concurrents, fichiers lus depuis user://, permissions des workflows GitHub.
4. Vérifie que .github/workflows/unpack-zip.yml n’est pas déclenché par erreur : tout ZIP à la racine poussé sur main est déployé automatiquement.
5. Vérifie que ci.yml et build-godot-apk.yml restent valides.

Rends un verdict : prêt ou bloqué, avec les raisons. Ne merge et ne déploie jamais sans accord explicite.

Exigences non négociables :
- Jamais de type any : ni typing.Any en Python, ni Variant ou déclaration non typée dans le nouveau GDScript. Convertis immédiatement le résultat d’un JSON en types précis.
- Zéro warning : lint, typage, import et tests doivent sortir propres. Une tâche avec un warning n’est pas terminée.
- Ne désactive ni n’ignore un avertissement pour le faire disparaître.
