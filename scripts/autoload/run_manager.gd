extends Node
## Owns the current run: seed, sectors, rooms, run money.

var seed_value: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Starts a new run. A seed of 0 picks a random seed.
func start_run(p_seed: int = 0) -> void:
	seed_value = p_seed if p_seed != 0 else randi()
	rng.seed = seed_value
