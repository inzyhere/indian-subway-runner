extends SceneTree
const Catalog=preload("res://scripts/world/skin_catalog.gd")
const Skins=preload("res://scripts/world/skin_manager.gd")
const Finish=preload("res://scripts/world/character_finish.gd")
const StoryMotion=preload("res://scripts/world/story_actor_motion.gd")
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
		printerr("STORY_ROSTER_FAIL ",msg)
func _rig(actor:Node3D)->Skeleton3D:
	var matches:=actor.find_children("*","Skeleton3D",true,false)
	return matches[0] as Skeleton3D if not matches.is_empty() else null
func _run()->void:
	require(Catalog.ids("runner").size()==9 and Catalog.ids("owner").size()==6 and Catalog.ids("all").size()==10,"launch roster sizes")
	for id in Catalog.LEGACY_IDS:
		require(Catalog.eligible(id,"runner") and not Catalog.eligible(id,"owner"),"legacy outfit role preserved "+id)
	require(not Catalog.eligible("rohan","runner") and Catalog.eligible("rohan","owner"),"rohan owner-only")
	require(Catalog.valid_pair("classic","rohan") and not Catalog.valid_pair("meera","meera") and not Catalog.valid_pair("rohan","meera"),"independent actor role validity")
	var playable_identities:Dictionary={}
	for id in Catalog.ids("runner"):
		playable_identities[Catalog.skin(id).character_id]=true
	require(playable_identities.size()==6,"six actual playable identities separate from costume IDs")
	for id in ["kabir","kavya"]:
		require(Catalog.eligible(id,"runner") and Catalog.eligible(id,"owner") and not Catalog.valid_pair(id,id),"new role identity cannot pair with self")
	var world:=Node3D.new()
	root.add_child(world)
	var bind_profiles:Dictionary={}
	for id in ["aarav","meera","anaya","kabir","kavya","rohan"]:
		var meta:=Catalog.skin(id)
		if id in ["kabir","kavya"]:
			require(not meta.is_unlocked and meta.unlock_cost==(800 if id=="kabir" else 1200) and meta.token_cost==1,"earned unlock cost "+id)
		else:
			require(meta.is_unlocked and meta.unlock_cost==0 and meta.token_cost==0,"existing free roster base "+id)
		var actor:=Catalog.model(id).instantiate() as Node3D
		world.add_child(actor)
		Finish.apply_outfit(actor,id)
		var rig:=_rig(actor)
		var anim:=Skins.animator(actor)
		require(rig!=null and anim!=null and rig.get_bone_count()==56,"actual rig "+id)
		if rig==null or anim==null:
			continue
		require(rig.find_bone(meta.phone_socket_left)>=0 and rig.find_bone(meta.phone_socket_right)>=0 and rig.find_bone("Sole.L")>=0 and rig.find_bone("Sole.R")>=0 and rig.find_bone("HairTip")>=0,"actual socket and support bones "+id)
		bind_profiles[id]=rig.get_bone_global_rest(rig.find_bone("Wrist.R")).origin
		for clip in (Skins.OWNER_CLIPS if id=="rohan" else Skins.CLIPS):
			require(anim.has_animation(clip),"actual rig-specific motion "+id+" "+String(clip))
		# Test installation creates new authored tracks without editing base clips.
		var old_idle:=anim.get_animation(&"idle")
		var count:=old_idle.get_track_count()
		require(StoryMotion.install(anim,rig,meta.character_id),"story animation install "+id)
		require(anim.get_animation(&"idle")==old_idle and old_idle.get_track_count()==count,"old motion unchanged")
		require(anim.has_animation(&"sprint") and anim.has_animation(&"reaction") and anim.get_animation(&"idle_character").loop_mode==Animation.LOOP_LINEAR,"complete presentation and named sprint/reaction "+id)
		for clip in StoryMotion.CLIPS:
			require(anim.has_animation(clip),"authored local reaction/recovery "+id+" "+String(clip))
			anim.play(clip)
			anim.pause()
			anim.seek(0.0,true)
			var start:=rig.get_bone_pose(rig.find_bone("Body"))
			anim.seek(anim.get_animation(clip).length*.38,true)
			require(not start.is_equal_approx(rig.get_bone_pose(rig.find_bone("Body"))),"real joint variation "+id+" "+String(clip))
		var tris:=0
		var slots:Dictionary={}
		for item in actor.find_children("*","MeshInstance3D",true,false):
			var mi:=item as MeshInstance3D
			for surface in range(mi.mesh.get_surface_count()):
				var arrays:=mi.mesh.surface_get_arrays(surface)
				require(arrays[Mesh.ARRAY_TEX_UV]!=null and arrays[Mesh.ARRAY_TANGENT]!=null and arrays[Mesh.ARRAY_COLOR]!=null,"UV/tangent/color "+id)
				var mat:=mi.get_surface_override_material(surface) as StandardMaterial3D
				require(mat!=null and mat.albedo_texture!=null and mat.normal_enabled and mat.ao_enabled,"actual PBR "+id)
				if mat!=null:
					slots[mat.resource_name]=true
				var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
				var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
				require(weights.size()==verts.size()*4,"four rig weights "+id)
				for j in range(0,weights.size(),4):
					if absf(weights[j]+weights[j+1]+weights[j+2]+weights[j+3]-1)>.025:
						failures+=1
						push_error("unnormalized weights "+id)
						break
				var ind:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
				tris+=ind.size()/3 if not ind.is_empty() else verts.size()/3
		require(slots.size()==3,"three material roles "+id)
		require(tris>=13000 and tris<=14500,"measured triangle tier "+id)
		print("STORY_ACTOR ",id," triangles=",tris," bones=",rig.get_bone_count())
	require(not bind_profiles["meera"].is_equal_approx(bind_profiles["anaya"]) and not bind_profiles["meera"].is_equal_approx(bind_profiles["aarav"]),"distinct actual body rig rest profiles")
	require(not bind_profiles["kabir"].is_equal_approx(bind_profiles["aarav"]) and not bind_profiles["kavya"].is_equal_approx(bind_profiles["meera"]) and not bind_profiles["kavya"].is_equal_approx(bind_profiles["anaya"]),"new genuine body proportions")
	var runners:=Node3D.new()
	var owners:=Node3D.new()
	world.add_child(runners)
	world.add_child(owners)
	var rm:=Skins.new()
	var om:=Skins.new()
	require(rm.prewarm(runners,1.0,"runner") and om.prewarm(owners,1.0,"owner"),"independent role caches prewarmed")
	require(runners.get_child_count()==9 and owners.get_child_count()==6,"finite independent actor pools")
	var runner:=rm.activate("meera")
	var owner:=om.activate("aarav")
	require(runner!=null and owner!=null and runner!=owner and runner.visible and owner.visible,"independent selected actors")
	if runner!=null and owner!=null:
		require(Skins.animator(runner).get_animation_library(&"")!=Skins.animator(owner).get_animation_library(&""),"different bind profiles use independent motion libraries")
		require(Skins.animator(runner).has_animation(&"phone_handoff") and Skins.animator(owner).has_animation(&"owner_recover"),"actual story clips in warmed actors")
	require(rm.activate("rohan")==null and om.activate("classic")==null,"reject wrong role")
	require(om.activate("anaya")!=null and runners.get_child_count()==9 and owners.get_child_count()==6,"owner swaps without allocation")
	rm.set_running(true)
	om.set_running(true)
	require(rm.activate("classic")==null and om.activate("rohan")==null,"no swap during run")
	require(rm.fallback_ids.is_empty() and om.fallback_ids.is_empty(),"release roster never uses a fallback")
	var fallback_parent:=Node3D.new()
	world.add_child(fallback_parent)
	var damaged:=Skins.new()
	var invalid_model:=Node3D.new()
	var broken:=PackedScene.new()
	broken.pack(invalid_model)
	invalid_model.free()
	require(damaged.prewarm(fallback_parent,1.0,"runner",{"meera":broken}),"invalid one model falls back safely")
	require(damaged.effective_id("meera")=="classic" and damaged.activate("meera")!=null,"actual validated default substitution exposed")
	var diagnostic_parent:=Node3D.new()
	world.add_child(diagnostic_parent)
	var none:=Skins.new()
	var null_models:Dictionary={}
	for id in Catalog.ids("owner"):
		null_models[id]=null
	require(not none.prewarm(diagnostic_parent,1.0,"owner",null_models),"all invalid role models disable run")
	require(diagnostic_parent.get_child_count()==1 and diagnostic_parent.get_child(0).name=="MISSING_CHARACTER_DIAGNOSTIC" and none.activate("rohan")==null,"labelled diagnostic is never a gameplay rig")
	world.queue_free()
	await process_frame
	print("STORY_ROSTER_PASS" if failures==0 else "STORY_ROSTER_FAILED", " failures=",failures)
	quit(0 if failures==0 else 1)
