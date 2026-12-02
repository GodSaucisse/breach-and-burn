class_name Rarity
## Weapon rarity tables: colors, stat scaling, number of random bonuses, drop weights.

const COMMON: int = 0
const RARE: int = 1
const EPIC: int = 2
const LEGENDARY: int = 3

const COLORS: Array[Color] = [Color(0.78, 0.78, 0.78), Color(0.3, 0.6, 1.0), Color(0.72, 0.35, 1.0), Color(1.0, 0.58, 0.12)]
const KEYS: Array[String] = ["RARITY_COMMON", "RARITY_RARE", "RARITY_EPIC", "RARITY_LEGENDARY"]
const DAMAGE_MULT: Array[float] = [1.0, 1.12, 1.25, 1.4]
const AFFIX_COUNT: Array[int] = [0, 1, 2, 2]
const WEIGHTS: Array[float] = [55.0, 30.0, 12.0, 3.0]
const PRICE: Array[int] = [60, 110, 180, 300]


## Random rarity. `luck` (0..1) shifts weight toward higher rarities.
static func roll(rng: RandomNumberGenerator, luck: float = 0.0, min_rarity: int = COMMON) -> int:
	var w: Array[float] = []
	var total: float = 0.0
	for i: int in WEIGHTS.size():
		var v: float = WEIGHTS[i] * (1.0 + luck * i * 1.5) if i >= min_rarity else 0.0
		w.append(v)
		total += v
	var r: float = rng.randf() * total
	for i: int in w.size():
		r -= w[i]
		if r <= 0.0:
			return i
	return COMMON


static func color(rarity: int) -> Color:
	return COLORS[clampi(rarity, 0, 3)]
