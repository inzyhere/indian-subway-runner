extends RefCounted
## Stable public identity is separate from legacy outfit and entitlement IDs.
## The existing checksummed progress journal remains authoritative for owned
## outfits and selected outfit. A ConfigFile mirror is atomically refreshed
## at boot and run entry, so a stale/corrupt mirror cannot undo a purchase.
const RosterV19=preload("res://scripts/world/character_roster_v19.gd")
const DEFAULT_CHARACTER := "male_01"
const DEFAULT_OUTFIT := "classic"
const AUDIO_DEFAULTS:Dictionary={"music":true,"effects":true,"voices":true,"music_volume":100,"effects_volume":100,"voice_volume":100}
const PRIMARY_OUTFIT_BY_CHARACTER := {"male_01":"classic","male_02":"aarav","male_03":"kabir","female_01":"meera","female_02":"anaya","female_03":"kavya"}
const CHARACTER_BY_OUTFIT := {"classic":"male_01","metro":"male_01","monsoon":"male_01","sunset":"male_01","aarav":"male_02","kabir":"male_03","meera":"female_01","anaya":"female_02","kavya":"female_03"}

static func default_outfit()->String:
	return "r01" if RosterV19.verified_ready() else DEFAULT_OUTFIT

static func identity(outfit:String)->String:
	if RosterV19.verified_ready() and RosterV19.has(outfit):return outfit
	return String(CHARACTER_BY_OUTFIT.get(outfit,DEFAULT_CHARACTER))

static func valid_outfit(outfit:String,owned:Array)->bool:
	return (RosterV19.has(outfit) if RosterV19.verified_ready() else CHARACTER_BY_OUTFIT.has(outfit)) and owned.has(outfit)

## A preferences-only recovery is allowed only when the caller has established
## that both progress slots are missing. Never grants locked outfits or overwrites
## committed journal selections. An older identity-only ConfigFile is supported.
static func recover_missing_journal(directory:String,owned:Array)->String:
	var cfg:=ConfigFile.new()
	if RosterV19.verified_ready():
		if cfg.load(directory.path_join("settings.cfg"))==OK:
			var v:Variant=cfg.get_value("player","selected_outfit","r01")
			if v is String and valid_outfit(v,owned):return v
		return "r01"
	if cfg.load(directory.path_join("settings.cfg"))!=OK:
		return DEFAULT_OUTFIT
	var stable:Variant=cfg.get_value("player","selected_character_id",DEFAULT_CHARACTER)
	if not stable is String or not PRIMARY_OUTFIT_BY_CHARACTER.has(stable):
		return DEFAULT_OUTFIT
	var saved:Variant=cfg.get_value("player","selected_outfit","")
	if saved is String and valid_outfit(saved,owned) and identity(saved)==stable:
		return saved
	var canonical:=String(PRIMARY_OUTFIT_BY_CHARACTER[stable])
	return canonical if valid_outfit(canonical,owned) else DEFAULT_OUTFIT

static func _typed_equal(actual:Variant,expected:Variant)->bool:
	# ConfigFile is user-editable. Variant operators reject some mixed
	# types (e.g. Array == String), so validate the type before comparing.
	return typeof(actual)==typeof(expected) and actual==expected

static func resolve(data:Dictionary, directory:String, writable:bool=true)->String:
	var owned:Array=data.get("owned_outfits",[default_outfit()])
	var saved:=String(data.get("selected_outfit",default_outfit()))
	if not valid_outfit(saved,owned): saved=default_outfit()
	var stable:=identity(saved)
	var path:=directory.path_join("settings.cfg")
	var cfg:=ConfigFile.new()
	var err:=cfg.load(path)
	# Both fields must agree with the journal. Keep unrelated ConfigFile
	# sections untouched, including any audio preferences written elsewhere.
	var matches:bool=err==OK and _typed_equal(cfg.get_value("player","selected_character_id",""),stable) and _typed_equal(cfg.get_value("player","selected_outfit",""),saved)
	for key in AUDIO_DEFAULTS:
		matches=matches and _typed_equal(cfg.get_value("audio",key,"__missing__"),data.get(key,AUDIO_DEFAULTS[key]))
	if matches:
		return saved
	if not writable:
		return saved
	cfg.set_value("player","selected_character_id",stable)
	cfg.set_value("player","selected_outfit",saved)
	for key in AUDIO_DEFAULTS:
		cfg.set_value("audio",key,data.get(key,AUDIO_DEFAULTS[key]))
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))!=OK:
		return saved
	var temp:=path+".player.tmp"
	if cfg.save(temp)==OK:
		var verified:=ConfigFile.new()
		if verified.load(temp)==OK and _typed_equal(verified.get_value("player","selected_character_id",""),stable) and _typed_equal(verified.get_value("player","selected_outfit",""),saved):
			DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))
	return saved
