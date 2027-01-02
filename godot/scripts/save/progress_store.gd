extends RefCounted
## Offline-only earned rewards. Two checksummed generations; not cheat protection.
const VERSION := 3
const RailPass = preload("res://scripts/save/rail_pass.gd")
const PlayerSelection = preload("res://scripts/save/player_selection.gd")
const RosterV19=preload("res://scripts/world/character_roster_v19.gd")
const GearCatalog=preload("res://scripts/world/gear_catalog.gd")
const RunGeneration = preload("res://scripts/world/run_generation.gd")
const Chapters=preload("res://scripts/world/rail_chapter_catalog.gd")
const MAX_COUNT := 1000000000
const MAX_BOXES := 128
const MAX_BYTES := 128 * 1024
const OUTFIT_COSTS := {"classic":0,"metro":100,"monsoon":250,"sunset":500,"aarav":0,"meera":0,"anaya":0,"kabir":800,"kavya":1200}
const FREE_ROSTER:Array[String]=["aarav","meera","anaya"]
const MAX_COUNTER := MAX_COUNT
# Additive preferences: existing v3 envelopes without them remain readable.
const PREFERENCE_DEFAULTS := {"voices":true,"music_volume":100,"effects_volume":100,"voice_volume":100,"graphics_quality":"medium","subtitles":"off","haptics":true,"story_seen":false}

var directory: String
var data: Dictionary
var generation: int = 0
var active_slot: int = -1
var read_only: bool = false
var recovery: String = ""
var memory_only := false

func _init(root: String = "user://") -> void:
	directory = root
	data = defaults()

static func defaults() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var initial:Dictionary={
		"best_score": 0, "best_distance_m": 0, "runs": 0,
		"coins_total": 0, "coins_wallet": 0, "skin_tokens": 0, "headstarts": 0,
		"owned_outfits": ["classic","aarav","meera","anaya"], "selected_outfit": "classic",
		"owned_boards":[GearCatalog.DEFAULT_BOARD],"selected_board":GearCatalog.DEFAULT_BOARD,
		"magnet_level": 0, "pending_boxes": [], "last_reveal": {},
		"seed": rng.randi(), "next_box_id": 1, "next_run_id": 1,
		"active_run": 0, "last_finished_run": 0, "active_headstart": false, "music": true, "effects": true,
		"voices":true,"music_volume":100,"effects_volume":100,"voice_volume":100,"graphics_quality":"medium","subtitles":"off","haptics":true,"story_seen":false,
		"passport":RailPass.empty(), "recent_generations":[]
	}
	if Chapters.enabled():initial=Chapters.normalize(initial)
	return RosterV19.migrate_payload(initial) if RosterV19.verified_ready() else initial

static func _whole(n: Variant, maximum: int = MAX_COUNT) -> bool:
	return (n is int or n is float) and is_finite(float(n)) and float(n) == floor(float(n)) and float(n) >= 0.0 and float(n) <= float(maximum)

static func _valid_id(id: Variant) -> bool:
	if not id is String or id.length() == 0 or id.length() > 64:
		return false
	for ch: String in id:
		if not ch in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-":
			return false
	return true

static func _valid_box(value: Variant) -> bool:
	if not value is Dictionary or not _whole(value.get("id")) or int(value["id"]) == 0:
		return false
	var kind: Variant = value.get("kind")
	var amount: Variant = value.get("amount")
	if not _whole(amount):
		return false
	match kind:
		"coins": return int(amount) in [500, 1500, 5000]
		"skin_tokens", "headstarts": return int(amount) == 1
		_: return false

static func valid_preference(key:String,value:Variant)->bool:
	match key:
		"music","effects","voices","haptics","story_seen": return value is bool
		"music_volume","effects_volume","voice_volume": return _whole(value,100)
		"graphics_quality": return value is String and value in ["low","medium","high"]
		"subtitles": return value is String and value in ["off","english","hindi"]
		_: return false

