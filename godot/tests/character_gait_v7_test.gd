extends SceneTree
## v7 character geometry and animation sample verification, against actual GLB imports.
const Catalog=preload("res://scripts/world/skin_catalog.gd")
const Skins=preload("res://scripts/world/skin_manager.gd")
const FacialMotion=preload("res://scripts/world/character_facial_motion.gd")
var failures:=0
func _initialize()->void:
	# V22Legacy exercises the former catalog on the supported migration path.
	# The V19 and map integration suites load the shipped manifest separately.
	var legacy_roster=preload("res://scripts/world/character_roster_v19.gd")
	legacy_roster._ready_checked=true
	legacy_roster._ready=false
	var legacy_map=preload("res://scripts/world/rail_chapter_catalog.gd")
	legacy_map._checked=true
	legacy_map._enabled=false
	call_deferred("_run")
func require(ok:bool,msg:String)->void:
	if not ok:
		failures+=1
		printerr("CHARACTER_V7_FAIL ",msg)
func _run()->void:
	var world:=Node3D.new()
	root.add_child(world)
	for id in Catalog.ids("all"):
		var actor:=Catalog.model(id).instantiate() as Node3D
		world.add_child(actor)
		var rig:=actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var anim:=Skins.animator(actor)
		var left:=rig.find_bone("Sole.L")
		var right:=rig.find_bone("Sole.R")
		var facial_mesh:MeshInstance3D
		var skin_tris:=0
		var eye_tris:=0
		for node in actor.find_children("*","MeshInstance3D",true,false):
			var mi:=node as MeshInstance3D
			if mi.find_blend_shape_by_name(&"Blink")>=0:
				facial_mesh=mi
				for surface in range(mi.mesh.get_surface_count()):
					var arrays:=mi.mesh.surface_get_arrays(surface)
					var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
					skin_tris+=indices.size()/3
			if "low-poly" in String(mi.name).to_lower() or "low_poly" in String(mi.name).to_lower():
				for surface in range(mi.mesh.get_surface_count()):
					var arrays:=mi.mesh.surface_get_arrays(surface)
					eye_tris+=(arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size()/3
		require(facial_mesh!=null and skin_tris>=6400,"real visible skin topology restored "+id)
		require(eye_tris>=700,"real higher detail eye spheres "+id+" count "+str(eye_tris))
		var face:=FacialMotion.new()
		actor.add_child(face)
		require(face.configure(actor,anim,id),"three actual facial units loaded "+id)
		if facial_mesh!=null:
			var bm:=facial_mesh.mesh as ArrayMesh
			for shape_name in [&"Blink",&"Concern",&"Relief"]:
				var index:=facial_mesh.find_blend_shape_by_name(shape_name)
				require(index>=0,"original facial shape "+String(shape_name)+" "+id)
				# Changing the actual blend value exercises the runtime interface.
				if index>=0:
					var arrays:=bm.surface_get_arrays(0)
					var shapes:=bm.surface_get_blend_shape_arrays(0)
					var moved:=0
					if index<shapes.size():
						var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
						var target:PackedVector3Array=shapes[index][Mesh.ARRAY_VERTEX]
						for i in range(mini(vertices.size(),target.size())):
							if vertices[i].distance_to(target[i])>.00001:
								moved+=1
						require(moved>=75,"actual sculpted facial target "+String(shape_name)+" "+id)
					facial_mesh.set_blend_shape_value(index,0.35)
					require(absf(facial_mesh.get_blend_shape_value(index)-.35)<.001,"face shape applied "+id)
					facial_mesh.set_blend_shape_value(index,0.0)
		var flight:=0
		var contact_left:=0
		var contact_right:=0
		var low:=INF
		var high:=-INF
		var clip:=anim.get_animation(&"run")
		anim.play(&"run",0.0);anim.pause()
		for sample in range(96):
			var phase:=float(sample)/96.0
			anim.seek(phase*clip.length,true)
			var l:float=(rig.global_transform*rig.get_bone_global_pose(left).origin).y
			var r:float=(rig.global_transform*rig.get_bone_global_pose(right).origin).y
			low=minf(low,minf(l,r));high=maxf(high,minf(l,r))
			if l>.02 and r>.02:flight+=1
			if l<.02 and l<r:contact_left+=1
			if r<.02 and r<l:contact_right+=1
		require(flight>=10,"real airborne pose interval "+id+" flight="+str(flight))
		require(contact_left>=15 and contact_right>=15,"both alternating contact phases "+id)
		require(low>=-.025 and high<.14,"bounded vertical sole motion without penetration "+id+" range="+str(low)+".."+str(high))
		print("CHARACTER_V7 ",id," skin=",skin_tris," eyes=",eye_tris," flight=",flight," left=",contact_left," right=",contact_right," sole_range=",Vector2(low,high))
		actor.free()
	world.queue_free()
	await process_frame
	print("CHARACTER_V7_PASS" if failures==0 else "CHARACTER_V7_FAILED", " failures=",failures)
	quit(0 if failures==0 else 1)
