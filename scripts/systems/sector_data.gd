class_name SectorData
extends Resource
## One sector of a run: rooms, faction (enemy pool), boss, look (palette, decor theme), music.

@export var id: StringName = &""
@export var index: int = 0
## Translation keys.
@export var display_name: String = ""
@export var radio_intro: String = ""
## Commander line when the boss arena locks.
@export var radio_boss: String = "RADIO_BOSS"
## Folder with the room templates (combat_*.tres, boss.tres, optional start.tres / rest.tres).
@export var rooms_dir: String = ""
@export var combat_rooms_min: int = 4
@export var combat_rooms_max: int = 5

@export_group("Faction")
## enemy id -> weight
@export var enemy_pool: Dictionary = {}
## enemy id -> max per wave
@export var max_per_wave: Dictionary = {}
## enemy id -> first combat room index where it can appear
@export var min_depth: Dictionary = {}
## Wave budget = base_budget + depth * 2 (+ sector difficulty).
@export var base_budget: int = 5
## Fraction of tactical units that try to flank (0..1). Helix coordinates better.
@export var flank_ratio: float = 0.2

@export_group("Look")
## Decor theme of CityDresser: city, military, port, helix.
@export var theme: StringName = &"city"
@export var sky_top: Color = Color(0.18, 0.24, 0.45)
@export var sky_horizon: Color = Color(0.95, 0.55, 0.3)
@export var ground_horizon: Color = Color(0.55, 0.35, 0.25)
@export var sun_color: Color = Color(1.0, 0.82, 0.6)
@export var sun_energy: float = 1.0
@export var sun_pitch: float = -38.0
@export var ambient_energy: float = 0.45
@export var fog_color: Color = Color(0.85, 0.55, 0.35)
@export var fog_density: float = 0.002
@export var light_color: Color = Color(1.0, 0.85, 0.65)
## Floor / wall / cover colors used when a room keeps its defaults.
@export var floor_color: Color = Color(0.62, 0.52, 0.4)
@export var wall_color: Color = Color(0.78, 0.64, 0.46)
@export var cover_color: Color = Color(0.55, 0.42, 0.3)
## Rain particles (port).
@export var rain: bool = false