static func _valid_payload(value: Variant) -> bool:
	if not value is Dictionary or not Chapters.state_valid(value):
		return false
	for key: String in PREFERENCE_DEFAULTS:
		if value.has(key) and not valid_preference(key,value[key]):
			return false
	if value.has("passport") and not RailPass.valid(value.passport): return false
	var history:Variant=value.get("recent_generations",[])
	if not history is Array or history.size()>RunGeneration.HISTORY_LENGTH:
		return false
	for row in history:
		if not row is Dictionary or not _whole(row.get("version"),RunGeneration.VERSION) or int(row["version"])!=RunGeneration.VERSION:
			return false
		if not _whole(row.get("seed"),4294967295) or not _whole(row.get("station"),RunGeneration.STATION_COUNT-1) or not _whole(row.get("formation"),RunGeneration.FORMATION_COUNT-1):
			return false
	for key: String in ["best_score", "best_distance_m", "runs", "coins_total", "coins_wallet", "skin_tokens", "headstarts", "next_box_id", "next_run_id", "active_run", "last_finished_run"]:
		if not _whole(value.get(key)):
			return false
	if not _whole(value.get("seed"), 4294967295) or not _whole(value.get("magnet_level"), 5):
		return false
	if int(value["coins_wallet"]) > int(value["coins_total"]) or int(value["next_box_id"]) < 1 or int(value["next_run_id"]) < 1:
		return false
	if int(value["active_run"]) >= int(value["next_run_id"]) or int(value["last_finished_run"]) >= int(value["next_run_id"]):
		return false
	if int(value["active_run"]) > 0 and int(value["active_run"]) <= int(value["last_finished_run"]):
		return false
	if not value.get("music") is bool or not value.get("effects") is bool or not value.get("active_headstart") is bool:
		return false
	if not value.get("active_booster",false) is bool or (value.get("active_booster",false) and int(value.active_run)==0): return false
	if value["active_headstart"] and int(value["active_run"]) == 0:
		return false
	var owned: Variant = value.get("owned_outfits")
	if not owned is Array or not owned.has("classic") or owned.size() > 256:
		return false
	var seen := {}
	for id: Variant in owned:
		if not _valid_id(id) or seen.has(id):
			return false
		seen[id] = true
	if not owned.has(value.get("selected_outfit")):
		return false
	# Optional additive v3 cosmetic collection; old saves migrate safely.
	var boards:Variant=value.get("owned_boards",[GearCatalog.DEFAULT_BOARD])
	var selected_board:Variant=value.get("selected_board",GearCatalog.DEFAULT_BOARD)
	if not boards is Array or boards.size()>GearCatalog.BOARD_COUNT or not boards.has(GearCatalog.DEFAULT_BOARD) or not selected_board is String or not boards.has(selected_board):
		return false
	var deck_seen:Dictionary={}
	for deck in boards:
		if not deck is String or not GearCatalog.valid(deck) or deck_seen.has(deck):return false
		deck_seen[deck]=true
	var boxes: Variant = value.get("pending_boxes")
	var reveal: Variant = value.get("last_reveal")
	if not boxes is Array or boxes.size() > MAX_BOXES or not reveal is Dictionary:
		return false
	seen.clear()
	for box: Variant in boxes:
		if not _valid_box(box) or int(box["id"]) >= int(value["next_box_id"]) or seen.has(int(box["id"])):
			return false
		seen[int(box["id"])] = true
	if not reveal.is_empty() and (not _valid_box(reveal) or seen.has(int(reveal["id"])) or int(reveal["id"]) >= int(value["next_box_id"])):
		return false
	return true

## JSON decodes numbers as float; validate first, then normalize counters.
static func _normalize_payload(value: Dictionary) -> Dictionary:
	var result := value.duplicate(true)
	if Chapters.enabled():result=Chapters.normalize(result)
	result.passport=RailPass.normalize(result.passport) if result.has("passport") else RailPass.empty()
	result["recent_generations"]=result.get("recent_generations",[])
	result["owned_boards"]=result.get("owned_boards",[GearCatalog.DEFAULT_BOARD])
	result["selected_board"]=result.get("selected_board",GearCatalog.DEFAULT_BOARD)
	for row in result["recent_generations"]:
		for field in ["version","seed","station","formation"]: row[field]=int(row[field])
	for key:String in PREFERENCE_DEFAULTS:
		if not result.has(key):
			# Preserve the user's old combined voice/SFX choice on migration.
			result[key]=result.get("effects",true) if key=="voices" else PREFERENCE_DEFAULTS[key]
	for key:String in ["music_volume","effects_volume","voice_volume"]:
		result[key]=int(result[key])
	# Additive free base roster for validated old saves; preserve paid IDs.
	if RosterV19.verified_ready():
		result=RosterV19.migrate_payload(result)
	for id in FREE_ROSTER if not RosterV19.verified_ready() else []:
		if not result["owned_outfits"].has(id) and result["owned_outfits"].size()<256:
			result["owned_outfits"].append(id)
	for key: String in ["best_score", "best_distance_m", "runs", "coins_total", "coins_wallet", "skin_tokens", "headstarts", "next_box_id", "next_run_id", "active_run", "last_finished_run", "seed", "magnet_level"]:
		result[key] = int(result[key])
	for box: Dictionary in result["pending_boxes"]:
		box["id"] = int(box["id"])
		box["amount"] = int(box["amount"])
	if not result["last_reveal"].is_empty():
		result["last_reveal"]["id"] = int(result["last_reveal"]["id"])
		result["last_reveal"]["amount"] = int(result["last_reveal"]["amount"])
	return result

