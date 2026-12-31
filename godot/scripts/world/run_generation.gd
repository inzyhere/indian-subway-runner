extends RefCounted
## Versioned, deterministic, independent descriptor streams. No global RNG
## or render/frame-rate dependency. Original scripted course remains a
## dedicated reproducible showcase; ordinary runs always use the new stream.
const VERSION:=1
const STATION_COUNT:=8
const FORMATION_COUNT:=8
const HISTORY_LENGTH:=3
const SHOWCASE_SEED:=421337

# Arithmetic kept in a positive 31-bit domain. This algorithm is part of the
# replay format (not the engine RNG), so changing it needs a version bump.
static func draw(seed_value:int,stream:int,index:int,attempt:int,limit:int)->int:
	assert(limit>0)
	var n:=posmod(seed_value,2147483647)
	n=posmod(n*48271+stream*69621+index*8191+attempt*104729+1013904223,2147483647)
	n=posmod(n*48271+12820163,2147483647)
	n=posmod((n^(n>>11))*48271+68257,2147483647)
	return n%limit

static func describe(seed_value:int,showcase:bool=false)->Dictionary:
	return {"version":VERSION,"seed":seed_value,
		"station":0 if showcase else draw(seed_value,11,0,0,STATION_COUNT),
		"formation":0 if showcase else draw(seed_value,29,0,0,FORMATION_COUNT),
		"showcase":showcase}

static func record(descriptor:Dictionary)->Dictionary:
	return {"version":VERSION,"seed":int(descriptor["seed"]),
		"station":int(descriptor["station"]),"formation":int(descriptor["formation"])}

static func next_seed(initial_seed:int,history:Array)->Dictionary:
	# Choose a new seed whose complete descriptor is itself reproducible;
	# exclude the last three stations and formations, not just the last seed.
	# Enumerating a deterministic attempt stream bounds startup time.
	for i in range(1024):
		var candidate_seed:=posmod(initial_seed+i*104729,4294967296)
		var d:=describe(candidate_seed)
		if _not_recent(d,history):
			return d
	# Recent sets are strictly less than the catalogue. Search a finite
	# alternate stream; this is only a defensive path for a pathological seed.
	for i in range(4096):
		var d:=describe(draw(initial_seed,157,i,0,2147483647))
		if _not_recent(d,history):
			return d
	push_warning("Generation history search exhausted; using deterministic fresh seed")
	return describe(draw(initial_seed,159,0,0,2147483647))

static func _not_recent(candidate:Dictionary,history:Array)->bool:
	for row in history:
		if row is Dictionary and (int(row.get("station",-1))==int(candidate["station"]) or int(row.get("formation",-1))==int(candidate["formation"])):
			return false
	return true

static func remember(history:Array,descriptor:Dictionary)->Array:
	var result:=history.duplicate(true)
	if not bool(descriptor.get("showcase",false)):
		result.append(record(descriptor))
		while result.size()>HISTORY_LENGTH:
			result.pop_front()
	return result

# Stable shuffled bag: every nine waves still contains one of each certified
# pattern, so gift/magnet density and the existing difficulty curve stay intact.
static func wave_order(seed_value:int,bag:int)->Array[int]:
	var ids:Array[int]=[0,1,2,3,4,5,6,7,8]
	for i in range(ids.size()-1,0,-1):
		var j:=draw(seed_value,53,bag,i,i+1)
		var temp:=ids[i]
		ids[i]=ids[j]
		ids[j]=temp
	return ids
