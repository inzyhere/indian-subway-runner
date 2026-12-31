extends RefCounted
## Stable public identity is separate from legacy outfit and entitlement IDs.
## The existing checksummed progress journal remains authoritative for owned
## outfits and selected outfit. A ConfigFile mirror is atomically refreshed
## at boot and run entry, so a stale/corrupt mirror cannot undo a purchase.
const DEFAULT_CHARACTER := "male_01"
const DEFAULT_OUTFIT := "classic"
const AUDIO_DEFAULTS:Dictionary={"music":true,"effects":true,"voices":true,"music_volume":100,"effects_volume":100,"voice_volume":100}
const CHARACTER_BY_OUTFIT := {"classic":"male_01","metro":"male_01","monsoon":"male_01","sunset":"male_01","aarav":"male_02","kabir":"male_03","meera":"female_01","anaya":"female_02","kavya":"female_03"}

static func identity(outfit:String)->String:
	return String(CHARACTER_BY_OUTFIT.get(outfit,DEFAULT_CHARACTER))

static func valid_outfit(outfit:String,owned:Array)->bool:
	return CHARACTER_BY_OUTFIT.has(outfit) and owned.has(outfit)

static func resolve(data:Dictionary, directory:String, writable:bool=true)->String:
	var owned:Array=data.get("owned_outfits",[DEFAULT_OUTFIT])
	var saved:=String(data.get("selected_outfit",DEFAULT_OUTFIT))
	if not valid_outfit(saved,owned): saved=DEFAULT_OUTFIT
	var stable:=identity(saved)
	var path:=directory.path_join("settings.cfg")
	var cfg:=ConfigFile.new()
	var err:=cfg.load(path)
	# Both fields must agree with the journal. Keep unrelated ConfigFile
	# sections untouched, including any audio preferences written elsewhere.
	var matches:bool=err==OK and cfg.get_value("player","selected_character_id","")==stable and cfg.get_value("player","selected_outfit","")==saved
	for key in AUDIO_DEFAULTS:
		matches=matches and cfg.get_value("audio",key,"__missing__")==data.get(key,AUDIO_DEFAULTS[key])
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
		if verified.load(temp)==OK and verified.get_value("player","selected_character_id","")==stable and verified.get_value("player","selected_outfit","")==saved:
			DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))
	return saved
