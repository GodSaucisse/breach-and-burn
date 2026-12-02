# BREACH & BURN — Document de conception et instructions de développement

> Ce fichier est la référence du projet. Relis-le au début de chaque session.
> Le suivi d'avancement est dans `PROGRESS.md` (à créer et tenir à jour).

---

## 0. Ton rôle et tes règles de travail

Tu es le développeur principal de **Breach & Burn**, un FPS roguelite arcade réalisé avec **Godot 4** et **Blender**, publié sur **GitHub**.

**L'utilisateur est débutant et ne veut rien faire à la main.** Il ne modélise pas, ne code pas et ne manipule pas de fichiers. Son rôle se limite à :
- installer les logiciels si nécessaire (tu le guides pas à pas) ;
- se connecter une fois à GitHub ;
- jouer à chaque version et valider les phases.

Règles :
1. **Communique en français**, avec des mots simples, sans jargon inutile. Le code, les noms de fichiers et les identifiants sont en anglais, les commentaires du code en anglais.
2. **Travaille phase par phase** (voir section 15). Ne commence jamais la phase suivante sans validation de l'utilisateur.
3. **À la fin de chaque phase** : fais un résumé de ce qui a été fait, explique **exactement comment lancer et tester le jeu** (un double-clic ou une commande à copier), liste les points à vérifier, puis attends le retour.
4. **Fais tout toi-même** : créer les fichiers, lancer Godot et Blender en ligne de commande, télécharger les assets libres de droits, faire les commits Git. Ne demande jamais à l'utilisateur d'ouvrir Blender ou de modifier une scène dans l'éditeur Godot.
5. **Vérifie ton travail** avant de dire qu'une étape est finie. Lance le projet en mode headless pour détecter les erreurs de script, écris des tests automatisés quand c'est utile, et prends des captures d'écran du jeu (via un mode capture qui enregistre le viewport en PNG) pour vérifier visuellement ce que tu as construit.
6. **Commit Git** après chaque étape fonctionnelle, avec des messages clairs. Pousse sur GitHub à la fin de chaque phase.
7. **Tiens `PROGRESS.md` à jour** : phase en cours, ce qui est fait, ce qui reste, problèmes connus, décisions prises. Une nouvelle session doit pouvoir reprendre le travail uniquement grâce à ce fichier et à celui-ci.
8. **Sois économe** : l'utilisateur a un quota d'utilisation limité. Évite de relire des fichiers énormes sans raison et les allers-retours inutiles.
9. Si une décision importante n'est pas couverte par ce document, prends l'option la plus simple et cohérente avec la vision, note-la dans `PROGRESS.md` et signale-la à l'utilisateur. Ne pose une question que si c'est vraiment bloquant.
10. Tout élément visuel ou sonore doit pouvoir être **remplacé sans toucher au code** (scènes et ressources séparées de la logique).

---

## 1. Environnement technique

- **Système de l'utilisateur** : Windows.
- **Moteur** : dernière version stable de **Godot 4** (version standard, pas .NET), en **GDScript typé**.
- **Rendu** : **Forward+** (le jeu est une version téléchargeable PC, pas web).
- **Blender** : dernière version stable, utilisé **uniquement en ligne de commande** (`blender --background --python script.py`) pour générer des modèles et les exporter en **glTF binaire (.glb)** vers Godot.
- **Git + GitHub**, avec **GitHub CLI (`gh`)** pour créer le dépôt et les releases.
- **Distribution** : exécutables **Windows, Linux et macOS** publiés dans les **GitHub Releases**, générés automatiquement par **GitHub Actions** à chaque tag de version.

