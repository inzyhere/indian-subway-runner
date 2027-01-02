extends RefCounted
const PlayerSelection=preload("res://scripts/save/player_selection.gd")
const SkinData=preload("res://scripts/world/character_skin_data.gd")
const RosterV19=preload("res://scripts/world/character_roster_v19.gd")
const LEGACY_IDS:Array[String]=["classic","metro","monsoon","sunset"]
const _IDS:Array[String]=["classic","metro","monsoon","sunset","aarav","meera","anaya","kabir","kavya","rohan"]
const _NAMES:Dictionary={"classic":"Inzy · Classic","metro":"Metro blue","monsoon":"Monsoon green","sunset":"Sunset stripes","aarav":"Aarav","meera":"Meera","anaya":"Anaya","kabir":"Kabir","kavya":"Kavya","rohan":"Rohan"}
const _COSTS:Dictionary={"classic":0,"metro":100,"monsoon":250,"sunset":500,"kabir":800,"kavya":1200}
static var _catalog:Dictionary={}
static func active_ids()->Array[String]:
	return RosterV19.IDS.duplicate() if RosterV19.verified_ready() else _IDS.duplicate()

## Resource paths only; never loads a mesh on the caller's thread.
## Startup and the catalog share one source of truth.
static func resource_paths() -> Array[String]:
	var out:Array[String]=[]
	if RosterV19.verified_ready():
		# Do not retain 32 meshes through startup. Selected actors load under the loading overlay.
		return out
	for id in active_ids():
		out.append("res://assets/skins/%s.tres"%id)
	return out

## Lazy resource access deliberately avoids a missing .glb causing a script
## preload parse failure. Metadata remains known even if a model is damaged.
static func skin(id: String) -> Resource:
	if not active_ids().has(id):
		return null
	if _catalog.has(id):
		return _catalog[id]
	if RosterV19.verified_ready():
		var row:Dictionary=RosterV19.METADATA[id]
		var meta=SkinData.new()
		meta.skin_id=id
		meta.display_name=String(row.name)
		meta.description=String(row.description)
		meta.character_id=id
		meta.roles=PackedStringArray(["runner","owner"]) if RosterV19.CHASERS.has(id) else PackedStringArray(["runner"])
		meta.rig_profile=id+"_independent_v19"
		meta.material_role=id
		meta.voice_bank=String(row.voice_bank)
		meta.unlock_cost=RosterV19.price(id)
		meta.token_cost=0
		meta.is_unlocked=RosterV19.FREE.has(id)
		meta.accent_color=Color(String(row.color))
		meta.portrait_icon=load(RosterV19.portrait_path(id)) as Texture2D
		_catalog[id]=meta
		return meta
	var path:=RosterV19.model_path(id) if RosterV19.verified_ready() else "res://assets/skins/"+id+".tres"
	var s:Resource=load(path) as Resource if ResourceLoader.exists(path) else null
	if s==null or not s.get_script()==SkinData or s.skin_id!=id:
		if RosterV19.verified_ready():return null
		s=SkinData.new()
		s.skin_id=id
		s.display_name=String(_NAMES[id])
		s.description="Character asset unavailable"
		s.character_id="inzy" if LEGACY_IDS.has(id) else id
		s.roles=PackedStringArray(["runner"]) if LEGACY_IDS.has(id) else (PackedStringArray(["owner"]) if id=="rohan" else PackedStringArray(["runner","owner"]))
		s.rig_profile="inzy_native_indian_v17" if LEGACY_IDS.has(id) else ("rohan_rocketbox_v1" if id=="rohan" else id+"_native_indian_v17")
		s.material_role="hero" if LEGACY_IDS.has(id) else ("rocketbox" if id=="rohan" else id)
		s.voice_bank="adult_female" if id in ["meera","anaya","kavya"] else "adult_male"
		s.unlock_cost=int(_COSTS.get(id,0))
		s.token_cost=1 if s.unlock_cost>0 else 0
		s.is_unlocked=s.unlock_cost==0
		push_warning("SkinCatalog: missing or invalid metadata "+id)
	if RosterV19.verified_ready():
		# Store policy is derived from the immutable approved roster rather
		# than data authored by any individual character asset.
		s.unlock_cost=RosterV19.price(id)
		s.token_cost=0
		s.is_unlocked=RosterV19.FREE.has(id)
		s.display_name=String(RosterV19.NAMES[id])
		s.character_id=id
		s.roles=PackedStringArray(["runner","owner"]) if RosterV19.CHASERS.has(id) else PackedStringArray(["runner"])
	_catalog[id]=s
	return s

static func ids(role:String="runner") -> Array[String]:
	var out:Array[String]=[]
	for id in active_ids():
		var s:=skin(id)
		if role=="all" or s.roles.has(role):
			out.append(id)
	return out
static func eligible(id:String,role:String)->bool:
	var s:=skin(id)
	return s!=null and s.roles.has(role)
static func valid_pair(runner:String,owner:String)->bool:
	if not eligible(runner,"runner") or not eligible(owner,"owner"):
		return false
	return skin(runner).character_id!=skin(owner).character_id
## The story owner is independent of world and race seeds. Roster previews
## may still use other valid actors, but never randomly swap the live chaser.
static func story_owner(runner:String)->String:
	if RosterV19.verified_ready():
		var owner_id:=RosterV19.owner_for(runner)
		return owner_id if valid_pair(runner,owner_id) else ""
	return "rohan" if valid_pair(runner,"rohan") else ""

static func model(id: String, near:bool=false) -> PackedScene:
	if RosterV19.verified_ready():
		if not RosterV19.has(id):return null
		# Do not keep the model-bearing resource in metadata cache.
		var path:=RosterV19.scene_path(id,near)
		return load(path) as PackedScene if ResourceLoader.exists(path) else null
	var s:=skin(id)
	return s.mesh_scene as PackedScene if s!=null else null
static func material_role(id:String) -> String:
	var s:=skin(id)
	return s.material_role if s!=null else "hero"
static func rows(role:String="runner") -> Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for id in active_ids():
		var s:=skin(id)
		if role!="all" and not s.roles.has(role):
			continue
		out.append({"id":s.skin_id,"name":s.display_name,"desc":s.description,"color":s.accent_color,"cost":s.unlock_cost,"token_cost":s.token_cost,"portrait":s.portrait_icon,"character_id":s.character_id,"selected_character_id":PlayerSelection.identity(id) if s.roles.has("runner") else "","gender":"Female" if s.voice_bank=="adult_female" else "Male","roles":s.roles,"rig_profile":s.rig_profile,"voice_bank":s.voice_bank,"is_unlocked":s.is_unlocked,"appearance":s.appearance})
	return out

static func clear_cache()->void:
	_catalog.clear()
