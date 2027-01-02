extends SceneTree
const Chapters=preload("res://scripts/world/rail_chapter_catalog.gd")
const World=preload("res://scripts/world/rail_chapter_runtime.gd")
const Extras=preload("res://scripts/world/rail_route_extras.gd")
var checks:=0
func chk(ok:bool,why:String)->void:
	checks+=1
	if not ok:push_error(why);quit(1);assert(ok,why)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var parent:=Node3D.new();root.add_child(parent)
	var chunks:Array[Node3D]=[]
	for i in range(13):
		var chunk:=Node3D.new();chunk.position.z=-20.0*float(12-i);parent.add_child(chunk);chunks.append(chunk)
	var world:=World.new();world.configure(chunks)
	var extras:=Extras.new();extras.configure(parent,chunks)
	for id in Chapters.available_ids():
		chk(world.prepare(id),"mount world "+id)
		chk(world.selected_id==id and world.count()==4,"complete visual module set "+id)
		chk(extras.prepare(id),"mount regional props and train "+id)
		chk(extras.logical_length_m>0.0,"ordered rolling consist "+id)
		var num_loads:=extras.loads
		var num_world_loads:=world.load_count
		for step in range(240):extras.update(1.0/60.0,22.0)
		chk(extras.active_car_count<=8,"bounded decorative consist "+id)
		chk(extras.loads==num_loads and world.load_count==num_world_loads,"no new asset loads during movement "+id)
		chk(not world.prepare(id,true) and not extras.prepare(id,true),"no mid-run change "+id)
	world.shutdown();extras._dispose();parent.free()
	print("V20_ALL_ROUTES_OK checks=",checks)
	quit(0)
