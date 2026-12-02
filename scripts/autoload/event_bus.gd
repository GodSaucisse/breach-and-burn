extends Node
## Global signal hub. Systems emit and listen here instead of referencing each other.
@warning_ignore_start("unused_signal")

signal player_damaged(info: DamageInfo)
signal player_died
## Fired by player weapons when they hit an enemy (for the hitmarker).
signal enemy_hit(is_crit: bool, killed: bool)
signal enemy_killed(enemy: Node3D)
signal camera_shake(amount: float)
signal room_entered(index: int)
signal room_cleared(index: int)
signal wave_started(room_index: int, wave_index: int)
signal boss_spawned(boss: Node3D)
signal boss_defeated
## Radio-style subtitle. `speaker_key` and `text_key` are translation keys.
signal subtitle(speaker_key: String, text_key: String)
## Big centered message (already translated text).
signal banner(text: String)
## Player pressed interact next to the merchant.
signal shop_requested(merchant: Node3D)
## Flashbang hit the player (0..1 intensity).
signal flashbang(intensity: float)
