extends RefCounted
## Each nine-wave set still visits every theme. Sample several deterministic
## permutations, then price the transitions, including the previous set's tail.
const Seeds = preload("res://scripts/world/run_generation.gd")
const LOAD := [1, 0, 3, 2, 3, 0, 3, 2, 1]
const EARLY := [0, 1, 2, 1, 3, 1, 0, 2, 3]
const LATE := [2, 3, 1, 2, 3, 0, 3, 2, 1]

static func order(seed_value:int, block:int, previous:int) -> Array[int]:
	var best:Array[int] = []
	var least := 100000
	for attempt in range(8):
		var ids := Seeds.wave_order(seed_value, block * 8 + attempt)
		if ids[0] == previous:
			var swap := ids[0]
			ids[0] = ids[1]
			ids[1] = swap
		var cost := 0
		var last := previous
		for i in range(ids.size()):
			var id := ids[i]
			var desired:int = EARLY[i] if block == 0 else LATE[i]
			cost += absi(LOAD[id] - desired)
			if last >= 0:
				if LOAD[last] == 3 and LOAD[id] == 3: cost += 14
				if LOAD[last] == 0 and LOAD[id] == 0: cost += 8
				if last in [2,7] and id in [2,7]: cost += 12
			if i == 0 and block == 0 and LOAD[id] > 1: cost += 20
			last = id
		if cost < least:
			least = cost
			best = ids
	return best

## After the introductory set, vary the actual lane sequences. Keep the
## reservation bound of the original set and never change a published wave.
static func variant(seed_value:int, index:int, family:int) -> int:
	if index < 9 or family not in [4,5,6]: return family
	var choice := Seeds.draw(seed_value, 233, index, 0, 3)
	return family if choice == 0 else 9 + (family - 4) * 2 + choice - 1

static func pace(speed:float, target:float, elapsed:float, dt:float) -> float:
	# Continuous acceleration after the handoff. Reach the cap in a few
	# minutes of sustained play. Boost expiry never brakes in a single frame.
	var acceleration := lerpf(0.02,0.135,smoothstep(26.0,56.0,elapsed))
	return move_toward(speed,target,dt * (1.8 if speed > target else acceleration))
