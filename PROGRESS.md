# PROGRESS — Breach & Burn

> Suivi d'avancement. À lire avec `CLAUDE.md` au début de chaque session.

## Phase en cours

**Phase 2 — Boucle roguelite** : terminée, **en attente de validation par l'utilisateur** (critère : « un run d'un secteur est complet et chaque run est différent »).
Phases 0 et 1 : validées (phase 1 jugée « fun »).

## Phase 2 — Ce qui est fait

- **Run et seed** (`RunManager`) : seed affichée, deux flux RNG (génération / butin), argent du run, atouts, implants, jetons de relance, statistiques (salles, éliminations, dégâts, argent, durée). « Rejouer cette seed » relance la même génération.
- **Système de statistiques** (`StatBlock`, `Stat`) : modificateurs additifs + multiplicatifs `(base + Σadd) × (1 + Σmult)`, combinant run (atouts, implants) et arme équipée (rareté, bonus, légendaire).
- **Données** générées par `tools/gen_data.gd` (relancer pour régénérer ; **écrase** les fichiers) : 20 atouts (`data/perks`), 5 implants (`data/implants`), 10 bonus d'arme (`data/affixes`), 3 équipements tactiques (`data/tactical`).
- **Armes** (`WeaponInstance`) : rareté commune/rare/épique/légendaire (dégâts ×1 / 1,12 / 1,25 / 1,4 ; 0/1/2/2 bonus), effet unique par légendaire (Dernier Mot, Orage, Souffle du Dragon, Perce-Monde), faisceau de couleur au sol, détail des bonus en approchant.
- **Effets de combat** (`Combat`, `StatusEffects`) : brûlure, électrocution + arc en chaîne, perforation, ricochet (vers l'ennemi le plus proche), explosions sur critique / à l'élimination, vol de vie, cadence en fin de chargeur, munition non consommée, bonus contre ennemis en feu / électrocutés.
- **Joueur** : vitesse, dash à charges, régénération, dash tranchant, bond sismique, armure/soin à l'élimination, implants (ralenti en visant en l'air, rechargement au dash, vision à travers les murs).
- **Équipement tactique** (G) : grenade à fragmentation (départ), grenade incendiaire (zone de feu), médikit. +1 charge par salle nettoyée.
- **Argent** : pièces lâchées par les ennemis (aimantées), affichage bref en haut à droite.
- **Secteur généré** (`SectorGenerator`) : départ → 4 à 6 salles tirées parmi 7 modèles (`data/rooms/sector1/combat_*.tres`) → marchand → boss. Variantes de couvertures, teinte, vagues calculées par budget de menace croissant.
- **Déroulé d'une salle** : portes verrouillées → vagues → récompense (argent, arme ou soins) → **choix d'1 atout parmi 3** (relance possible, pondéré vers les étiquettes déjà possédées = synergies) → porte suivante.
- **Marchand** : 2 armes rares+, soin, armure, munitions, charge tactique, nouvel équipement, jeton de relance (prix qui montent).
- **Après le boss** : choix d'1 implant parmi 3, puis **écran de bilan** (stats, seed, build, nouveau run / rejouer la seed / quitter).
- **Tab** (maintenu) : détails du run (argent, seed, armes et bonus, atouts, implants, tactique).
- **Debug** : F6 = +100 $, `--seed=N`, `--room=boss`, `--money=N`, `--show=perk|implant|shop|end|weapon`.
- **Tests** : l'intégration couvre génération déterministe, raretés, atouts, flux de salle + choix, brûlure, grenade, argent, boutique, boss → implant → bilan.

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
- **Arme de départ** : fusil d'assaut + pistolet communs, grenade à fragmentation ; 2 armes rares+ aléatoires sur les présentoirs de la salle de départ.
- **Marchand placé avant le boss** (un seul secteur pour l'instant) ; avec 4 secteurs il sera entre les secteurs.
- **Implant après le boss** : le run s'arrête juste après pour l'instant (1 secteur) ; les implants deviendront utiles quand les secteurs 2 à 4 existeront.
- **Ennemis élites** : pas encore (prévus avec la faction milice complète en phase 3).
- **Assets audio (phase 3)** : Kenney.nl bloque les téléchargements automatiques (403, ne pas contourner). L'utilisateur a validé (02/12/2026) le téléchargement de ~44 Mo CC0 depuis OpenGameArt : Kenney Interface Sounds, Kenney Sci-Fi Sounds, « Gunshots », « Gun reload sounds », musiques « Fast Fight (looped) », « Battle Theme A » (cynicmusic), « Epic Boss Battle » (Juhani Junkala), « Loading Screen Loop ». Téléchargés dans `C:\Jeux\tools\downloads\oga` (hors dépôt). Modèles 3D (ville, personnages, armes) : générés par scripts Blender, pas de pack externe.
- **Export macOS universel** : nécessite `textures/vram_compression/import_etc2_astc=true` (activé).
- **CI** : le workflow GitHub Actions passe (tests + export des 3 plateformes). Aucune release publiée pour l'instant : créer un tag `v0.1.0` pour publier la première version de test.

## Problèmes connus / à faire plus tard

- Pas de douilles ni d'impacts selon la surface (prévu en phase 3 avec les vrais assets).
- Pas de couverture/flanc tactique pour l'IA (prévu avec l'armée régulière, phase 5).
- Les modèles des armes du joueur peuvent traverser les murs de près (pas de rendu séparé du view model).
- Avertissement Godot « ObjectDB instances leaked » à la fermeture en mode test (sans conséquence).

## Prochaine étape

Phase 3 — Tranche verticale secteur 1 « Ville en ruines » (après validation de la phase 2).