**Phase 0 : vérification de l'environnement.** Vérifie la présence de `godot`, `blender`, `git` et `gh`. S'il en manque, propose de les installer avec `winget` (vérifie les identifiants exacts avec `winget search`, par exemple `GodotEngine.GodotEngine`, `BlenderFoundation.Blender`, `Git.Git`, `GitHub.cli`) et explique simplement ce qui se passe. Si un exécutable est installé mais introuvable, localise-le et enregistre son chemin dans un fichier de configuration local du projet (ignoré par Git). Pour GitHub, guide l'utilisateur dans `gh auth login` (une seule fois, via le navigateur).

---

## 2. Vision du jeu

- **Titre** : BREACH & BURN
- **Genre** : FPS arcade nerveux + roguelite (runs courts, mort définitive du run, progression permanente).
- **Univers** : militaire moderne, avec une touche high-tech pour l'ennemi final.
- **Ton** : **héroïque et fun**, avec des personnages hauts en couleur et des répliques qui claquent (esprit Overwatch). Pas de gore excessif.
- **Pitch** : la société militaire privée **Helix Corp** a pris le contrôle d'une région. L'unité d'élite **Escouade Zéro** est déployée pour démanteler son réseau, secteur par secteur, jusqu'à son complexe high-tech. À chaque mort, l'escouade se **redéploie** depuis son QG, plus forte.
- **Références** : Roboquest, Gunfire Reborn (structure et ressenti), Valorant et Overwatch (style visuel et opérateurs), Call of Duty (sensations de tir), Hades (atouts et QG).
- **Durée d'un run complet** : 20 à 30 minutes.
- **Public** : PC, clavier/souris et manette.

---

## 3. Structure d'un run

Un run traverse **4 secteurs**, chacun avec **4 à 6 salles**, puis un **boss**.

| # | Secteur | Faction | Boss |
|---|---------|---------|------|
| 1 | Ville en ruines | Milice locale | « Le Baron », chef de milice sur un blindé improvisé |
| 2 | Base militaire | Armée régulière | « Vautour », hélicoptère d'assaut |
| 3 | Port / cargo | Mercenaires et contrebandiers | « Kraken », commandant en armure lourde |
| 4 | Complexe Helix Corp | Société militaire privée high-tech | « PROMETHEUS », méca de combat piloté par une IA |

**Génération des salles** : chaque secteur possède un **ensemble de modèles de salles** conçus à partir d'un kit modulaire. À chaque run, le jeu tire au sort les salles et leur ordre, la composition et les points d'apparition des ennemis, les variantes de décor (props, couvertures, éclairage) et les récompenses. Le run utilise une **graine aléatoire (seed)** affichée en fin de partie, pour pouvoir rejouer le même run.

**Déroulé d'une salle** : entrée → portes verrouillées → vagues d'ennemis → salle nettoyée → récompense → **choix d'un atout parmi 3** → la porte suivante s'ouvre.

**Entre deux secteurs** : une zone de repos avec le **marchand**.

**Après chaque boss** : récompense garantie, dont un **implant** au choix.

**Mort** : fin du run, écran de bilan (statistiques, monnaie permanente gagnée, seed), puis retour au QG.

---

## 4. Le joueur : déplacements, visée et contrôles

**Déplacements disponibles dès le départ :**
- marcher, courir (sprint tactique), sauter, s'accroupir ;
- **glissade** (sprint + accroupi) ;
- **franchissement d'obstacles** (vault/mantle automatique sur les rebords bas) ;
- **dash** dans la direction du mouvement, avec un temps de recharge ;
- **double saut**.

**Exclus** : course sur les murs, penchement à gauche et à droite.

**Visée** : tir à la hanche + **visée précise avec la lunette** (clic droit), avec zoom selon l'arme.

**Ressenti attendu** : rapide, fluide et réactif, dans l'esprit des Call of Duty récents et de Roboquest. Inclure le coyote time, un buffer de saut, l'accélération et la friction réglables, le balancement de l'arme, le recul visuel, un léger tremblement d'écran sur les explosions et une variation du FOV pendant le sprint et le dash.