func _path(slot: int) -> String:
	return directory.path_join("runner_progress_%d.json" % slot)

static func _checksum(version: int, gen: int, payload: String) -> String:
	return ("%d:%d:%s" % [version, gen, payload]).sha256_text()

func _read_slot(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"state": "missing"}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() > MAX_BYTES:
		return {"state": "bad"}
	var parser := JSON.new()
	if parser.parse(f.get_as_text()) != OK or not parser.data is Dictionary:
		return {"state": "bad"}
	var envelope: Dictionary = parser.data
	if not _whole(envelope.get("version")) or not _whole(envelope.get("generation")):
		return {"state": "bad"}
	var version := int(envelope["version"])
	var gen := int(envelope["generation"])
	var payload: Variant = envelope.get("payload")
	if not payload is String or envelope.get("checksum") != _checksum(version, gen, payload):
		return {"state": "bad"}
	if version > VERSION:
		return {"state": "future"}
	if parser.parse(payload) != OK or version not in [1, 2, VERSION]:
		return {"state": "bad"}
	var decoded: Variant = parser.data
	if version < VERSION:
		if not _valid_legacy_payload(decoded, version):
			return {"state": "bad"}
		decoded = _migrate_legacy(decoded, version)
	if not _valid_payload(decoded):
		return {"state": "bad"}
	return {"state": "valid", "generation": gen, "data": _normalize_payload(decoded)}

func load_progress() -> Dictionary:
	if memory_only:
		if RosterV19.verified_ready():data=RosterV19.migrate_payload(data)
		return data.duplicate(true)
	data = defaults()
	generation = 0
	active_slot = -1
	read_only = false
	recovery = ""
	var bad := false
	for slot in range(2):
		var result := _read_slot(_path(slot))
		match result["state"]:
			"bad": bad = true
			"future": read_only = true
			"valid":
				if active_slot < 0 or int(result["generation"]) > generation:
					active_slot = slot
					generation = int(result["generation"])
					data = result["data"].duplicate(true)
	if read_only:
		recovery = "newer_save"
	elif bad:
		recovery = "backup_recovered" if active_slot >= 0 else "both_unreadable"
		read_only = active_slot < 0
	elif active_slot < 0:
		# A preferences-only install or deleted progress journal can keep a
		# known free identity. Locked entitlements require a valid journal.
		# Don't overwrite/repair a corrupt or future-version journal.
		data["selected_outfit"]=PlayerSelection.recover_missing_journal(directory,data["owned_outfits"])
	selected_runner()
	return data.duplicate(true)

## Recheck the stable ConfigFile preference every run; ownership remains journal-authoritative.
func selected_runner()->String:
	if RosterV19.verified_ready() and (not data.get("owned_outfits",[]).has("r01") or not data.get("owned_outfits",[]).has("r02") or not RosterV19.has(String(data.get("selected_outfit","")))):
		data=RosterV19.migrate_payload(data)
	if memory_only:
		var candidate:=String(data.get("selected_outfit","classic"))
		return candidate if PlayerSelection.valid_outfit(candidate,data.get("owned_outfits",[])) else PlayerSelection.default_outfit()
	return PlayerSelection.resolve(data,directory,not read_only)

