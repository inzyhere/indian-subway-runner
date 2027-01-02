extends SceneTree
const Chapters=preload("res://scripts/world/rail_chapter_catalog.gd")
const Coach=preload("res://scripts/world/arcade_coach.gd")
const Extras=preload("res://scripts/world/rail_route_extras.gd")
const Bank=preload("res://scripts/audio/rail_voice_bank.gd")
var checks:=0
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:push_error(why);quit(1);assert(ok,why)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	check(Chapters.enabled(),"verified route manifest active")
	check(Chapters.available_ids().filter(func(id):return int(id)<=32).size()==32,"all 32 real route chapter scenes imported")
	for id in Chapters.available_ids().filter(func(id):return int(id)<=32):
		for path in [Chapters.scene_path(id),"res://assets/models/v20/world/world_route_%s_scenery.glb"%id]:
			var scene:=load(path) as PackedScene
			check(scene!=null,"real world route asset "+path)
			var node=scene.instantiate() as Node3D
			root.add_child(node)
			var meshes:=node.find_children("*","MeshInstance3D",true,false)
			check(not meshes.is_empty(),"no empty world placeholder")
			for m in meshes:
				var a:MeshInstance3D=m
				check(a.mesh!=null,"real mesh")
			check(node.find_children("*","CollisionObject3D",true,false).is_empty(),"world module never collides")
			node.free()
	var x=Extras.new();x.read_data()
	check(x._catalog.keys().filter(func(id):return not String(id).begins_with("v21_")).size()==120,"120 actual original props registered")
	check(x._recipes.keys().filter(func(id):return int(id)<=32).size()==32,"32 authored recipes")
	var seen:Dictionary={}
	var animal_count:=0
	for route in x._recipes.keys().filter(func(id):return int(id)<=32):
		var row:Dictionary=x._recipes[route]
		for key in ["station","vegetation","ground","road","wildlife"]:
			for id in row[key]:seen[id]=true
		for variant in row.variants:
			check(variant.units.size()==variant.logical_count,"logical consist has complete ordered roster")
			for unit in variant.units:seen[unit.asset_id]=true
	check(seen.size()==120,"all 120 assets reachable from chapter recipes")
	for id in seen:
		check(x._catalog.has(id) and ResourceLoader.exists(Extras.ROOT+id+".glb"),"actual imported decorative asset "+id)
		var scene:=load(Extras.ROOT+id+".glb") as PackedScene
		var node:=scene.instantiate() as Node3D
		root.add_child(node)
		check(not node.find_children("*","MeshInstance3D",true,false).is_empty(),"no empty asset "+id)
		if String(x._catalog[id].category)=="wildlife":
			animal_count+=1
			var animators=node.find_children("*","AnimationPlayer",true,false)
			check(not animators.is_empty(),"actual authored wildlife animation "+id)
			var clip=String(x._catalog[id].refinement.animation)
			check((animators[0] as AnimationPlayer).has_animation(clip),"expected wildlife clip "+id)
			x._decorative(node)
			check((animators[0] as AnimationPlayer).current_animation==clip,"runtime wildlife loop "+id)
		node.free()
	check(animal_count==11,"all 11 wildlife rigs exercised")
	var bank=Bank.new()
	bank.prepare()
	check(bank._entries.keys().filter(func(id):return not String(id).begins_with("X")).size()==173,"all 45 PDF +128 identity cue scripts")
	check(bank.cue("V35").is_empty(),"Mizo HOLD is not uttered")
	check(bank.approved_audio(bank.cue("V01"))==null,"blocked voice never pretended recorded")
	print("V20_ASSET_CONTRACT_OK checks=",checks)
	quit(0)
