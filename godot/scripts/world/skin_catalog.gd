extends RefCounted
const PlayerSelection=preload("res://scripts/save/player_selection.gd")
const SkinData=preload("res://scripts/world/character_skin_data.gd")
const LEGACY_IDS:Array[String]=["classic","metro","monsoon","sunset"]
const _IDS:Array[String]=["classic","metro","monsoon","sunset","aarav","meera","anaya","kabir","kavya","rohan"]
const _NAMES:Dictionary={"classic":"Inzy · Classic","metro":"Metro blue","monsoon":"Monsoon green","sunset":"Sunset stripes","aarav":"Aarav","meera":"Meera","anaya":"Anaya","kabir":"Kabir","kavya":"Kavya","rohan":"Rohan"}
const _COSTS:Dictionary={"classic":0,"metro":100,"monsoon":250,"sunset":500,"kabir":800,"kavya":1200}
static var _catalog:Dictionary={}

## Lazy resource access deliberately avoids a missing .glb causing a script
## preload parse failure. Metadata remains known even if a model is damaged.
static func skin(id: String) -> Resource:
	if not _IDS.has(id):
		return null
	if _catalog.has(id):
		return _catalog[id]
	var path:="res://assets/skins/"+id+".tres"
	var s:Resource=load(path) as Resource if ResourceLoader.exists(path) else null
	if s==null or not s.get_script()==SkinData or s.skin_id!=id:
		s=SkinData.new()
		s.skin_id=id
		s.display_name=String(_NAMES[id])
		s.description="Character asset unavailable"
		s.character_id="inzy" if LEGACY_IDS.has(id) else id
		s.roles=PackedStringArray(["runner"]) if LEGACY_IDS.has(id) else (PackedStringArray(["owner"]) if id=="rohan" else PackedStringArray(["runner","owner"]))
		s.rig_profile="inzy_v1" if LEGACY_IDS.has(id) else id+"_v1"
		s.material_role="hero" if LEGACY_IDS.has(id) else ("tc" if id=="rohan" else id)
		s.voice_bank="adult_female" if id in ["meera","anaya","kavya"] else "adult_male"
		s.unlock_cost=int(_COSTS.get(id,0))
		s.token_cost=1 if s.unlock_cost>0 else 0
		s.is_unlocked=s.unlock_cost==0
		push_warning("SkinCatalog: missing or invalid metadata "+id)
	_catalog[id]=s
	return s

static func ids(role:String="runner") -> Array[String]:
	var out:Array[String]=[]
	for id in _IDS:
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
static func model(id: String) -> PackedScene:
	var s:=skin(id)
	return s.mesh_scene as PackedScene if s!=null else null
static func material_role(id:String) -> String:
	var s:=skin(id)
	return s.material_role if s!=null else "hero"
static func rows(role:String="runner") -> Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for id in _IDS:
		var s:=skin(id)
		if role!="all" and not s.roles.has(role):
			continue
		out.append({"id":s.skin_id,"name":s.display_name,"desc":s.description,"color":s.accent_color,"cost":s.unlock_cost,"token_cost":s.token_cost,"portrait":s.portrait_icon,"character_id":s.character_id,"selected_character_id":PlayerSelection.identity(id) if s.roles.has("runner") else "","gender":"Female" if s.voice_bank=="adult_female" else "Male","roles":s.roles,"rig_profile":s.rig_profile,"voice_bank":s.voice_bank,"is_unlocked":s.is_unlocked,"appearance":s.appearance})
	return out

static func clear_cache()->void:
	_catalog.clear()
