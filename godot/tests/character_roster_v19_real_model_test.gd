extends SceneTree
# Actual separately authored imported GLB, no mock geometry. Test runs on
# staged assets even while release manifest is absent.
const Roster=preload("res://scripts/world/character_roster_v19.gd")
const Catalog=preload("res://scripts/world/skin_catalog.gd")
const Manager=preload("res://scripts/world/skin_manager.gd")
var checks:=0
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		push_error(why)
		quit(1)
		assert(ok,why)
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var ids:Array[String]=[]
	for id in Roster.IDS:
		if ResourceLoader.exists(Roster.scene_path(id)) and ResourceLoader.exists(Roster.scene_path(id,true)):ids.append(id)
	check(not ids.is_empty(),"at least one real model staged")
	var before_checked:=Roster._ready_checked
	var before_ready:=Roster._ready
	Roster._ready_checked=true
	Roster._ready=true
	Catalog.clear_cache()
	var parents:=Node3D.new()
	root.add_child(parents)
	var m:=Manager.new()
	var only:Array[String]=[ids[0]]
	check(m.prewarm(parents,1.0,"runner",{},only),"first staged actor loads")
	check(m._actors.size()==1,"one runner instance")
	check(m.activate(ids[0])!=null,"first actor activates")
	for id in ids:
		for near in [false,true]:
			var p:=Catalog.model(id,near)
			check(p!=null,id+" real variant loads")
			var actor:=p.instantiate() as Node3D
			check(actor!=null,id+" scene")
			parents.add_child(actor)
			var rig:=actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
			check(rig.get_bone_count()==56,id+" 56 bones")
			var anim:=Manager.animator(actor)
			for clip in Manager.CLIPS:check(anim.has_animation(clip),id+" clip "+String(clip))
			var tris:=0
			for mesh in actor.find_children("*","MeshInstance3D",true,false):
				var a:=mesh as MeshInstance3D
				for i in range(a.mesh.get_surface_count()):
					var ar:Array=a.mesh.surface_get_arrays(i)
					tris+=ar[Mesh.ARRAY_INDEX].size()/3
					var mat:=a.mesh.surface_get_material(i) as StandardMaterial3D
					check(mat!=null and mat.albedo_texture!=null and mat.normal_enabled and mat.ao_enabled,id+" real PBR maps")
			check(tris>0 and (near or tris<=8000),id+" actual mesh triangle cap")
			actor.free()
		if id==ids[0]:continue
		check(m.ensure_actor(id),id+" menu loads")
		check(m.activate(id)!=null,id+" activates")
		for other in m._actors.keys():
			if other!=id:check(m.discard(other),"discard prior rig")
		check(m._actors.size()==1,"bounded runner cache")
	m.set_running(true)
	check(not m.ensure_actor(ids[0]),"runtime resource load forbidden")
	parents.free()
	Catalog.clear_cache()
	Roster._ready_checked=before_checked
	Roster._ready=before_ready
	print("V19_REAL_MODELS_OK staged=",ids.size()," checks=",checks)
	quit(0)
