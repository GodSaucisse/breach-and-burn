# BREACH & BURN

**FPS arcade nerveux + roguelite**, réalisé avec **Godot 4** et **Blender**.

La société militaire privée **Helix Corp** a pris le contrôle d'une région. L'unité d'élite **Escouade Zéro** est déployée pour démanteler son réseau, secteur par secteur, jusqu'à son complexe high-tech et son méca de combat **PROMETHEUS**. À chaque mort, l'escouade se redéploie depuis son QG… plus forte.

![Combat dans la ville en ruines](docs/screenshots/city.png)

## Télécharger et jouer

Les versions sont publiées dans les **[Releases](https://github.com/GodSaucisse/breach-and-burn/releases)**. Prends le fichier de ton système :

| Système | Fichier | Installation |
|---------|---------|--------------|
| **Windows** | `BreachAndBurn-vX.Y.Z-windows.zip` | Dézippe le dossier, puis double-clique sur `BreachAndBurn.exe`. Si Windows SmartScreen affiche « Windows a protégé votre ordinateur », clique sur **Informations complémentaires → Exécuter quand même** (le jeu n'est pas signé numériquement). |
| **Linux** | `BreachAndBurn-vX.Y.Z-linux.zip` | Dézippe, puis lance `./BreachAndBurn.x86_64` (si besoin : `chmod +x BreachAndBurn.x86_64`). |
| **macOS** | `BreachAndBurn-vX.Y.Z-macos.zip` | Dézippe, puis fais **clic droit → Ouvrir** sur l'application la première fois. ⚠️ La version macOS **n'est pas signée** par Apple : macOS affichera un avertissement de sécurité. Si l'ouverture est bloquée, va dans **Réglages Système → Confidentialité et sécurité → Ouvrir quand même**. |

Aucune installation n'est nécessaire. La progression est sauvegardée automatiquement.

**Configuration conseillée** : PC avec carte graphique compatible Vulkan / Direct3D 12 (une puce intégrée récente type Intel Iris suffit : le jeu choisit automatiquement des réglages adaptés au premier lancement). Clavier/souris ou manette (Xbox, PlayStation).

## Le jeu

- **Runs de 20 à 30 minutes** à travers **4 secteurs** : ville en ruines, base militaire, port sous la pluie, complexe Helix. Chaque secteur a sa faction, son IA (de la milice désorganisée aux escouades Helix coordonnées) et son **boss** : le Baron, Vautour, Kraken et PROMETHEUS.
- **Salles tirées au sort** à chaque run (avec une **seed** pour rejouer exactement le même run).
- **Mouvement rapide** : sprint, glissade, double saut, dash, escalade automatique des rebords.
- **7 armes** (pistolet, pistolet-mitrailleur, fusil d'assaut, carabine, fusil à pompe, fusil de précision, mitrailleuse légère) à **4 raretés** (commune, rare, épique, légendaire) avec bonus aléatoires et effets légendaires uniques.
- **34 atouts** à synergies (feu, électricité, critique, mobilité, explosif…), **12 implants** qui changent la façon de jouer, équipement tactique et **marchand** entre les secteurs.
- **6 opérateurs** avec leur arme, leur capacité et leur personnalité : Torch, Bulldozer, Flicker, Hawk, Patch et Sprocket.
- **QG** entre les runs : améliorations permanentes, déblocages d'armes et d'atouts, recrutement des opérateurs, et **niveaux d'alerte** (5 niveaux de difficulté avec une meilleure récompense).
- **Options complètes** : remappage clavier et manette, sensibilité, FOV, aide à la visée, qualité graphique, **mode daltonien**, taille des sous-titres, intensité des tremblements de l'écran et des flashs.

| | |
|---|---|
| ![Port](docs/screenshots/port.png) | ![Complexe Helix](docs/screenshots/helix.png) |
| ![Boss Vautour](docs/screenshots/boss.png) | ![Choix d'atout](docs/screenshots/perks.png) |
| ![QG](docs/screenshots/hub.png) | ![Écran titre](docs/screenshots/title.png) |

## Contrôles

Les touches suivent leur **position physique** : ZQSD sur un clavier AZERTY, WASD sur un clavier QWERTY. Tout est remappable dans **Options → Touches**.

| Action | Clavier / souris | Manette |
|--------|------------------|---------|
| Se déplacer | ZQSD / WASD | Stick gauche |
| Viser (regarder) | Souris | Stick droit |
| Sauter / double saut | Espace | A / Croix |
| Sprint | Maj gauche | L3 |
| S'accroupir / glisser (en sprint) | Ctrl gauche ou C | B / Rond |
| Dash | E (position QWERTY) | R3 |
| Tirer / viser à la lunette | Clic gauche / clic droit | RT / LT |
| Recharger | R | X / Carré |
| Changer d'arme | Molette, 1, 2 | Y / Triangle |
| Interagir / ramasser | F | Croix directionnelle haut |
| Équipement tactique | G | LB |
| Capacité de l'opérateur | A sur AZERTY (Q sur QWERTY) | RB |
| Détails du run | Tab (maintenu) | Back / Share |
| Pause | Échap | Start / Options |

## Développement

Le projet est un projet **Godot 4.7** (GDScript typé, rendu Forward+).

- **Lancer depuis les sources (Windows)** : double-cliquer sur `play.bat` (le chemin de Godot est lu dans `tools/local/paths.cmd`).
- **Tests** : `godot --headless --path . --script res://tests/run_tests.gd` puis `godot --headless --path . -- --test`.
- **Modèles 3D** : générés par `tools/blender/city_kit.py` (`blender --background --python tools/blender/city_kit.py`).
- **Données** (atouts, implants, opérateurs…) : générées par `tools/gen_data.gd`.
- **Publication** : pousser un tag `vX.Y.Z` déclenche le workflow GitHub Actions qui teste, exporte Windows / Linux / macOS et publie la release.
- Avancement détaillé et décisions : [PROGRESS.md](PROGRESS.md). Document de conception : [CLAUDE.md](CLAUDE.md).

| Dossier | Contenu |
|---------|---------|
| `assets/` | modèles, shaders, sons, musiques |
| `data/` | données du jeu (Resources Godot) et traductions (CSV) |
| `scenes/` | scènes Godot |
| `scripts/` | code GDScript (autoloads, composants, ennemis, systèmes, interface) |
| `tools/` | scripts de génération (Blender, données) |
| `tests/` | tests automatisés |

## Crédits

Sons et musiques sous licence **CC0** : voir [CREDITS.md](CREDITS.md). Modèles 3D générés par script.
