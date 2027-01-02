extends SceneTree
## Authoring/QA export of actual runtime meshes, never used inside the game.
const Art=preload("res://scripts/world/powerup_art.gd")
const Catalog=preload("res://scripts/world/gear_catalog.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var destination:="user://original_gear_witness.glb"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gear-export="):destination=a.trim_prefix("--gear-export=")
	var group:=Node3D.new();group.name="Original_Hover_Deck_Collection";root.add_child(group)
	for f in range(Catalog.FAMILY_NAMES.size()):
		var id:=Catalog.id_at(f*13+f%13)
		var mesh:=MeshInstance3D.new();mesh.name=String(Catalog.row(id).name).replace(" · ","_");mesh.mesh=Art.board_mesh(id)
		mesh.position=Vector3(float(f%4)*1.76,0,float(f/4)*2.2)
		group.add_child(mesh)
	var props:=Node3D.new();props.name="Original_Powerups";group.add_child(props)
	var kinds:Array[String]=["magnet","jet","shield","boost","gift","exhaust"]
	for i in range(kinds.size()):
		var mesh:=Art.make(kinds[i],kinds[i]);mesh.position=Vector3(float(i%3)*1.85,.6,10.25+float(i/3)*1.6)
		props.add_child(mesh)
	var doc:=GLTFDocument.new();var state:=GLTFState.new()
	var imported:=doc.append_from_scene(group,state);assert(imported==OK)
	var saved:=doc.write_to_filesystem(state,destination);assert(saved==OK)
	group.free();Art.clear_cache()
	print("GEAR_ART_WITNESS EXPORTED ",destination," 16 forms + 6 equipped/pickup meshes")
	quit(0)