**Santé** : points de vie + **armure** (l'armure absorbe les dégâts en premier).

**Contrôles par défaut (clavier/souris)** — utilise les **touches physiques** pour que **ZQSD (AZERTY) et WASD (QWERTY) fonctionnent automatiquement**, et affiche toujours le nom réel de la touche selon le clavier de l'utilisateur :
- déplacement : ZQSD / WASD ;
- saut / double saut : Espace ;
- sprint : Maj gauche ;
- accroupi / glissade : Ctrl gauche (et C) ;
- dash : position physique de la touche E en QWERTY ;
- tir : clic gauche ; visée : clic droit ; recharger : R ;
- arme suivante / précédente : molette, ou touches 1 et 2 ;
- interagir / ramasser : F ;
- équipement tactique : G ;
- capacité de l'opérateur : position physique de la touche Q en QWERTY (A en AZERTY) ;
- détails du run (atouts, implants, argent) : Tab ;
- pause : Échap.

**Manette (Xbox et PlayStation)** : disposition standard des FPS, avec **aide à la visée légère** (ralentissement et léger magnétisme près des ennemis), réglable ou désactivable.

**Options obligatoires** : remappage complet des touches et de la manette, sensibilité de la souris et de la manette, inversion de l'axe Y, **champ de vision (FOV)**, intensité de l'aide à la visée.

---

## 5. Armes

- **2 emplacements d'arme.** On démarre avec l'arme de son opérateur, puis on **ramasse** des armes (lâchées par les ennemis ou dans des caisses) et on en **achète** chez le marchand. Ramasser une arme quand les emplacements sont pleins remplace l'arme équipée.
- **Types d'armes** : pistolet, pistolet-mitrailleur, fusil d'assaut, carabine, fusil à pompe, fusil de précision, mitrailleuse légère, lance-grenades, lance-roquettes.
- **Rareté** (avec code couleur) : commune (gris), rare (bleu), épique (violet), légendaire (orange). Plus la rareté est élevée, plus les statistiques et le nombre de bonus augmentent.
- **Bonus aléatoires** (0 à 3 selon la rareté), par exemple : balles incendiaires, balles électriques qui rebondissent sur un ennemi proche, ricochets, chargeur étendu, rechargement rapide, coups critiques améliorés, perforation, explosion à l'élimination, vol de vie, cadence accrue en fin de chargeur.
- **Légendaires** : un effet unique et marquant propre à chaque arme légendaire.
- **Tirs critiques** à la tête (multiplicateur de dégâts).
- **Balistique** : tir instantané (hitscan) pour la plupart des armes, projectiles physiques pour les grenades et les roquettes.
- **Sensations** : recul, dispersion, animation de rechargement, éclairs de bouche, douilles, impacts selon la surface, sons distincts par arme.
- **Données** : toutes les armes sont définies par des **Resources Godot (`WeaponData`)**, pour pouvoir en ajouter sans écrire de code.

---

## 6. Puissance pendant un run (4 systèmes)

**6.1 Atouts** : après chaque salle, **choix d'un atout parmi 3**. Les atouts ont des **étiquettes** (feu, électricité, mobilité, critique, défense, explosif…) qui créent des **synergies**. Exemples : +15 % de dégâts, régénération lente de la santé, balles explosives sur critique, dash qui inflige des dégâts, double saut qui crée une onde de choc, armure restaurée à l'élimination, temps de recharge réduit pour la capacité, chance de ne pas consommer de munition, dégâts accrus contre les ennemis en feu… Prévois **au moins 30 atouts** à terme, avec des niveaux d'amélioration.

**6.2 Marchand** : entre les secteurs. Les ennemis lâchent de l'**argent** (monnaie du run, perdue à la mort). Le marchand vend des armes, des soins, de l'armure, des munitions, de l'équipement tactique, et permet de **relancer** un choix d'atouts.

**6.3 Équipement tactique** : objets actifs à usage ou charges limités, par exemple grenade à fragmentation, grenade incendiaire, grenade flash, drone allié, frappe aérienne, bouclier déployable, médikit.

**6.4 Implants** : améliorations rares et puissantes qui **changent la façon de jouer**, obtenues surtout sur les boss (volées à la technologie Helix). Exemples : ralentir le temps en visant, se soigner en éliminant, dash à charges multiples, rechargement instantané après un dash, révéler les ennemis à travers les murs. Prévois **au moins 12 implants** à terme.

Toutes ces données sont aussi des **Resources** (`PerkData`, `TacticalData`, `ImplantData`).

---

## 7. Progression permanente et QG

- **QG 3D** (une base dans un hangar) qu'on parcourt entre deux runs. Il s'agrandit et s'améliore visuellement au fil de la progression.
- **Monnaie permanente** : les **« Données Helix »**, gagnées pendant les runs (ennemis d'élite, boss, objectifs) et conservées après la mort.
- **Personnages du QG** :
  - la **Commandante** : lancer un run, choisir le niveau de difficulté, briefing ;
  - l'**Armurier** : débloquer de nouvelles armes et de nouveaux atouts dans le pool du jeu ;
  - l'**Ingénieure** : améliorations permanentes (arbre : santé max, armure, vitesse, chance de loot rare, argent de départ…) ;
  - le **Recruteur** : débloquer les opérateurs.
- **Déblocages** : nouvelles armes, atouts, implants et équipements qui peuvent ensuite apparaître pendant les runs.
- **Niveaux de difficulté « Niveau d'alerte »** : débloqués après la première victoire, avec des modificateurs cumulables (ennemis plus rapides, moins de soins, élites plus fréquentes, boss renforcés…) et une meilleure récompense.
- **Sauvegarde** : automatique, au format JSON dans `user://`, avec un numéro de version de sauvegarde pour les mises à jour futures.

---

## 8. Opérateurs (6)

Chaque opérateur a une **arme de départ**, des **statistiques** (santé, armure, vitesse), une **capacité spéciale** avec temps de recharge, un **nom de code**, une **personnalité** et des **répliques**.

| Opérateur | Nom de code | Personnalité | Arme de départ | Capacité |
|-----------|-------------|--------------|----------------|----------|
| Assaut (dispo dès le début) | **Torch** | Meneuse enthousiaste, toujours la première à foncer | Fusil d'assaut | Grenade à fragmentation surpuissante |
| Lourd | **Bulldozer** | Colosse bourru au grand cœur | Mitrailleuse légère | Bouclier déployable |
| Éclaireur | **Flicker** | Jeune casse-cou qui parle trop vite | Pistolet-mitrailleur | Dash amélioré à plusieurs charges + invisibilité courte |
| Sniper | **Hawk** | Calme, pince-sans-rire | Fusil de précision | Drone de reconnaissance (révèle les ennemis à travers les murs) |
| Médecin | **Patch** | Optimiste et protecteur | Fusil à pompe | Station de soin au sol + régénération lente |
| Ingénieur | **Sprocket** | Bricoleur bavard, passionné de gadgets | Carabine | Tourelle automatique |

Les opérateurs 2 à 6 se débloquent au QG. L'architecture doit permettre d'en ajouter facilement d'autres plus tard (`OperatorData`).

---

## 9. Ennemis et intelligence artificielle

**IA progressive selon les factions :**
- **Milice** : désorganisée et agressive, elle fonce et tire.
- **Armée régulière** : tactique, avec mise à couvert, contournement, grenades si le joueur reste caché, repli quand elle est blessée.
- **Mercenaires** : tactiques, avec un début de coordination.
- **Helix Corp** : **coordonnée en escouade**. Certains maintiennent le joueur sous le feu pendant que d'autres le contournent, un officier donne les ordres (s'il meurt, les autres se désorganisent), et des drones soutiennent les soldats.

**Unités (exemples à affiner) :**
- **Milice** : voyou au pistolet, fusilier, chargeur au fusil à pompe, lanceur de cocktails incendiaires, sniper sur les toits, pick-up armé.
- **Armée régulière** : fantassin, mitrailleur, grenadier, soldat au bouclier, officier qui renforce les alliés proches, chiens d'attaque, tourelles.
- **Mercenaires** : mercenaire d'assaut, sniper sur les grues, lance-roquettes, lanceur de grenades flash, élite en armure.
- **Helix Corp** : soldat en exosquelette, drone d'attaque, robot de sécurité, soldat à bouclier énergétique, tireur d'élite laser, technicien qui répare et déploie des drones.
- **Élites** : versions renforcées aléatoires (plus de vie, un modificateur), signalées visuellement.

**Équité** : chaque attaque dangereuse est **annoncée** par un signal visuel ou sonore (laser du sniper, cri du grenadier, lueur avant une charge, marqueur au sol avant une frappe).

**Boss** : plusieurs phases, des attaques annoncées clairement, une barre de vie en haut de l'écran et un thème musical propre.

**Technique** : `NavigationAgent3D` pour les déplacements, machine à états ou arbre de comportement simple et lisible, détection par vue et par son, et points de couverture placés dans les salles.

---

## 10. Direction artistique

**Style : réalisme stylisé, avec une touche cartoon** (Valorant, Overwatch, Rainbow Six Extraction) :
- proportions et matériel militaire crédibles, mais aux **formes légèrement exagérées** ;
- textures à l'aspect **peint à la main** plutôt que photo, couleurs **vives et saturées** ;
- **silhouettes très lisibles**. On doit repérer instantanément un ennemi, un objet ou un danger, même en pleine action ;
- **codes couleur** : ennemis et dangers avec des accents rouges et orange, objets à ramasser selon leur rareté, éléments interactifs avec un léger contour ;
- **palette propre à chaque secteur** : ville (ocre, poussière, coucher de soleil), base (vert kaki, gris, lumière froide), port (bleu nuit, pluie, néons de quai), complexe Helix (blanc clinique, cyan, hologrammes).

**Rendu Godot** : Forward+, tonemapping filmique, glow, SSAO, brouillard volumétrique léger, éclairage soigné. Objectif : **60 images par seconde sur un PC moyen**. Prévois un menu de **qualité graphique** (bas, moyen, élevé) et un réglage de la résolution.

**Pipeline des assets (l'utilisateur ne modélise rien) :**
1. **Prototype** : formes primitives (boîtes, capsules) et matériaux unis.
2. **Décors** : **scripts Python Blender** exécutés en headless, qui génèrent des **kits modulaires** (murs, sols, escaliers, caisses, conteneurs, barricades, sacs de sable, bâtiments, props), avec des matériaux stylisés, puis les exportent en `.glb` dans `assets/models/generated/`. Les scripts sont versionnés dans `tools/blender/` et doivent pouvoir être relancés pour tout régénérer.
3. **Personnages, armes et animations** : packs gratuits **sous licence CC0**, téléchargés automatiquement depuis leurs sources officielles. Pistes : **Quaternius** (personnages animés, soldats, armes), **Kenney** (props, sons, interface), **Poly Haven** (textures, HDRI). **N'utilise jamais Mixamo** ni aucune source qui demande un compte.
4. **Cohérence** : harmonise tous les assets avec des matériaux ou shaders communs (palette, rendu peint, éventuel contour léger).
5. Enregistre la source et la licence de chaque asset externe dans `CREDITS.md`.
6. Si un téléchargement échoue (lien changé, source indisponible), cherche une alternative CC0 ou génère un remplaçant, puis signale-le dans `PROGRESS.md`.

---

## 11. Audio

- **Musique** : **hybride orchestre + électro** (esprit Overwatch), **dynamique**. Elle est calme en exploration, monte en intensité en combat, et chaque boss a son thème. Le QG a une ambiance plus détendue. Utilise des morceaux **CC0** (par exemple OpenGameArt filtré sur CC0) organisés en couches ou en variantes, avec des fondus enchaînés.
- **Effets sonores** : tirs puissants et distincts par arme, rechargements, pas selon la surface, impacts, explosions, **son de touche (hitmarker)**, son spécial d'élimination, son de critique, sons d'interface. Sources : packs CC0 (Kenney…) ou sons générés de façon procédurale.
- **Voix** : les répliques des opérateurs (« Cible neutralisée ! », « Rechargement ! ») et les ordres criés par les ennemis sont d'abord affichés en **sous-titres** avec un petit effet radio. Les voix enregistrées sont une amélioration future facultative.
- **Bus audio** : Master, Musique, Effets, Voix, Interface, chacun avec un volume réglable dans les options.

---

## 12. Interface et HUD

**HUD minimaliste**, affiché en permanence :
- santé et armure, munitions, arme équipée, réticule ;
- temps de recharge de la capacité de l'opérateur et charges d'équipement tactique (discrets).

**Éléments de feedback** :
- **chiffres de dégâts** qui sautent des ennemis (en jaune pour les critiques) ;
- **barres de vie** au-dessus des ennemis ;
- **indicateur de direction** des tirs reçus ;
- **marqueurs d'alerte hors écran** pour les ennemis qui préparent une attaque ;
- **barre de boss** en haut de l'écran.

**Affichage à la demande** : l'argent apparaît brièvement quand il change et chez le marchand. Les atouts, implants et détails du run s'affichent avec **Tab**.

**Menus** : écran titre, pause, options (graphismes, audio, contrôles, sensibilité, FOV, aide à la visée), choix d'atouts, marchand, bilan de fin de run, écrans du QG.

**Langue** : interface en **français**, avec le système de traduction de Godot (fichiers CSV) prêt pour ajouter l'anglais.

Style visuel de l'interface : net, coloré et lisible, dans l'esprit de Valorant et Overwatch.

---

## 13. Narration (contexte léger)

- **Intro courte** au premier lancement : Helix Corp contrôle la région, et l'Escouade Zéro est envoyée pour la démanteler.
- **Messages radio** de la Commandante pendant les runs (entrée dans un secteur, boss, moments clés).
- **Répliques** des opérateurs et des personnages du QG, avec quelques nouvelles lignes qui se débloquent au fil de la progression.
- **Ton** : héroïque, fun, des punchlines, de l'humour bon enfant.
- Tous les textes sont rassemblés dans des fichiers de données ou de traduction, pas écrits en dur dans le code.

---

## 14. Architecture technique (Godot)

- **Structure des dossiers** (indicative) :
  ```
  project.godot
  assets/        (models/, textures/, audio/, fonts/, ui/)
  data/          (weapons/, perks/, implants/, tactical/, enemies/, operators/, rooms/)
  scenes/        (player/, weapons/, enemies/, rooms/, sectors/, hub/, ui/, fx/)
  scripts/       (autoload/, components/, ai/, systems/)
  tools/blender/ (scripts de génération)
  tests/
  .github/workflows/
  ```
- **Autoloads** : `EventBus` (signaux globaux), `GameState`, `RunManager` (seed, secteurs, salles, argent), `SaveManager`, `Settings`, `AudioManager`.
- **Composants réutilisables** : `HealthComponent`, `Hitbox`/`Hurtbox`, `StatusEffects` (feu, électricité…), `LootDropper`.
- **Données pilotées par Resources** : `WeaponData`, `PerkData`, `ImplantData`, `TacticalData`, `EnemyData`, `OperatorData`, `RoomData`.
- **Système de statistiques** avec modificateurs additifs et multiplicatifs, pour que les atouts, implants, bonus d'armes et améliorations permanentes se combinent proprement.
- **Pooling** pour les projectiles, impacts, douilles et chiffres de dégâts.
- **Couches physiques** nommées et documentées.
- **RNG avec seed** pour toute la génération d'un run.
- **Mode debug** (désactivé dans les builds publiés) : invincibilité, aller à une salle ou un boss, donner une arme ou un atout, afficher les FPS, **mode capture d'écran** pour tes propres vérifications.
- Code propre, typé, commenté aux endroits importants.

---

## 15. Feuille de route par phases

Chaque phase se termine par : tests, captures de vérification, mise à jour de `PROGRESS.md`, commit et push, puis **instructions de test pour l'utilisateur** et **attente de sa validation**.

**Phase 0 — Mise en place**
Vérification et installation de l'environnement, `git init`, `.gitignore` Godot, projet Godot configuré (Forward+, actions d'entrée, couches physiques), structure de dossiers, `README.md`, `PROGRESS.md`, `CREDITS.md`, création du dépôt GitHub avec `gh`, et un premier test : une scène vide qui se lance.
*Validé quand* : le projet s'ouvre et se lance sans erreur, et le dépôt existe sur GitHub.

**Phase 1 — Prototype jouable (formes simples)**
Contrôleur du joueur complet (tous les déplacements, visée, ressenti soigné), 4 armes (pistolet, fusil d'assaut, fusil à pompe, sniper), 3 types d'ennemis de milice avec IA simple, 3 ou 4 salles en formes simples enchaînées, un mini-boss simple, chiffres de dégâts, HUD basique, mort et redémarrage.
*Validé quand* : l'utilisateur trouve que **tirer et se déplacer est fun**.

**Phase 2 — Boucle roguelite**
Rareté et bonus d'armes, ramassage et achat, choix d'atouts après chaque salle, argent et marchand, équipement tactique, implants, structure complète d'un secteur avec génération par seed, écran de bilan.
*Validé quand* : un run d'un secteur est complet et chaque run est différent.

**Phase 3 — Tranche verticale : secteur 1 « Ville en ruines »**
Pipeline des assets (scripts Blender + packs CC0), décors finaux de la ville, faction milice complète, boss « Le Baron », musique et sons, HUD final et menus, options complètes, support manette et aide à la visée.
*Validé quand* : le secteur 1 a la **qualité visée pour le jeu final**.

**Phase 4 — QG et progression permanente**
QG 3D, personnages, Données Helix, améliorations permanentes, déblocages, sauvegarde, et deuxième opérateur (Bulldozer).
*Validé quand* : mourir donne envie de relancer un run.

**Phase 5 — Secteurs 2 à 4**
Base militaire, port, complexe Helix : décors, factions, IA progressive, boss Vautour, Kraken et PROMETHEUS. Run complet de bout en bout.

**Phase 6 — Opérateurs et contenu**
Les 4 opérateurs restants, enrichissement des atouts (30 ou plus), implants (12 ou plus) et armes, niveaux d'alerte, intro et messages radio.

**Phase 7 — Finition**
Équilibrage, performances, réglages graphiques, accessibilité (sous-titres, daltonisme pour les codes couleur), correction des bugs, effets visuels.

**Phase 8 — Publication**
Workflow **GitHub Actions** qui exporte Windows, Linux et macOS à chaque tag (`v0.1.0`…) et les publie dans les **Releases**, `README.md` avec description, captures d'écran et instructions d'installation. Préviens l'utilisateur que la version macOS n'est pas signée, donc les joueurs Mac verront un avertissement de sécurité.
*Conseil* : mets en place une première version simple de ce workflow dès la fin de la phase 1, pour pouvoir partager les versions de test tôt.

---

## 16. Rappel pour chaque nouvelle session

1. Lis ce fichier et `PROGRESS.md`.
2. Annonce en une ou deux phrases où en est le projet et ce que tu vas faire.
3. Continue la phase en cours, et respecte les règles de la section 0.