func commit(next: Dictionary) -> bool:
	if read_only or generation >= MAX_COUNT or not _valid_payload(next):
		return false
	if memory_only:
		generation += 1
		data = _normalize_payload(next)
		return true
	var slot := 0 if active_slot < 0 else 1 - active_slot
	var path := _path(slot)
	var temp := path + ".tmp"
	var gen := generation + 1
	var payload := JSON.stringify(next)
	var envelope := JSON.stringify({"version": VERSION, "generation": gen, "payload": payload, "checksum": _checksum(VERSION, gen, payload)})
	if envelope.to_utf8_buffer().size() > MAX_BYTES or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory)) != OK:
		return false
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(envelope)
	file.flush()
	var err := file.get_error()
	file.close()
	if err != OK:
		return false
	var verified := _read_slot(temp)
	if verified.get("state") != "valid" or int(verified["generation"]) != gen:
		return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(path)) != OK:
		return false
	verified = _read_slot(path)
	if verified.get("state") != "valid" or int(verified["generation"]) != gen:
		return false
	generation = gen
	active_slot = slot
	data = _normalize_payload(next)
	selected_runner()
	return true

# v1 and v2 are accepted solely through the original checksum envelope.
static func _valid_legacy_payload(value: Variant, version: int) -> bool:
	if not value is Dictionary:
		return false
	for key: String in ["best_score", "best_distance_m", "runs", "coins_total"]:
		if not _whole(value.get(key)):
			return false
	if not value.get("music") is bool or not value.get("effects") is bool:
		return false
	if version == 1:
		return true
	if not _whole(value.get("coins_wallet")) or int(value["coins_wallet"]) > int(value["coins_total"]):
		return false
	var owned: Variant = value.get("owned_outfits")
	if not owned is Array or not owned.has("classic") or owned.size() > OUTFIT_COSTS.size():
		return false
	var seen := {}
	for id: Variant in owned:
		if not id is String or not OUTFIT_COSTS.has(id) or seen.has(id):
			return false
		seen[id] = true
	return owned.has(value.get("selected_outfit"))

static func _migrate_legacy(old: Dictionary, version: int) -> Dictionary:
	var migrated := defaults()
	for key: String in ["best_score", "best_distance_m", "runs", "coins_total", "music", "effects"]:
		migrated[key] = old[key]
	if version == 1:
		migrated["coins_wallet"] = int(old["coins_total"])
	else:
		migrated["coins_wallet"] = old["coins_wallet"]
		migrated["owned_outfits"] = old["owned_outfits"].duplicate()
		migrated["selected_outfit"] = old["selected_outfit"]
	return migrated

## Opening a fresh run abandons any interrupted, unbanked prior run.
func begin_run(use_headstart: bool = false, settings: Dictionary = {}, generation_descriptor:Dictionary={}, competitive:bool=false) -> int:
	if int(data["next_run_id"]) >= MAX_COUNT or (use_headstart and int(data["headstarts"]) == 0):
		return 0
	var next := data.duplicate(true)
	var id := int(next["next_run_id"])
	for key:String in settings:
		if valid_preference(key,settings[key]): next[key]=settings[key]
	if not generation_descriptor.is_empty():
		next["recent_generations"]=RunGeneration.remember(next.get("recent_generations",[]),generation_descriptor)
	next["active_run"] = id
	next["active_booster"] = false
	if not competitive and next.has("passport") and int(next.passport.armed)==1 and int(next.passport.booster)>0:
		next.passport.armed=0
		next.passport.booster-=1
		next["active_booster"]=true
	if Chapters.enabled():next["active_chapter"]=Chapters.selected(next,Chapters.available_ids())
	next["active_headstart"] = use_headstart
	if use_headstart:
		next["headstarts"] = int(next["headstarts"]) - 1
	next["next_run_id"] = id + 1
	return id if commit(next) else 0

