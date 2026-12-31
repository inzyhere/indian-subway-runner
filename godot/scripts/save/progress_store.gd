extends RefCounted

# Two independent app-private slots. Never overwrite the last valid generation.
# Integrity hash detects corruption, not adversarial tampering.
const VERSION := 2
const OUTFIT_COSTS := {"classic":0,"metro":100,"monsoon":250,"sunset":500}
const MAX_BYTES := 16384
const MAX_COUNTER := 1000000000
var directory: String
var generation := 0
var active_slot := -1
var read_only := false
var data := {}
var recovery := ""

func _init(root: String = "user://") -> void:
	directory = root
	data = defaults()

static func defaults() -> Dictionary:
	return {"best_score": 0, "best_distance_m": 0, "runs": 0, "coins_total": 0, "music": true, "effects": true, "coins_wallet": 0, "owned_outfits":["classic"], "selected_outfit":"classic"}

func _path(slot: int) -> String:
	return directory.path_join("runner_progress_%d.json" % slot)

static func _whole(value: Variant, maximum: int) -> bool:
	if not value is int and not value is float:
		return false
	var n := float(value)
	return is_finite(n) and n >= 0.0 and n <= float(maximum) and n == floor(n)

static func _checksum(version: int, gen: int, payload: String) -> String:
	return ("%d:%d:%s" % [version, gen, payload]).sha256_text()

static func _validate_payload(payload: Variant, version: int = VERSION) -> bool:
	if not payload is Dictionary:
		return false
	for field in ["best_score", "best_distance_m", "runs", "coins_total"]:
		if not _whole(payload.get(field), MAX_COUNTER):
			return false
	for field in ["music", "effects"]:
		if not payload.get(field) is bool:
			return false
	if version == 1:
		return true
	if not _whole(payload.get("coins_wallet"),MAX_COUNTER) or int(payload["coins_wallet"]) > int(payload["coins_total"]):
		return false
	var owned: Variant = payload.get("owned_outfits")
	if not owned is Array or not owned.has("classic") or owned.size()>OUTFIT_COSTS.size():
		return false
	var seen := {}
	for id in owned:
		if not id is String or not OUTFIT_COSTS.has(id) or seen.has(id):
			return false
		seen[id] = true
	if not payload.get("selected_outfit") is String or not owned.has(payload["selected_outfit"]):
		return false
	return true

static func _migrate_v1(old: Dictionary) -> Dictionary:
	var result := defaults()
	for key in ["best_score","best_distance_m","runs","coins_total","music","effects"]:
		result[key] = old[key]
	result["coins_wallet"] = int(old["coins_total"])
	return result

static func purchase_candidate(current: Dictionary, id: String) -> Dictionary:
	if not _validate_payload(current) or not OUTFIT_COSTS.has(id) or current["owned_outfits"].has(id):
		return {}
	var price := int(OUTFIT_COSTS[id])
	if int(current["coins_wallet"]) < price:
		return {}
	var next := current.duplicate(true)
	next["coins_wallet"] = int(next["coins_wallet"])-price
	next["owned_outfits"].append(id)
	next["selected_outfit"] = id
	return next

static func select_candidate(current: Dictionary, id: String) -> Dictionary:
	if not _validate_payload(current) or not current["owned_outfits"].has(id):
		return {}
	var next := current.duplicate(true)
	next["selected_outfit"] = id
	return next

func purchase_outfit(id: String) -> bool:
	var next := purchase_candidate(data,id)
	return not next.is_empty() and commit(next)

func select_outfit(id: String) -> bool:
	var next := select_candidate(data,id)
	return not next.is_empty() and commit(next)

func _read_slot(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"state": "missing"}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		return {"state": "bad"}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return {"state": "bad"}
	var value: Variant = parser.data
	if not value is Dictionary:
		return {"state": "bad"}
	if not _whole(value.get("version"), MAX_COUNTER) or not _whole(value.get("generation"), MAX_COUNTER):
		return {"state": "bad"}
	var version := int(value["version"])
	var gen := int(value["generation"])
	var payload: Variant = value.get("payload")
	if not payload is String or value.get("checksum") != _checksum(version, gen, payload):
		return {"state": "bad"}
	if version > VERSION:
		return {"state": "future", "generation": gen}
	if version != 1 and version != VERSION:
		return {"state": "bad"}
	if parser.parse(payload) != OK:
		return {"state": "bad"}
	var decoded: Variant = parser.data
	if not _validate_payload(decoded,version):
		return {"state": "bad"}
	return {"state": "valid", "generation": gen, "data": _migrate_v1(decoded) if version==1 else decoded}

func load_progress() -> Dictionary:
	generation = 0
	active_slot = -1
	read_only = false
	recovery = ""
	data = defaults()
	var bad := false
	for slot in range(2):
		var record := _read_slot(_path(slot))
		match String(record["state"]):
			"future":
				read_only = true
			"bad":
				bad = true
			"valid":
				var gen := int(record["generation"])
				if active_slot < 0 or gen > generation:
					active_slot = slot
					generation = gen
					data = record["data"].duplicate(true)
	if read_only:
		recovery = "newer_save"
	elif bad:
		recovery = "backup_recovered" if active_slot >= 0 else "both_unreadable"
		# Don't silently erase both damaged copies.
		read_only = active_slot < 0
	return data.duplicate(true)

func commit(next: Dictionary) -> bool:
	if read_only or not _validate_payload(next) or generation >= MAX_COUNTER:
		return false
	var slot := 0 if active_slot < 0 else 1 - active_slot
	var path := _path(slot)
	var staging := path + ".tmp"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory)) != OK:
		return false
	var file := FileAccess.open(staging, FileAccess.WRITE)
	if file == null:
		return false
	var next_gen := generation + 1
	var payload := JSON.stringify(next)
	var envelope := {"version": VERSION, "generation": next_gen, "payload": payload, "checksum": _checksum(VERSION, next_gen, payload)}
	file.store_string(JSON.stringify(envelope))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		return false
	var verified := _read_slot(staging)
	if verified.get("state") != "valid" or int(verified["generation"]) != next_gen:
		return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(staging), ProjectSettings.globalize_path(path)) != OK:
		return false
	# Read back the exact committed record before updating active generation.
	var final := _read_slot(path)
	if final.get("state") != "valid" or int(final["generation"]) != next_gen:
		return false
	generation = next_gen
	active_slot = slot
	data = next.duplicate(true)
	return true

func record_finished_run(score: int, distance: int, coins: int, settings: Dictionary = {}) -> bool:
	var next := data.duplicate(true)
	for field in ["music", "effects"]:
		if settings.get(field) is bool:
			next[field] = settings[field]
	next["best_score"] = maxi(int(data["best_score"]), clampi(score, 0, MAX_COUNTER))
	next["best_distance_m"] = maxi(int(data["best_distance_m"]), clampi(distance, 0, MAX_COUNTER))
	next["runs"] = mini(MAX_COUNTER, int(data["runs"]) + 1)
	next["coins_total"] = mini(MAX_COUNTER, int(data["coins_total"]) + clampi(coins, 0, MAX_COUNTER))
	next["coins_wallet"] = mini(int(next["coins_total"]), int(data["coins_wallet"]) + clampi(coins, 0, MAX_COUNTER))
	return commit(next)
