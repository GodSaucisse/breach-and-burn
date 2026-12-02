# BREACH & BURN

FPS arcade roguelite réalisé avec **Godot 4** (GDScript) et **Blender**.

La société militaire privée **Helix Corp** a pris le contrôle d'une région. L'unité d'élite **Escouade Zéro** est déployée pour démanteler son réseau, secteur par secteur.

> Projet en développement — voir [PROGRESS.md](PROGRESS.md) pour l'avancement.

## Lancer le jeu (développement, Windows)

Double-cliquer sur `play.bat`.

Les versions de test (Windows, Linux, macOS) sont publiées dans les [Releases](../../releases).

## Contrôles (clavier/souris)

Les touches suivent leur position physique : ZQSD sur AZERTY, WASD sur QWERTY.

| Action | Touche |
|--------|--------|
| Se déplacer | ZQSD / WASD |
| Sauter / double saut | Espace |
| Sprint | Maj gauche |
| S'accroupir / glisser (en sprint) | Ctrl gauche ou C |
| Dash | E |
| Tirer / viser | Clic gauche / clic droit |
| Recharger | R |
| Changer d'arme | Molette, 1, 2 |
| Ramasser | F |
| Pause | Échap |

## Structure

| Dossier | Contenu |
|---------|---------|
| `assets/` | modèles, textures, sons, polices, interface |
| `data/` | données du jeu (Resources Godot) et traductions |
| `scenes/` | scènes Godot |
| `scripts/` | code GDScript (autoloads, composants, IA, systèmes) |
| `tools/blender/` | scripts Python de génération des modèles |
| `tests/` | tests automatisés |

## Crédits

Voir [CREDITS.md](CREDITS.md).