## Reward is fixed by persistent save seed + monotonic box ID. No roll on reveal.
static func reward_for(seed_value: int, id: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ (id * 104729)
	var draw := rng.randi_range(0, 99)
	var kind := "coins"
	var amount := 500
	if draw >= 55 and draw < 78:
		amount = 1500
	elif draw >= 78 and draw < 83:
		amount = 5000
	elif draw >= 83 and draw < 93:
		if RosterV19.verified_ready():
			# The new roster uses earned coins only; never generate unusable new tokens.
			amount=1500
		else:
			kind = "skin_tokens"
			amount = 1
	elif draw >= 93:
		kind = "headstarts"
		amount = 1
	return {"id": id, "kind": kind, "amount": amount}

func finish_run(score: int, distance: float, coins: int, gifts: int, run_id: int, settings: Dictionary = {}, stats:Dictionary={}) -> bool:
	if run_id <= 0:
		return false
	if run_id == int(data["last_finished_run"]):
		return true
	if run_id != int(data["active_run"]):
		return false
	var next := _finished_candidate(score, distance, coins, gifts, settings)
	if next.is_empty():
		return false
	next["active_run"] = 0
	next["active_headstart"] = false
	next["last_finished_run"] = run_id
	next["active_booster"]=false
	if not stats.is_empty():
		if not RailPass.Rules.MODES.has(stats.get("mode")) or not RailPass._num(stats.get("stamp"),7): return false
		RailPass.record(next,stats,clampi(int(distance),0,MAX_COUNT),clampi(coins,0,MAX_COUNT),clampi(score,0,MAX_COUNT))
	if Chapters.enabled():next=Chapters.record_finish(next,distance)
	return commit(next)

func _finished_candidate(score: int, distance: float, coins: int, gifts: int, settings: Dictionary) -> Dictionary:
	if gifts < 0 or gifts > MAX_BOXES or coins < 0 or not is_finite(distance):
		return {}
	if int(data["next_box_id"]) + gifts > MAX_COUNT or data["pending_boxes"].size() + gifts > MAX_BOXES:
		return {}
	var next := data.duplicate(true)
	for key:String in settings:
		if valid_preference(key,settings[key]): next[key]=settings[key]
	next["best_score"] = maxi(int(next["best_score"]), clampi(score, 0, MAX_COUNT))
	next["best_distance_m"] = maxi(int(next["best_distance_m"]), int(clampf(distance, 0.0, float(MAX_COUNT))))
	next["runs"] = mini(MAX_COUNT, int(next["runs"]) + 1)
	var available := mini(MAX_COUNT - int(next["coins_total"]), coins)
	next["coins_total"] = int(next["coins_total"]) + available
	next["coins_wallet"] = int(next["coins_wallet"]) + available
	for i in range(gifts):
		var box_id := int(next["next_box_id"])
		next["pending_boxes"].append(reward_for(int(next["seed"]), box_id))
		next["next_box_id"] = box_id + 1
	return next

# Legacy API remains one commit for integrations which have no active run ID.
# The game's production entry point uses explicit begin_run/finish_run.
func record_finished_run(score: int, distance: int, coins: int, settings: Dictionary = {}) -> bool:
	var active := int(data["active_run"])
	if active > 0:
		return finish_run(score, float(distance), coins, 0, active, settings)
	var next := _finished_candidate(score, float(distance), coins, 0, settings)
	return not next.is_empty() and commit(next)

func open_box() -> Dictionary:
	# The reveal stays committed until the player dismisses it.
	if not data["last_reveal"].is_empty():
		return data["last_reveal"].duplicate(true)
	if data["pending_boxes"].is_empty():
		return {}
	var next := data.duplicate(true)
	var box: Dictionary = next["pending_boxes"].pop_front()
	var count := int(box["amount"])
	match box["kind"]:
		"coins":
			var delta := mini(MAX_COUNT - int(next["coins_total"]), count)
			next["coins_total"] = int(next["coins_total"]) + delta
			next["coins_wallet"] = int(next["coins_wallet"]) + delta
		"skin_tokens", "headstarts":
			var key: String = box["kind"]
			next[key] = mini(MAX_COUNT, int(next[key]) + count)
	next["last_reveal"] = box
	return box.duplicate(true) if commit(next) else {}

func acknowledge_box() -> bool:
	if data["last_reveal"].is_empty():
		return true
	var next := data.duplicate(true)
	next["last_reveal"] = {}
	return commit(next)

# Override price only from vetted catalogue; default preserves original four IDs.
static func purchase_candidate(current: Dictionary, id: String, catalogue_cost: int = -1) -> Dictionary:
	if RosterV19.has(id):
		if not RosterV19.verified_ready() or not _valid_payload(current):return {}
		return RosterV19.purchase_candidate(RosterV19.migrate_payload(current),id,catalogue_cost)
	if RosterV19.verified_ready():return {}
	var cost := catalogue_cost if catalogue_cost >= 0 else int(OUTFIT_COSTS.get(id, -1))
	if not _valid_payload(current) or not _valid_id(id) or cost < 0 or cost > MAX_COUNT or current["owned_outfits"].has(id):
		return {}
	if current["owned_outfits"].size() >= 256 or int(current["coins_wallet"]) < cost:
		return {}
	var next := current.duplicate(true)
	next["coins_wallet"] = int(next["coins_wallet"]) - cost
	next["owned_outfits"].append(id)
	next["selected_outfit"] = id
	return next

static func select_candidate(current: Dictionary, id: String) -> Dictionary:
	if RosterV19.verified_ready() and not RosterV19.has(id):return {}
	if not _valid_payload(current) or not current["owned_outfits"].has(id):
		return {}
	var next := current.duplicate(true)
	next["selected_outfit"] = id
	return next

func purchase_outfit(id: String, catalogue_cost: int = -1) -> bool:
	var next := purchase_candidate(data, id, catalogue_cost)
	return not next.is_empty() and commit(next)

func select_outfit(id: String) -> bool:
	var next := select_candidate(data, id)
	return not next.is_empty() and commit(next)

# Aliases for the new catalogue.
func purchase_skin(id: String, cost: int) -> bool:
	return purchase_outfit(id, cost)

func select_skin(id: String) -> bool:
	return select_outfit(id)

static func board_candidate(current:Dictionary,id:String,buy:bool)->Dictionary:
	if not _valid_payload(current) or not GearCatalog.valid(id):return {}
	var next:=_normalize_payload(current)
	var owned:Array=next["owned_boards"]
	if buy:
		var cost:=GearCatalog.price(id)
		if owned.has(id) or cost<0 or int(next["coins_wallet"])<cost:return {}
		next["coins_wallet"]=int(next["coins_wallet"])-cost
		owned.append(id)
	elif not owned.has(id):return {}
	next["selected_board"]=id
	return next

func equip_board(id:String,buy:bool=false)->bool:
	var next:=board_candidate(data,id,buy)
	return not next.is_empty() and commit(next)

func upgrade_magnet(cost: int) -> bool:
	if int(data["magnet_level"]) >= 5 or cost < 0 or int(data["coins_wallet"]) < cost:
		return false
	var next := data.duplicate(true)
	next["coins_wallet"] = int(next["coins_wallet"]) - cost
	next["magnet_level"] = int(next["magnet_level"]) + 1
	return commit(next)

func redeem_skin_token(id: String) -> bool:
	if RosterV19.has(id) or RosterV19.verified_ready():return false
	if not _valid_id(id) or data["owned_outfits"].has(id) or int(data["skin_tokens"]) < 1 or data["owned_outfits"].size() >= 256:
		return false
	var next := data.duplicate(true)
	next["skin_tokens"] = int(next["skin_tokens"]) - 1
	next["owned_outfits"].append(id)
	next["selected_outfit"] = id
	return commit(next)

func consume_headstart() -> bool:
	if int(data["active_run"]) == 0 or data["active_headstart"] or int(data["headstarts"]) <= 0:
		return false
	var next := data.duplicate(true)
	next["headstarts"] = int(next["headstarts"]) - 1
	next["active_headstart"] = true
	return commit(next)

func set_preference(key:String,value:Variant)->bool:
	if not valid_preference(key,value):
		return false
	if data.get(key)==value:
		return true
	var next:=data.duplicate(true)
	next[key]=value
	return commit(next)

func mark_story_seen()->bool:
	return set_preference("story_seen",true)

func set_audio_settings(music: bool, effects: bool) -> bool:
	if data["music"] == music and data["effects"] == effects:
		return true
	var next := data.duplicate(true)
	next["music"] = music
	next["effects"] = effects
	return commit(next)

## The previous process may have closed during an unbanked run. Retire
## that receipt without inventing a score or consuming another booster.
func abandon_run() -> bool:
	if int(data.active_run)==0: return true
	var next := data.duplicate(true)
	next.active_run=0
	next.active_headstart=false
	next["active_booster"]=false
	return commit(next)
