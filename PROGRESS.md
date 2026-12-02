# PROGRESS — Breach & Burn

> Suivi d'avancement. À lire avec `CLAUDE.md` au début de chaque session.

## Phase en cours

**Phase 8 — Publication** : terminée, **en attente de validation** par l'utilisateur. **v0.1.0 publiée** : https://github.com/GodSaucisse/breach-and-burn/releases/tag/v0.1.0 (prerelease, Windows 53 Mo, Linux 43 Mo, macOS 75 Mo).
Phases 6 et 7 validées par l'utilisateur. Toutes les phases de la feuille de route sont faites.
Phases 0 à 3 et 5 : validées. Phase 4 : l'utilisateur a demandé de continuer (« reprends ») sans retour détaillé.

## Phase 8 — Ce qui est fait

- Version du projet : **0.1.0** (affichée sur l'écran titre).
- **README** complet : présentation, fonctionnalités, 7 captures (`docs/screenshots/`), téléchargement et installation par système (SmartScreen Windows, `chmod` Linux, **avertissement macOS non signé**), contrôles clavier et manette, développement.
- Notes de version dans `.github/release_notes.md` (utilisées par le workflow, publiées en *prerelease*).
- Secteur Helix encore un peu assombri (soleil 0,75, murs moins blancs) : il restait surexposé en qualité élevée.
- Workflow du tag `v0.1.0` réussi (tests + 3 exports en ~2 min). La version Windows téléchargée depuis la release démarre sans erreur sur la machine de l'utilisateur (D3D12, Intel Iris Plus).
- Publier une nouvelle version : changer `config/version` dans `project.godot`, commit, puis `git tag vX.Y.Z` et `git push origin vX.Y.Z`.

## Phase 7 — Ce qui est fait

- **Performances** : la détection des GPU intégrés ne marchait pas (le pilote D3D12 déclare l'Intel Iris Plus comme « dédié ») → le jeu démarrait en qualité élevée (~30-40 FPS). Détection par le nom de la puce (`Settings.is_low_power_gpu`). Au premier lancement sur GPU intégré : qualité moyenne + **rendu 80 % avec upscaling FSR** → **60 FPS mesurés dans les 4 secteurs** sur la machine de l'utilisateur. FSR s'active dès que l'échelle de rendu est < 100 %.
- **Graphismes** : VSync, limite d'images par seconde (illimité, 30, 60, 120, 144), luminosité.
- **Accessibilité** (nouvel onglet) : **mode daltonien** (protanopie, deutéranopie, tritanopie : filtre plein écran de « daltonisation » `assets/shaders/screen_filter.gdshader`, actif seulement si besoin), sous-titres activables, taille des sous-titres (3 tailles) sur un fond sombre lisible, intensité des tremblements de l'écran, intensité des flashs.
- **Sensations** : **douilles** éjectées (cartouches rouges pour le fusil à pompe), **impacts selon la surface** (béton, bois, terre, métal avec étincelles et son), **traces de balles** qui s'effacent après 10 s (pool de 64), **bruits de pas** selon la surface (plus discrets accroupi), **l'arme se replie contre les murs** (ne les traverse plus).
- Surfaces : méta `surface` sur les corps physiques (`Level._box`, `CityDresser.surface_for`) ; sols et murs en métal dans le complexe Helix.
- **Équilibrage** : fusil de précision 125 dégâts et cadence 1,0 (tue un soldat d'un tir au corps), fusil à pompe 14 × 9, carabine 32.
- **Secteur Helix** moins surexposé (soleil, ambiance et sol plus sombres) : il était presque blanc en qualité moyenne.
- **QG** : les opérateurs de l'alignement du Recruteur sont de vrais modèles 3D aux couleurs de l'opérateur (silhouette sombre s'il est verrouillé, lumière sur l'opérateur choisi), Bulldozer plus grand, Flicker plus petit.
- **Tests** : surface du sol, trace de balle, filtre daltonien, option de tremblement.
- **Debug** (builds debug) : `--quality=0..2`, `--scale=0.5..1`, `--colorblind=N`, `--fire` (tir continu), `--options=<onglet>` (titre), `--look=<poste>` (QG).

## Phase 6 — Ce qui est fait

- **6 opérateurs** (`data/operators`, générés par `tools/gen_data.gd`), chacun avec arme, stats, capacité (Q / A en AZERTY / RB), **passif** (`OperatorData.passive_stats`, ajouté aux stats du run) et répliques (début de run, capacité, élimination de temps en temps) :
  - **Torch** (gratuit) : grenade surchargée ; passif : petite explosion à l'élimination.
  - **Bulldozer** (120) : bouclier ; passif : +3 armure par élimination.
  - **Flicker** (150, PM, 80 PV, rapide) : **Fantôme** = recharge tous les dashs + invisible 4 s (les ennemis normaux perdent sa trace, annulent leur attaque ; les boss continuent) ; passif : +1 charge de dash, recharge −15 %.
  - **Hawk** (160, fusil de précision) : **drone de reconnaissance** (`ReconDrone`) qui marque tous les ennemis 9 s (visibles à travers les murs, +20 % de dégâts subis) ; passif : +25 % dégâts critiques.
  - **Patch** (150, fusil à pompe) : **station de soin** au sol (`HealStation`, 14 PV/s puis armure, 9 s) ; passif : régénération 2 PV/s.
  - **Sprocket** (180, **carabine**) : **tourelle automatique** (`AutoTurret`, 16 s, vise l'ennemi visible le plus proche) ; passif : +1 charge tactique.
- **Carabine** (`data/weapons/carbine.tres`, modèle Blender, semi-auto précise ; légendaire « Clé à molette » : perforation +2 et explosion à l'élimination ; débloquable à l'Armurier pour 45).
- **34 atouts** (+14) : balles vampires, perforantes, billard, blindage lourd, chargeur brûlant, infirmier de terrain, **tacticien** (recharge de capacité), récupérateur (charge tactique à l'élimination), coup de grâce (ennemis < 35 % PV), bout portant (< 8 m), longue portée (> 25 m), haute voltige (en l'air), feu de forêt (brûlures), porte-bonheur. Nouvelle étiquette « Capacité ». 7 d'entre eux se débloquent à l'Armurier.
- **12 implants** (+7) : Surcadençage (capacité −35 %), **Noyau Phénix** (une réanimation par run à 50 % + explosion), Poussée d'adrénaline (dash rendu à l'élimination), Nano-armure (armure qui se régénère), Cœur d'orage, Protocole fantôme (invisible 1 s après un dash), Batterie cinétique (+50 % dégâts 2 s après un dash).
- Bonus « situationnels » regroupés dans `Combat._situational_mult` (distance, en l'air, PV bas, marquage, après dash).
- **Niveaux d'alerte** (0 à 5, cumulatifs) : 1 élites plus fréquentes · 2 ennemis plus rapides · 3 soins −40 % · 4 ennemis +25 % PV · 5 boss +40 % PV et ennemis +15 % dégâts. Récompense : **+25 % de Données Helix par niveau**. Débloqués par victoire (gagner au niveau N débloque N + 1). Sélecteur −/+ chez la Commandante, niveau affiché sur le bilan. Sauvegarde : `max_alert`, `selected_alert` (anciens fichiers compatibles).
- **Intro** (`scenes/ui/intro.tscn`) : 5 messages de la Commandante tapés comme une transmission radio sur une carte tactique animée. Affichée une fois au premier « Jouer » (`intro_seen` sauvegardé), passable avec Échap, rejouable depuis la Commandante.
- **Messages radio** : réplique de boss propre à chaque secteur (avant, « Le Baron » était annoncé partout), première élite du run, PV bas (une fois par secteur), chef d'escouade abattu (officier / technicien), mort, niveau d'alerte, réplique de l'opérateur au départ. Les sous-titres sont maintenant **mis en file d'attente** (plus d'écrasement) avec un petit grésillement radio, durée selon la longueur du texte.
- Corrections : ligne « Seed » du panneau de la Commandante (texte vertical), erreur « null instance » quand une apparition d'ennemi se terminait après un changement de secteur.
- **Tests** : 15 nouvelles vérifications (nombre d'atouts/implants, textes, chaque capacité, coup de grâce, tacticien, Noyau Phénix, alerte 4, déblocage d'alerte).
- **Debug** : `--intro`, `--operator=<id>`, `--max-alert=N` (builds debug), `--alert=N` (niveau du run), `--use-ability` (déclenche la capacité après 1 s).

## Phase 5 — Ce qui est fait

- **Run complet en 4 secteurs** (`SectorData`, `data/sectors/*.tres`) : secteur → boss → implant → zone de repos avec marchand → secteur suivant. Le joueur garde armes, atouts, implants et argent ; soin de 50 % et +2 charges tactiques entre secteurs. Victoire après PROMETHEUS.
- Chaque secteur définit : faction (pool d'ennemis, max par vague, profondeur mini), budget de menace, part de contournement, palette (ciel, soleil, brouillard, ambiance), thème de décor, boss. Les secteurs 2 à 4 réutilisent les plans de salles du secteur 1 avec leur palette et leur kit ; chaque secteur a son arène de boss (`data/rooms/sectorN/boss.tres`).
- **IA tactique** (comportement TACTICAL) : se met à couvert derrière les couvertures de la salle (côté opposé au joueur), rôle « contourneur » selon la faction (armée 25 %, mercenaires 35 %, Helix 50 %), grenade si le joueur reste caché 3 s, repli sous 30 % de PV.
- **Armée** (secteur 2) : fantassin, mitrailleur (laser, longues rafales), grenadier (grenades annoncées), soldat au bouclier (frontal −80 %), **officier** (bannière, aura +25 % dégâts / +15 % vitesse ; sa mort désorganise l'escouade), chiens d'attaque (morsure).
- **Mercenaires** (secteur 3) : mercenaire d'assaut, lance-roquettes (projectile lent explosif), lanceur de flashs (écran blanc selon l'orientation du joueur), élite en armure, tireur des grues.
- **Helix** (secteur 4) : soldat exosquelette, drone volant, robot de sécurité (charge + coup), soldat à bouclier énergétique, tireur laser, **technicien** (répare les alliés, déploie des drones, coordonne : sa mort désorganise).
- **Boss** (`BossBase` + sous-classes) : **Vautour** (hélicoptère en vol : balayage mitrailleuse, salves de roquettes, largage de soldats ; queue exposée après les salves), **Kraken** (onde de choc, barrage, charge, **phase bouclier** : il faut le contourner, sac dorsal = point faible), **PROMETHEUS** (rayon laser balayant annoncé par une bande au sol, essaim de missiles, onde de choc, drones ; **noyau exposé ×3** après le rayon ou une charge contre un mur). 3 phases chacun, répliques.
- **Kits Blender** : base militaire (bunker, préfabriqués, grillage, barrières olive, caisses de munitions, camion, fûts, hérissons), port (entrepôt + néon, piles de conteneurs, palettes, conteneur, bollards, lampadaire néon, **pluie**), complexe Helix (panneaux blancs à bandes cyan lumineuses, vitres, écrans holo, barrières, baies serveurs, nacelle, hologrammes, plantes). Pièces lumineuses = matériaux `emit_*` conservés.
- **Modèles** : chien, drone, robot, hélicoptère Vautour, méca PROMETHEUS (pièces nommées pour l'animation : pattes, rotors).
- **Tests** : transition secteur 1 → 2 (zone de repos + marchand), apparition de PROMETHEUS, bilan après le boss final.
- **Debug** : `--sector=N` (1 à 4) avec `--room=boss`.

## Phase 4 — Ce qui est fait

- **Sauvegarde** (`SaveManager`, `user://save.json`, version 1 + migration prévue) : Données Helix, déblocages, améliorations, opérateur choisi, statistiques (runs, victoires, record, éliminations). Sauvegarde automatique à chaque changement. Les tests (`--test`) et `--fresh-save` n'écrivent jamais la sauvegarde.
- **Données Helix** gagnées pendant le run : +2 par salle, +4 par élite, +40 boss, +25 victoire. Versées à la fin du run (mort, victoire ou abandon) et affichées sur le bilan.
- **QG 3D** (`scenes/hub/hub.tscn`) : hangar parcourable, 4 postes avec personnage (soldat recoloré), répliques, accessoires (table de carte, râtelier avec toutes les armes, établi holographique, alignement des opérateurs). Le hangar s'équipe avec la progression (bannières, véhicule, caisses).
- **Commandante** : briefing, opérateur déployé, statistiques, seed optionnelle, **Lancer l'opération**. (Niveaux d'alerte affichés comme « bientôt » : prévus en phase 6.)
- **Armurier** : débloque des armes (fusil de précision 60, PM 50, mitrailleuse légère 80) et 8 atouts (30 à 60). Les éléments verrouillés n'apparaissent pas dans les runs.
- **Ingénieure** : 8 améliorations permanentes à niveaux (PV, armure, vitesse, dégâts, chance de rareté, argent de départ, jetons de relance, recharge du dash), intégrées au système de statistiques.
- **Recruteur / opérateurs** (`OperatorData`, `data/operators`) : **Torch** (fusil d'assaut, grenade surchargée) et **Bulldozer** (150 PV / 75 armure, plus lent, mitrailleuse légère, **bouclier déployable** 8 s qui arrête les balles ennemies ; coût 120). Capacité sur Q (A en AZERTY) / RB, affichée dans le HUD avec son temps de recharge.
- **Nouvelles armes** : mitrailleuse légère et pistolet-mitrailleur (modèles Blender + légendaires « Tempête d'acier » et « Essaim »).
- **Parcours** : titre → QG → opération → bilan → **retour au QG** (ou rejouer la seed). Pause → « Recommencer » ramène au QG.
- **Tests** : progression (achat d'amélioration, effet sur les PV, déblocage, opérateurs, bouclier, versement des Données Helix).
- **Debug** : `--hub` ouvre le QG, `--panel=commander|armourer|engineer|recruiter`, `--fresh-save`.

## Phase 3 — Ce qui est fait

- **Écran titre** (`scenes/ui/title_screen.tscn`, scène principale) : Jouer (seed optionnelle), Options, Quitter, fond animé (skyline en ruines). Les arguments debug/test lancent directement la partie.
- **Options complètes** (`OptionsMenu`, depuis le titre et la pause) : sensibilité souris/manette, aide à la visée, FOV, inversion Y ; volumes des 5 bus ; qualité (basse/moyenne/élevée), affichage (fenêtré/plein écran/sans bordure), taille de fenêtre, résolution 3D ; **remappage** clavier/souris et manette (sauvegardé dans `user://settings.cfg`, bouton de réinitialisation).
- **Manette** : navigation des menus (focus), libellés des boutons selon le dernier périphérique utilisé, **aide à la visée** (ralentissement + léger magnétisme, réglable).
- **Audio CC0** (OpenGameArt, voir `CREDITS.md`) : tirs, rechargements, interface, explosions ; **musique dynamique** avec fondus (menu, exploration, combat, boss). Tout son peut être remplacé en déposant `assets/audio/sfx/<nom>.ogg|wav`.
- **Milice complète** : voyou, fusilier, chargeur + **lanceur de cocktails** (zone de feu annoncée par un cercle rouge), **tireur des toits** (laser, se place sur les points hauts), **pick-up armé** (véhicule fixe, mitrailleuse, tireur exposé = point faible). Apparition progressive selon la profondeur.
- **Élites** (6 % + 4 %/salle) : contour doré + étiquette, ×2,2 PV, modificateur Blindé (−40 % dégâts), Rapide, ou Explosif (explosion annoncée à la mort), triple argent + butin garanti.
- **Boss « Le Baron »** (`scripts/enemies/boss_baron.gd`) : blindé improvisé avec tourelle ; mitrailleuse en balayage (laser), barrage de mortiers (cercles au sol), charge (bande rouge) → **sonné contre un mur, moteur exposé (×3 dégâts)** ; phase 2 à 60 % (renforts), phase 3 à 25 % (rage), répliques. Brutus (phase 1) n'est plus utilisé mais ses données restent.
- **Pipeline Blender** (`tools/blender/city_kit.py`, relançable) : façades (fenêtres, boutique, en ruine), sacs de sable, barrières béton, caisses, voiture brûlée, barils, gravats, lampadaire, **soldat segmenté** (animé par code), **4 armes 3D**. Couleurs cuites en couleurs de sommets (1 matériau = 1 draw call).
- **Shader stylisé partagé** (`assets/shaders/stylized.gdshader`) : rendu « peint » (lumière en bandes douces), motifs briques/enduit/asphalte/pavés/béton, variation par bruit, salissure en bas des murs.
- **Habillage des salles** (`CityDresser`) : façades sur tous les murs, props ajustés aux couvertures (la collision reste la boîte d'origine), décor (barils, gravats, lampadaires éclairés).
- **Performances** : ~550 draw calls en élevé ; la qualité « moyenne » tient **60 FPS sur l'Intel Iris Plus** de l'utilisateur ; au premier lancement, les GPU intégrés démarrent en qualité moyenne.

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
- Capacité d'un opérateur : `"%GODOT_CONSOLE%" --path . -- --room=1 --enter --god --operator=hawk --use-ability`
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
- **Compression des sommets désactivée** (`meshes/force_disable_compression=true` dans les `.glb.import` générés) : sinon le pilote D3D12 de l'Intel Iris Plus plante (erreur 0x887a0005, « device removed ») au chargement du soldat. Si de nouveaux `.glb` sont générés, appliquer la même option.
- **Export macOS universel** : nécessite `textures/vram_compression/import_etc2_astc=true` (activé).
- **CI** : le workflow GitHub Actions passe (tests + export des 3 plateformes). Aucune release publiée pour l'instant : créer un tag `v0.1.0` pour publier la première version de test.

## Problèmes connus / à faire plus tard

- GitHub Actions avertit que `actions/checkout@v4` et `actions/upload-artifact@v4` utilisent Node.js 20 (déprécié) : passer aux versions suivantes avant qu'elles ne cassent.
- Pas encore de lance-grenades ni de lance-roquettes jouables (prévus dans la conception, section 5).

- Avertissement Godot « ObjectDB instances leaked » à la fermeture en mode test (sans conséquence).
- Les ennemis ne visent jamais la tourelle de Sprocket ni la station de Patch (choix de simplicité).
- `python` n'est pas installé sur la machine : pour les scripts d'édition, utiliser le Python fourni avec Blender (`C:\Jeux\tools\blender\blender-5.3.0-windows-x64\5.*\python\bin\python.exe`).
- Générer un seul groupe de modèles : `blender --background --python tools/blender/city_kit.py -- --only-weapons` (l'export Blender n'est pas déterministe : annuler les `.glb` modifiés sans raison).

## Prochaine étape

Feuille de route terminée. Suite possible selon les retours de l'utilisateur : équilibrage après parties réelles, lance-grenades / lance-roquettes, voix enregistrées, nouvelles versions (`v0.2.0`…).
