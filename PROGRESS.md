# PROGRESS — Breach & Burn

> Suivi d'avancement. À lire avec `CLAUDE.md` au début de chaque session.

## Phase en cours

**Phase 0 — Mise en place** : terminée, en attente de validation par l'utilisateur.

## Phase 0 — Checklist

- [x] Vérification de l'environnement (git présent ; Godot, Blender, gh absents ; winget indisponible)
- [x] Outils installés en version portable dans `C:\Jeux\tools` (hors dépôt)
- [x] Chemins des outils enregistrés dans `tools/local/paths.cmd` (ignoré par Git)
- [x] Projet Godot configuré : Forward+, actions d'entrée (touches physiques + manette), couches physiques, bus audio, autoloads, traduction CSV
- [x] Structure de dossiers
- [x] `README.md`, `CREDITS.md`, `PROGRESS.md`
- [x] Scène de démarrage + test headless + mode capture
- [x] Dépôt GitHub public créé et poussé : https://github.com/GodSaucisse/breach-and-burn
- [ ] Validation utilisateur

## Environnement

| Outil | Version | Emplacement |
|-------|---------|-------------|
| Godot | 4.7.2 stable (standard) | `C:\Jeux\tools\godot\` |
| Blender | 5.3.0 | `C:\Jeux\tools\blender\` |
| GitHub CLI | 2.106.0 | `C:\Jeux\tools\gh\` |
| Git | système | `C:\Program Files\Git` |

Les chemins exacts sont dans `tools/local/paths.cmd` (variables `GODOT`, `GODOT_CONSOLE`, `BLENDER`, `GH`).

## Commandes utiles

- Lancer le jeu : double-clic sur `play.bat`
- Tests headless : `"%GODOT_CONSOLE%" --headless --path . --script res://tests/run_tests.gd`
- Smoke test : `"%GODOT_CONSOLE%" --headless --path . -- --smoke-test`
- Capture d'écran : `"%GODOT_CONSOLE%" --path . -- --capture=<chemin.png> [--capture-delay=<frames>]`
- Réimport (après ajout d'assets / CSV) : `"%GODOT_CONSOLE%" --headless --path . --import`

## Décisions prises

- **winget indisponible** sur le PC (App Installer trop ancien) → outils téléchargés en **versions portables officielles** dans `C:\Jeux\tools`.
- **Couches physiques 3D** : 1 world, 2 player, 3 enemy, 4 player_hurtbox, 5 enemy_hurtbox, 6 player_projectile, 7 enemy_projectile, 8 pickup, 9 interactable, 10 trigger.
- **Bus audio** : Master, Music, SFX, Voice, UI (`assets/audio/default_bus_layout.tres`).
- **Traductions** : `data/i18n/strings.csv` (colonnes fr, en), langue de repli `fr`.
- **Manette** : saut A, accroupi B, recharger X, arme suivante Y, sprint L3, dash R3, tactique LB, capacité RB, tir RT, visée LT, interagir croix haut, détails Back, pause Start. (À revoir en phase 3.)
- **Autoload `Debug`** ajouté (mode capture, futures commandes debug), actif seulement dans les builds de debug.

## Problèmes connus

- Aucun pour l'instant.

## Git

- Identité Git locale au dépôt : GodSaucisse, adresse noreply GitHub (pas l'email réel).
- gh connecté (compte GodSaucisse, HTTPS).

## Prochaine étape

Phase 1 — Prototype jouable (après validation de la phase 0).
