class_name TacticalData
extends Resource
## Active tactical equipment (G key) with limited charges.

enum Kind { FRAG, INCENDIARY, MEDKIT }

@export var id: StringName = &""
@export var display_name: String = ""
@export var description: String = ""
@export var kind: Kind = Kind.FRAG
@export var max_charges: int = 2
@export var damage: float = 110.0
@export var radius: float = 5.0
@export var fuse_time: float = 1.3
@export var duration: float = 5.0
@export var heal_amount: float = 40.0
@export var price: int = 60
@export var color: Color = Color(0.4, 0.6, 0.3)
