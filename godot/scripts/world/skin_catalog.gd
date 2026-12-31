extends RefCounted
const _CATALOG = [
	preload("res://assets/skins/classic.tres"),
	preload("res://assets/skins/metro.tres"),
	preload("res://assets/skins/monsoon.tres"),
	preload("res://assets/skins/sunset.tres")
]
static func skin(id: String) -> Resource:
	for s in _CATALOG:
		if s.skin_id==id:
			return s
	return null
static func ids() -> Array[String]:
	var out:Array[String]=[]
	for s in _CATALOG:
		out.append(s.skin_id)
	return out
static func model(id: String) -> PackedScene:
	var s:=skin(id)
	return s.mesh_scene as PackedScene if s!=null else null
static func material_role(_id:String) -> String:
	return "hero" # same identity/skin/hair atlas; garment material selects variants
static func rows() -> Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for s in _CATALOG:
		out.append({"id":s.skin_id,"name":s.display_name,"desc":s.description,"color":s.accent_color,"cost":s.unlock_cost,"token_cost":s.token_cost,"portrait":s.portrait_icon})
	return out
