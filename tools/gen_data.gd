extends SceneTree
## Generates the perk / implant / weapon bonus / tactical .tres files in data/.
## Usage: godot --headless --path . --script res://tools/gen_data.gd
## WARNING: overwrites the generated files. Hand-tuned values should be edited here.




func _init() -> void:
	# --- Perks: [id, tags, stats per level, display value, max level] -------------------
	var perks: Array = [
		["firepower", ["offense"], {Stat.DAMAGE: Vector2(0, 0.15)}, 15, 3],
		["trigger_happy", ["offense"], {Stat.FIRE_RATE: Vector2(0, 0.12)}, 12, 3],
		["quick_hands", ["ammo"], {Stat.RELOAD_SPEED: Vector2(0, 0.2)}, 20, 3],
		["deep_pockets", ["ammo"], {Stat.MAGAZINE: Vector2(0, 0.25)}, 25, 3],
		["frugal", ["ammo"], {Stat.AMMO_SAVE: Vector2(0.15, 0)}, 15, 3],
		["sharpshooter", ["crit"], {Stat.CRIT_DAMAGE: Vector2(0, 0.3)}, 30, 3],
		["explosive_crits", ["crit", "explosive"], {Stat.EXPLOSIVE_CRIT: Vector2(25, 0)}, 25, 3],
		["kindling", ["fire"], {Stat.BURN_CHANCE: Vector2(0.12, 0)}, 12, 3],
		["pyromaniac", ["fire"], {Stat.DAMAGE_VS_BURNING: Vector2(0, 0.25)}, 25, 3],
		["static_charge", ["electric"], {Stat.SHOCK_CHANCE: Vector2(0.1, 0)}, 10, 3],
		["overload", ["electric"], {Stat.DAMAGE_VS_SHOCKED: Vector2(0, 0.3)}, 30, 3],
		["blade_dash", ["mobility"], {Stat.BLADE_DASH: Vector2(40, 0)}, 40, 3],
		["shockwave_jump", ["mobility", "explosive"], {Stat.SHOCKWAVE_JUMP: Vector2(35, 0)}, 35, 3],
		["adrenaline", ["mobility"], {Stat.MOVE_SPEED: Vector2(0, 0.08), Stat.DASH_COOLDOWN: Vector2(0, -0.15)}, 8, 3],
		["regeneration", ["defense"], {Stat.REGEN: Vector2(1.0, 0)}, 1, 3],
		["scrap_armor", ["defense"], {Stat.ARMOR_ON_KILL: Vector2(5, 0)}, 5, 3],
		["vitality", ["defense"], {Stat.MAX_HEALTH: Vector2(20, 0)}, 20, 3],
		["bounty", ["economy"], {Stat.MONEY_GAIN: Vector2(0, 0.2)}, 20, 3],
		["demolition", ["explosive"], {Stat.EXPLODE_ON_KILL: Vector2(30, 0)}, 30, 3],
		["grenadier", ["explosive"], {Stat.TACTICAL_CHARGES: Vector2(1, 0)}, 1, 2],
		# Phase 6
		["vampire_rounds", ["defense"], {Stat.LIFESTEAL: Vector2(0.015, 0)}, 1.5, 3],
		["piercing_rounds", ["offense"], {Stat.PIERCE: Vector2(1, 0)}, 1, 2],
		["bank_shot", ["offense"], {Stat.RICOCHET: Vector2(1, 0)}, 1, 2],
		["heavy_plating", ["defense"], {Stat.MAX_ARMOR: Vector2(20, 0)}, 20, 3],
		["hot_mag", ["ammo", "offense"], {Stat.ENDMAG_RATE: Vector2(0.25, 0)}, 25, 3],
		["field_medic", ["defense"], {Stat.HEAL_ON_KILL: Vector2(3, 0)}, 3, 3],
		["tactician", ["ability"], {Stat.ABILITY_COOLDOWN: Vector2(0, -0.12)}, 12, 3],
		["salvager", ["explosive", "ability"], {Stat.TACTICAL_ON_KILL: Vector2(0.06, 0)}, 6, 3],
		["executioner", ["crit"], {Stat.EXECUTE: Vector2(0, 0.3)}, 30, 3],
		["point_blank", ["offense"], {Stat.CLOSE_DAMAGE: Vector2(0, 0.2)}, 20, 3],
		["long_shot", ["crit"], {Stat.FAR_DAMAGE: Vector2(0, 0.25)}, 25, 3],
		["high_flyer", ["mobility"], {Stat.AIR_DAMAGE: Vector2(0, 0.2)}, 20, 3],
		["wildfire", ["fire"], {Stat.BURN_DAMAGE: Vector2(0, 0.35)}, 35, 3],
		["lucky_charm", ["economy"], {Stat.LUCK: Vector2(0.2, 0)}, 20, 2],
	]
	for p: Array in perks:
		var r: PerkData = PerkData.new()
		_fill(r, p[0], p[1], p[2], p[3])
		r.max_level = p[4]
		_save(r, "res://data/perks/%s.tres" % p[0])

	# --- Implants -----------------------------------------------------------------------
	var implants: Array = [
		["helix_reflexes", ["mobility"], {Stat.SLOW_AIM: Vector2(1, 0)}, 0],
		["siphon", ["defense"], {Stat.HEAL_ON_KILL: Vector2(6, 0)}, 6],
		["twin_thrusters", ["mobility"], {Stat.DASH_CHARGES: Vector2(1, 0)}, 2],
		["reflex_loader", ["ammo"], {Stat.DASH_RELOAD: Vector2(1, 0)}, 0],
		["helix_eye", ["crit"], {Stat.XRAY: Vector2(1, 0), Stat.CRIT_DAMAGE: Vector2(0, 0.25)}, 25],
		# Phase 6
		["overclock", ["ability"], {Stat.ABILITY_COOLDOWN: Vector2(0, -0.35)}, 35],
		["phoenix_core", ["defense"], {Stat.REVIVE: Vector2(1, 0)}, 0],
		["adrenal_surge", ["mobility"], {Stat.DASH_ON_KILL: Vector2(1, 0)}, 0],
		["nano_armor", ["defense"], {Stat.ARMOR_REGEN: Vector2(4, 0)}, 4],
		["storm_heart", ["electric"], {Stat.SHOCK_CHANCE: Vector2(0.15, 0), Stat.DAMAGE_VS_SHOCKED: Vector2(0, 0.25)}, 15],
		["ghost_protocol", ["mobility"], {Stat.DASH_CLOAK: Vector2(1.0, 0)}, 1],
		["kinetic_battery", ["offense", "mobility"], {Stat.DASH_DAMAGE_BUFF: Vector2(0, 0.5)}, 50],
	]
	for p: Array in implants:
		var r: ImplantData = ImplantData.new()
		_fill(r, p[0], p[1], p[2], p[3])
		r.color = Color(0.2, 0.9, 1.0)
		_save(r, "res://data/implants/%s.tres" % p[0])

	# --- Weapon bonuses: [id, tags, stats, display value, allowed weapons] ---------------
	var affixes: Array = [
		["incendiary", ["fire"], {Stat.BURN_CHANCE: Vector2(0.3, 0)}, 30, []],
		["electric", ["electric"], {Stat.SHOCK_CHANCE: Vector2(0.25, 0)}, 25, []],
		["ricochet", ["offense"], {Stat.RICOCHET: Vector2(1, 0)}, 0, ["pistol", "assault_rifle", "sniper"]],
		["extended_mag", ["ammo"], {Stat.MAGAZINE: Vector2(0, 0.4)}, 40, []],
		["fast_reload", ["ammo"], {Stat.RELOAD_SPEED: Vector2(0, 0.35)}, 35, []],
		["deadeye", ["crit"], {Stat.CRIT_DAMAGE: Vector2(0, 0.5)}, 50, []],
		["piercing", ["offense"], {Stat.PIERCE: Vector2(1, 0)}, 1, []],
		["volatile", ["explosive"], {Stat.EXPLODE_ON_KILL: Vector2(40, 0)}, 40, []],
		["vampiric", ["defense"], {Stat.LIFESTEAL: Vector2(0.04, 0)}, 4, []],
		["frenzy", ["offense"], {Stat.ENDMAG_RATE: Vector2(0.4, 0)}, 40, ["pistol", "assault_rifle"]],
	]
	for p: Array in affixes:
		var r: AffixData = AffixData.new()
		_fill(r, p[0], p[1], p[2], p[3])
		r.allowed_weapons = PackedStringArray(p[4])
		_save(r, "res://data/affixes/%s.tres" % p[0])

	# --- Tactical equipment ---------------------------------------------------------------
	var frag: TacticalData = TacticalData.new()
	frag.id = &"frag"
	frag.kind = TacticalData.Kind.FRAG
	frag.max_charges = 2
	frag.damage = 120.0
	frag.radius = 5.0
	frag.price = 50
	frag.color = Color(0.35, 0.5, 0.25)
	var incendiary: TacticalData = TacticalData.new()
	incendiary.id = &"incendiary"
	incendiary.kind = TacticalData.Kind.INCENDIARY
	incendiary.max_charges = 2
	incendiary.damage = 14.0
	incendiary.radius = 4.5
	incendiary.duration = 5.0
	incendiary.price = 60
	incendiary.color = Color(1.0, 0.4, 0.1)
	var medkit: TacticalData = TacticalData.new()
	medkit.id = &"medkit"
	medkit.kind = TacticalData.Kind.MEDKIT
	medkit.max_charges = 2
	medkit.heal_amount = 40.0
	medkit.price = 60
	medkit.color = Color(0.3, 1.0, 0.4)
	for t: TacticalData in [frag, incendiary, medkit]:
		t.display_name = "TACTICAL_%s" % String(t.id).to_upper()
		t.description = "TACTICAL_%s_DESC" % String(t.id).to_upper()
		_save(t, "res://data/tactical/%s.tres" % t.id)
	# --- Unlock costs at the Armourer (0 = available from the start) ----------------------
	var perk_costs: Dictionary = {"explosive_crits": 40, "overload": 40, "pyromaniac": 40, "bounty": 30,
		"blade_dash": 50, "shockwave_jump": 50, "demolition": 60, "grenadier": 60,
		"piercing_rounds": 45, "bank_shot": 45, "executioner": 40, "high_flyer": 40, "wildfire": 35,
		"salvager": 50, "long_shot": 35}
	for id: String in perk_costs:
		var p: PerkData = load("res://data/perks/%s.tres" % id) as PerkData
		p.unlock_cost = perk_costs[id]
		_save(p, "res://data/perks/%s.tres" % id)

	# --- Permanent upgrades (Engineer): [id, stats per level, display value, costs] -------
	var upgrades: Array = [
		["hp", {Stat.MAX_HEALTH: Vector2(10, 0)}, 10, [15, 30, 50, 80, 120]],
		["plating", {Stat.MAX_ARMOR: Vector2(10, 0)}, 10, [20, 40, 70]],
		["servos", {Stat.MOVE_SPEED: Vector2(0, 0.03)}, 3, [25, 50, 90]],
		["calibration", {Stat.DAMAGE: Vector2(0, 0.04)}, 4, [30, 60, 100, 150]],
		["scavenger", {Stat.LUCK: Vector2(0.15, 0)}, 15, [30, 60, 100]],
		["funding", {Stat.START_MONEY: Vector2(30, 0)}, 30, [15, 30, 50]],
		["intel", {Stat.REROLL_TOKENS: Vector2(1, 0)}, 1, [40, 90]],
		["thrusters", {Stat.DASH_COOLDOWN: Vector2(0, -0.08)}, 8, [25, 55, 90]],
	]
	for u: Array in upgrades:
		var r: UpgradeData = UpgradeData.new()
		r.id = StringName(u[0])
		r.display_name = "UPG_%s" % String(u[0]).to_upper()
		r.description = "UPG_%s_DESC" % String(u[0]).to_upper()
		r.stats = u[1]
		r.display_value = u[2]
		r.costs = PackedInt32Array(u[3])
		_save(r, "res://data/upgrades/%s.tres" % u[0])

	# --- Operators ------------------------------------------------------------------------
	# [id, weapon, hp, armor, speed, ability, cooldown, cost, color, passive stats]
	var ops: Array = [
		["torch", "assault_rifle", 100.0, 50.0, 1.0, OperatorData.Ability.SUPER_FRAG, 16.0, 0, Color(1.0, 0.5, 0.15),
			{Stat.EXPLODE_ON_KILL: Vector2(15, 0)}],
		["bulldozer", "lmg", 150.0, 75.0, 0.9, OperatorData.Ability.SHIELD, 20.0, 120, Color(0.35, 0.6, 0.9),
			{Stat.ARMOR_ON_KILL: Vector2(3, 0)}],
		["flicker", "smg", 80.0, 40.0, 1.12, OperatorData.Ability.CLOAK, 14.0, 150, Color(0.4, 1.0, 0.6),
			{Stat.DASH_CHARGES: Vector2(1, 0), Stat.DASH_COOLDOWN: Vector2(0, -0.15)}],
		["hawk", "sniper", 90.0, 50.0, 1.0, OperatorData.Ability.RECON, 22.0, 160, Color(0.55, 0.75, 1.0),
			{Stat.CRIT_DAMAGE: Vector2(0, 0.25)}],
		["patch", "shotgun", 110.0, 50.0, 1.0, OperatorData.Ability.HEAL_STATION, 20.0, 150, Color(0.95, 0.95, 0.95),
			{Stat.REGEN: Vector2(2, 0)}],
		["sprocket", "carbine", 100.0, 60.0, 1.0, OperatorData.Ability.TURRET, 24.0, 180, Color(1.0, 0.82, 0.2),
			{Stat.TACTICAL_CHARGES: Vector2(1, 0)}],
	]
	for o: Array in ops:
		var od: OperatorData = OperatorData.new()
		var key: String = String(o[0]).to_upper()
		od.id = StringName(o[0])
		od.codename = "OP_%s" % key
		od.role = "OP_%s_ROLE" % key
		od.description = "OP_%s_DESC" % key
		od.ability_name = "OP_%s_ABILITY" % key
		od.ability_description = "OP_%s_ABILITY_DESC" % key
		od.line_ability = "OP_%s_LINE_ABILITY" % key
		od.line_kill = "OP_%s_LINE_KILL" % key
		od.line_start = "OP_%s_LINE_START" % key
		od.passive_description = "OP_%s_PASSIVE" % key
		od.passive_stats = o[9]
		od.start_weapon = load("res://data/weapons/%s.tres" % o[1]) as WeaponData
		od.max_health = o[2]
		od.max_armor = o[3]
		od.speed_mult = o[4]
		od.ability = o[5]
		od.ability_cooldown = o[6]
		od.unlock_cost = o[7]
		od.color = o[8]
		_save(od, "res://data/operators/%s.tres" % o[0])
	print("Data generated.")
	quit()


func _fill(r: ModifierData, id: String, tags: Array, stats: Dictionary, display_value: float) -> void:
	r.id = StringName(id)
	r.display_name = "MOD_%s" % id.to_upper()
	r.description = "MOD_%s_DESC" % id.to_upper()
	r.tags = PackedStringArray(tags)
	r.stats = stats
	r.display_value = display_value
	r.color = _tag_color(tags[0])


func _tag_color(tag: String) -> Color:
	match tag:
		"fire": return Color(1.0, 0.45, 0.1)
		"electric": return Color(0.35, 0.75, 1.0)
		"mobility": return Color(0.4, 1.0, 0.6)
		"crit": return Color(1.0, 0.85, 0.15)
		"defense": return Color(0.35, 0.6, 1.0)
		"explosive": return Color(1.0, 0.3, 0.2)
		"ammo": return Color(0.85, 0.8, 0.6)
		"economy": return Color(1.0, 0.8, 0.3)
		"ability": return Color(0.85, 0.5, 1.0)
	return Color(1.0, 0.6, 0.25)


func _save(r: Resource, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err: Error = ResourceSaver.save(r, path)
	if err != OK:
		push_error("Could not save %s (%d)" % [path, err])
