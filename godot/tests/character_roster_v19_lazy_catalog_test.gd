extends SceneTree
const Roster=preload("res://scripts/world/character_roster_v19.gd")
const Store=preload("res://scripts/save/progress_store.gd")
const Catalog=preload("res://scripts/world/skin_catalog.gd")
var checks:=0
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		push_error(why)
		quit(1)
		assert(ok,why)
func _initialize()->void:
	# Metadata-only unit test. Simulate readiness IN MEMORY for the policy
	# path; no placeholder .tres files, no manifest, no actual activation.
	var before_checked:=Roster._ready_checked
	var before_ready:=Roster._ready
	Roster._ready_checked=true
	Roster._ready=true
	Catalog.clear_cache()
	check(Catalog.resource_paths().is_empty(),"no 32 scene dependencies in boot queue")
	check(Catalog.ids().size()==32,"all runners exposed")
	check(Catalog.ids("owner").size()==6,"all six NPCs eligible")
	var owners:Dictionary={}
	for id in Catalog.ids():
		var meta=Catalog.skin(id)
		check(meta!=null and meta.mesh_scene==null,"metadata does not retain a PackedScene")
		check(meta.token_cost==0 and meta.unlock_cost==Roster.price(id),"coin only metadata")
		check(meta.character_id==id,"identity preserved")
		check(Catalog.valid_pair(id,Catalog.story_owner(id)),"never self chase")
		owners[Catalog.story_owner(id)]=true
	check(owners.size()==6,"all six chasers represented in deterministic pairs")
	for box in range(1,201):
		check(Store.reward_for(123456,box).kind!="skin_tokens","no unusable new token rewards")
	Catalog.clear_cache()
	Roster._ready_checked=before_checked
	Roster._ready=before_ready
	print("V19_LAZY_METADATA_OK checks=",checks)
	quit(0)
