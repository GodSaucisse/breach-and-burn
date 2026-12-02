# PROGRESS — Breach & Burn

> Suivi d'avancement. À lire avec `CLAUDE.md` au début de chaque session.

## Phase en cours

**Phase 1 — Prototype jouable** : terminée, **en attente de validation par l'utilisateur** (critère : « tirer et se déplacer est fun »).
Phase 0 : validée.

## Phase 1 — Ce qui est fait

- **Joueur** (`scripts/player/player.gd`) : marche, sprint, saut + double saut, coyote time, buffer de saut, saut à hauteur variable, accroupi, glissade (sprint + accroupi, aussi à l'atterrissage), dash (recharge 1,1 s), escalade automatique des rebords (mantle), FOV dynamique (sprint/glissade/dash/visée), balancement, tremblement d'écran, recul, santé + armure, vue à la manette.
- **Armes** (`scripts/player/weapon_manager.gd`, données `data/weapons/*.tres`) : pistolet, fusil d'assaut, fusil à pompe, fusil de précision (lunette). Hitscan, dispersion + bloom, chute de dégâts, critiques à la tête, rechargement, visée, 2 emplacements, ramassage (F) avec dépôt de l'arme remplacée, modèles procéduraux remplaçables (`WeaponData.view_model`).
- **Ennemis** (`scripts/enemies/enemy.gd`, `data/enemies/*.tres`) : voyou (pistolet, rafales courtes), fusilier (rafales longues, **laser de visée** avant de tirer), chargeur (fusil à pompe de près + **charge** annoncée). Projectiles lents et esquivables, visière qui s'illumine avant chaque attaque, son d'alerte, barre de vie au-dessus de la tête, butin (soin, armure, munitions).
- **Mini-boss Brutus** (`scripts/enemies/boss_brute.gd`) : phase 1 = éventails de projectiles + charge annoncée par une bande rouge au sol (étourdi s'il percute un mur) ; phase 2 (< 50 %) = cri + renforts + onde de choc au sol annoncée par un cercle rouge (sauter pour l'éviter).
- **Niveau** (`scripts/level/`, `data/rooms/proto_*.tres`) : salle de départ (armes + aide des contrôles), 3 salles de combat à vagues, arène du boss, couloirs, portes verrouillées (rouge) / ouvertes (vert), navigation calculée au lancement.
- **HUD** (`scripts/ui/hud.gd`) : santé/armure, munitions, dash, réticule dynamique, hitmarker (blanc/jaune critique/rouge élimination), chiffres de dégâts, indicateur de direction des tirs reçus, vignette rouge santé basse, barre de boss, bannières de vague, sous-titres radio, écran de mort/victoire avec statistiques et seed.
- **Menu pause** (Échap) : reprendre, sensibilité, FOV, recommencer, quitter (réglages sauvés dans `user://settings.cfg`).
- **Sons** : sons provisoires générés par code (`AudioManager`), remplaçables en déposant `assets/audio/sfx/<nom>.ogg|wav`.
- **Debug** (builds debug uniquement) : F1 invincible, F2 tuer la salle, F3 salle suivante, F4 boss, F5 FPS. Arguments : `--room=N`, `--enter`, `--god`, `--capture=…`, `--test`, `--smoke-test`.
- **Tests** : `tests/run_tests.gd` (config) + `tests/integration_test.gd` (partie simulée : salle, tir, critique, vagues, dégâts, saut, boss, victoire).
- **Publication** : `export_presets.cfg` + `.github/workflows/release.yml` (export Windows/Linux/macOS ; release automatique sur tag `v*`).

## Commandes utiles

(`%GODOT_CONSOLE%` est défini dans `tools/local/paths.cmd`.)
- Jouer : double-clic sur `play.bat`
- Tests config : `"%GODOT_CONSOLE%" --headless --path . --script res://tests/run_tests.gd`
- Test de partie : `"%GODOT_CONSOLE%" --headless --path . -- --test`
- Capture : `"%GODOT_CONSOLE%" --path . -- --room=2 --enter --god --capture=<chemin.png> --capture-delay=300`
- Réimport (après ajout de scripts `class_name`, assets ou CSV) : `"%GODOT_CONSOLE%" --headless --path . --import`

## Environnement

| Outil | Version | Emplacement |
|-------|---------|-------------|
| Godot | 4.7.2 stable (standard) | `C:\Jeux\tools\godot\` |
| Blender | 5.3.0 | `C:\Jeux\tools\blender\` |
| GitHub CLI | 2.106.0 | `C:\Jeux\tools\gh\` |
| Git | système | `C:\Program Files\Git` |

GPU de l'utilisateur : **Intel Iris Plus** (portable).

## Décisions prises

- **winget indisponible** → outils en versions portables dans `C:\Jeux\tools`.
- **Rendu Windows = Direct3D 12** (`rendering_device/driver.windows="d3d12"`) : le pilote Vulkan de l'Intel Iris Plus de l'utilisateur casse le rendu (géométrie invisible / noire). Linux et macOS restent sur Vulkan/Metal.
- **Couches physiques 3D** : 1 world, 2 player, 3 enemy, 4 player_hurtbox, 5 enemy_hurtbox, 6 player_projectile, 7 enemy_projectile, 8 pickup, 9 interactable, 10 trigger (constantes dans `scripts/systems/layers.gd`).
- **Bus audio** : Master, Music, SFX, Voice, UI.
- **Traductions** : `data/i18n/strings.csv` (fr, en), repli `fr`. Tous les textes affichés passent par des clés.
- **Manette** : saut A, accroupi B, recharger X, arme suivante Y, sprint L3, dash R3, tactique LB, capacité RB, tir RT, visée LT, interagir croix haut, détails Back, pause Start. (À revoir en phase 3.)
- **Ennemis** : tirent des projectiles lents et visibles (pas de hitscan) pour que tout soit esquivable ; le joueur tire en hitscan.
- **Autoloads** ajoutés : `Debug` (outils debug) et `Fx` (effets visuels mutualisés : chiffres de dégâts, traçantes, impacts, projectiles ennemis).
- **Salles du prototype** : enchaînement fixe (départ → cour → entrepôt → place → boss). La génération par seed arrive en phase 2 (le RNG à seed est déjà branché pour les points d'apparition).
- **Arme de départ** : fusil d'assaut + pistolet (munitions infinies au pistolet).
- **Export macOS universel** : nécessite `textures/vram_compression/import_etc2_astc=true` (activé).
- **CI** : le workflow GitHub Actions passe (tests + export des 3 plateformes). Aucune release publiée pour l'instant : créer un tag `v0.1.0` pour publier la première version de test.

## Problèmes connus / à faire plus tard

- Pas de douilles ni d'impacts selon la surface (prévu en phase 3 avec les vrais assets).
- Pas de couverture/flanc tactique pour l'IA (prévu avec l'armée régulière, phase 5).
- Les modèles des armes du joueur peuvent traverser les murs de près (pas de rendu séparé du view model).
- Avertissement Godot « ObjectDB instances leaked » à la fermeture en mode test (sans conséquence).

## Prochaine étape

Phase 2 — Boucle roguelite (après validation de la phase 1).
