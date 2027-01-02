extends SceneTree
const Timeline=preload("res://scripts/player/story_timeline.gd")
const Opening=preload("res://scripts/player/chase_opening.gd")
const Home=preload("res://scripts/player/home_stage.gd")
const STEP:=1.0/60.0
var failures:=0
var checks:=0

func _initialize()->void:
	call_deferred("_run")

func require(ok:bool,message:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",message)

func ticks(game:Node,count:int)->void:
	for i in range(count):game._physics_process(STEP)

func projected_head(shot:Dictionary,actor:String,aspect:float)->Vector2:
	var eye:Vector3=shot["camera"]
	var forward:Vector3=(shot["target"] as Vector3)-eye
	forward=forward.normalized()
	var right:=forward.cross(Vector3.UP).normalized()
	var up:=right.cross(forward)
	var head:Vector3=shot[actor]["position"]+Vector3.UP*1.8
	var rel:=head-eye
	var scale:=tan(deg_to_rad(float(shot["fov"])*0.5))*rel.dot(forward)
	return Vector2(0.5+rel.dot(right)/(2.0*scale*aspect),0.5-rel.dot(up)/(2.0*scale))

func _check_pure_timeline()->void:
	var timeline:=Timeline.new()
	var base:=Vector3(0,4.8,6.8)
	var home:=Home.sample(0.0)
	var first:=timeline.full_sample(0.0,base)
	require(first["camera"].is_equal_approx(home["camera"]) and first["target"].is_equal_approx(home["target"]),"story begins at exact live home platform")
	require(float(home["player"]["position"].x)<-5.0 and float(home["detective"]["position"].x)<-5.0,"both actors wait off the running lanes")
	require(absf(float(home["player"]["yaw"])-float(home["detective"]["yaw"]))<1.0,"no opposing face-off")
	require(home["player"]["pose_time"]!=home["detective"]["pose_time"],"independent everyday idle clocks")
	require((home["player"]["position"] as Vector3).distance_to(home["camera"])<(home["detective"]["position"] as Vector3).distance_to(home["camera"]),"equipped runner is foreground title actor, not seeded owner")
	var before:=timeline.full_sample(Timeline.LAUNCH_START-STEP,base)
	var seam:=timeline.full_sample(Timeline.LAUNCH_START,base)
	require(float(before["fade"])>.95 and float(seam["fade"])>.99,"platform-to-chase editorial cut hidden, not visible actor teleport")
	require(Timeline.TOTAL_SECONDS>=10.0 and Timeline.TOTAL_SECONDS<=25.0,"full opening duration within product spec")
	var reaction:=timeline.full_sample(Timeline.REACTION_START+0.8,base)
	require(reaction["detective"]["animation"]=="owner_react" and float(reaction["fov"])<60.0,"held owner reaction in focused cinematic framing")
	var transfer:=timeline.full_sample(Timeline.TRANSFER_AT,base)
	require(float(transfer["fade"])>.99,"fictional holder change happens behind environmental cut")
	require(float(timeline.short_sample(Timeline.SHORT_TRANSFER_AT,base)["fade"])>.99,"returning story also obscures incident")
	for tick in range(roundi(Opening.DURATION/STEP)+1):
		var t:=float(tick)*STEP
		if t<Timeline.SHORT_CUT_AT:continue
		var expanded:=timeline.full_sample(Timeline.LAUNCH_START+t,base)
		var short:=timeline.short_sample(t,base)
		for actor in ["player","detective"]:
			require(expanded[actor]["position"].is_equal_approx(short[actor]["position"]) and expanded[actor]["velocity"].is_equal_approx(short[actor]["velocity"]) and absf(float(expanded[actor]["pose_time"])-float(short[actor]["pose_time"]))<.0001,"same final movement and gait clock after editorial cut")
	var shots: Array[float]=[0.8,2.8,4.1,5.5,8.0,10.1]
	for i in range(shots.size()):
		require(int(timeline.full_sample(shots[i],base)["phase"])==i,"all six authored story phases")
	# Real portrait ratios, central 80% of both projected head positions on
	# required two-shots. The deliberate scenery cutaway is excluded.
	for aspect in [9.0/16.0,720.0/1604.0]:
		for tick in range(roundi(Timeline.LAUNCH_START/STEP)):
			var t:=float(tick)*STEP
			if t>=Timeline.CUT_START and t<Timeline.REACTION_START:continue
			var shot:=timeline.full_sample(t,base)
			for actor in ["player","detective"]:
				var p:=projected_head(shot,actor,aspect)
				require(p.x>=0.1 and p.x<=0.9 and p.y>=0.1 and p.y<=0.9,"portrait two-shot head framing")
			require(absf(projected_head(shot,"player",aspect).x-projected_head(shot,"detective",aspect).x)>.12,"heads do not overlap in portrait staging")

func _assert_handoff(game:Node,run_id:int,phone_id:int,wallet:int,runs:int,next_id:int)->void:
	require(game._running and not game._opening_active,"story reaches real gameplay, not home or loading")
	require(game._progress_run_id==run_id and int(game._progress_data["active_run"])==run_id and int(game._progress_data["next_run_id"])==next_id,"one run receipt throughout story and handoff")
	require(game._phone.get_instance_id()==phone_id and game._phone.holder==game._phone.Holder.RUNNER and game._phone.transfer_count==1,"one prewarmed narrative phone changes holder exactly once")
	require(game._distance==0.0 and game._score==0.0 and game._coin_count==0 and game._gift_count==0,"cinematic never grants gameplay progress")
	require(int(game._progress_data["coins_wallet"])==wallet and int(game._progress_data["runs"])==runs,"no currency or extra run receipt granted by story")
	require(absf(game._player.position.z)<.001 and absf(game._speed-Opening.ENTRY_SPEED)<.001,"same actual rebased player and entry velocity")
	require(not game._cinema_overlay.visible and game._ui_flow.hud.visible,"cinematic controls leave; gameplay HUD takes ownership")
	require(not game._skip_story_intro(),"second skip after handoff is inert")

# Test actual authored geometry, not just camera projection. Using mesh
# resource AABBs avoids an empty RenderingServer AABB on headless CI.
# MultiMeshes are checked per visible instance (not a huge aggregate box).
const STAGE_TEST_REGION:=AABB(Vector3(-8.0,0.0,2.0),Vector3(4.0,3.4,8.0))
func _add_stage_box(boxes:Array[Dictionary],mesh:Mesh,transform:Transform3D,label:String)->void:
	var local:=mesh.get_aabb()
	if local.size.length_squared()<0.000001:return
	if not STAGE_TEST_REGION.intersects(transform*local):return
	# A single imported regional mesh groups disconnected scenery on both
	# sides of the track. Its aggregate AABB spans the entire camera stage.
	# For these merged batches, test the actual triangles before flagging a hit.
	var faces:=PackedVector3Array()
	if local.size.length()>6.0:
		var all_faces:=mesh.get_faces()
		for i in range(0,all_faces.size(),3):
			var triangle:=AABB(transform*all_faces[i],Vector3.ZERO).expand(transform*all_faces[i+1]).expand(transform*all_faces[i+2])
			if STAGE_TEST_REGION.grow(1.0).intersects(triangle):
				faces.append_array(all_faces.slice(i,i+3))
	boxes.append({"bounds":local,"inverse":transform.affine_inverse(),"label":label,
		"merged":local.size.length()>6.0,"faces":faces})

func _blocks(entry:Dictionary,eye:Vector3,target:Vector3)->bool:
	var box:AABB=entry.bounds
	var inv:Transform3D=entry.inverse
	var a:=inv*eye
	var b:=inv*target
	if box.intersects_segment(a,b)==null:return false
	if not entry.merged:return true
	var faces:PackedVector3Array=entry.faces
	for k in range(0,faces.size(),3):
		if Geometry3D.segment_intersects_triangle(a,b,faces[k],faces[k+1],faces[k+2])!=null:return true
	return false

func _stage_boxes(world:Node)->Array[Dictionary]:
	var boxes:Array[Dictionary]=[]
	for raw in world.find_children("*","GeometryInstance3D",true,false):
		if not (raw as Node3D).is_visible_in_tree():continue
		if raw is MeshInstance3D:
			var part:=raw as MeshInstance3D
			if part.mesh!=null:_add_stage_box(boxes,part.mesh,part.global_transform,str(part.get_path()))
		elif raw is MultiMeshInstance3D:
			var batch:=raw as MultiMeshInstance3D
			if batch.multimesh==null or batch.multimesh.mesh==null:continue
			var count:=batch.multimesh.visible_instance_count
			if count<0:count=batch.multimesh.instance_count
			for i in range(mini(count,batch.multimesh.instance_count)):
				_add_stage_box(boxes,batch.multimesh.mesh,batch.global_transform*batch.multimesh.get_instance_transform(i),str(batch.get_path())+" #"+str(i))
	return boxes

func _assert_stage_geometry(game:Node)->void:
	var timeline:=Timeline.new()
	var world:=game.get_node("World")
	# These actual seeds exercise alternate art cartridges. On the integrated
	# source every explicit station theme is additionally forced once.
	var seeds:Array[int]=[32,64,17,51,100,109,139,421337]
	for j in range(seeds.size()):
		game._reset_run(false,seeds[j])
		game._show_story(1)
		for entry in game.get_property_list():
			if String(entry["name"])=="_station_variants":
				game.get("_station_variants").apply(j)
				break
		var boxes:=_stage_boxes(world)
		require(boxes.size()>0,"actual nearby platform and prop bounds were collected")
		for t:float in [0.0,1.4,3.0,4.6,6.1,8.5]:
			var shot:=timeline.full_sample(t,Vector3(0.0,4.8,6.8))
			var eye:Vector3=shot["camera"]
			for role in ["player","detective"]:
				var feet:Vector3=shot[role]["position"]+Vector3.UP*game.PLAYER_Y
				for offset:Vector3 in [Vector3(0,0.53,0),Vector3(0,1.05,0),Vector3(0,1.65,0),Vector3(-0.17,1.12,0),Vector3(0.17,1.12,0)]:
					var target:=feet+offset
					var blockers:Array[String]=[]
					for entry in boxes:
						if _blocks(entry,eye,target):
							blockers.append(entry["label"])
					require(blockers.is_empty(),"stage ray clear seed=%d t=%.2f %s: %s"%[seeds[j],t,role,str(blockers)])
	game._reset_run(false,421337)
	game._show_story(1)

func _assert_prop_socket(game:Node,rig:Skeleton3D)->void:
	var wrist:=rig.find_bone("Wrist.R")
	require(wrist>=0,"story prop holder uses actual imported wrist joint")
	if wrist<0:return
	var world:Transform3D=rig.global_transform*rig.get_bone_global_pose(wrist)
	var socket_distance:float=world.origin.distance_to(game._phone.global_position)
	require(socket_distance>=0.05 and socket_distance<=0.12,"phone display socket rests in palm rather than wrist joint")

func _assert_actual_head_projection(game:Node)->void:
	var camera:Camera3D=game._camera
	var viewport_size:=camera.get_viewport().get_visible_rect().size
	for rig:Skeleton3D in [game._runner_skeleton,game._owner_rig]:
		var head_index:=rig.find_bone("Head")
		require(head_index>=0,"actual rig has a head socket")
		if head_index<0:continue
		rig.force_update_all_bone_transforms()
		var head:Vector3=rig.global_transform*rig.get_bone_global_pose(head_index).origin
		var p:=camera.unproject_position(head)/viewport_size
		require(not camera.is_position_behind(head) and p.x>=.1 and p.x<=.9 and p.y>=.1 and p.y<=.9,"actual imported head is inside portrait staging frame")

func _run()->void:
	_check_pure_timeline()
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	_assert_stage_geometry(game)
	var phone_id:int=game._phone.get_instance_id()
	var actor_id:int=game._player.get_instance_id()
	var shell_id:int=game._ui_flow.shell.get_instance_id()
	var wallet:int=game._progress_data["coins_wallet"]
	var runs:int=game._progress_data["runs"]
	var segment:Vector3=game._track_segments[0].position
	_assert_actual_head_projection(game)
	_assert_prop_socket(game,game._owner_rig)
	var home_elapsed:float=game._home_stage_elapsed
	var home_actor:Vector3=game._player.position
	var home_crowd_elapsed:float=game._crowd.elapsed
	ticks(game,60)
	_assert_actual_head_projection(game)
	require(game._home_stage_elapsed>home_elapsed and game._crowd.elapsed>home_crowd_elapsed,"live title updates actors and commuters")
	require(game._player.position.is_equal_approx(home_actor) and game._track_segments[0].position.is_equal_approx(segment),"home stage is stationary and route is untouched")
	require(absf(game._player.position.y-(Home.PLATFORM_TOP+0.015))<.001 and game._gap>0.0,"title actors grounded on platform, not tracks")
	game._on_start_pressed()
	var run_id:int=game._progress_run_id
	var next_id:int=game._progress_data["next_run_id"]
	require(game._opening_full and is_equal_approx(game._opening_total,Timeline.TOTAL_SECONDS),"fresh user gets compact full story")
	require(game._cinema_overlay.visible and game._phone.holder==game._phone.Holder.OWNER,"touch skip/pause present; owner begins holding prop")
	ticks(game,roundi((Timeline.TRANSFER_AT-0.2)/STEP))
	require(game._opening_phase==Timeline.Phase.INCIDENT and game._phone.transfer_count==0 and not bool(game._progress_data.get("story_seen",false)),"incident not marked or transferred before abstract beat")
	# Real pause/back/background lifecycle freezes the cinematic.
	game._set_paused(true)
	var frozen:float=game._opening_elapsed
	ticks(game,120)
	require(is_equal_approx(game._opening_elapsed,frozen) and not game._cinema_overlay.visible and not game._skip_story_intro(),"pause freezes story and prevents hidden skip")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	require(game._paused and is_equal_approx(game._opening_elapsed,frozen),"background/resume keeps intentional pause")
	game._set_paused(false)
	ticks(game,roundi((Timeline.REACTION_START+0.2-(Timeline.TRANSFER_AT-0.2))/STEP))
	require(game._phone.transfer_count==1 and game._phone.holder==game._phone.Holder.RUNNER,"abstract holder change under environmental cut")
	_assert_prop_socket(game,game._runner_skeleton)
	require(game._track_segments[0].position.is_equal_approx(segment) and game._distance==0.0,"cinematic leaves world/admission state stationary")
	ticks(game,roundi((Timeline.TOTAL_SECONDS-STEP-(Timeline.REACTION_START+0.2))/STEP))
	require(game._opening_active and game._opening_phase==Timeline.Phase.HANDOFF,"original 2.4s launch remains last scene")
	var prior:Vector3=game._track_segments[0].position-game._camera.position
	ticks(game,1)
	_assert_handoff(game,run_id,phone_id,wallet,runs,next_id)
	require(bool(game._progress_data.get("story_seen",false)) and bool(game._progress.data.get("story_seen",false)),"completion preference committed with active run receipt")
	require((game._track_segments[0].position-game._camera.position).distance_to(prior)<.12,"natural handoff preserves camera/world relation")
	var natural_phase:float=game._player_anim.current_animation_position
	var natural_relative:Vector3=game._pursuer.position-game._player.position
	var natural_camera:Vector3=game._camera.position
	ticks(game,18)
	require(game._ui_flow.hud.modulate.a>.99,"HUD fade completes using running fixed ticks")
	game._go_home()
	# Return through normal Home: no long repeat.
	game._on_start_pressed()
	require(not game._opening_full and is_equal_approx(game._opening_total,2.4),"returning player gets existing short opening")
	ticks(game,35)
	require(game._phone.transfer_count==1,"short intro has one existing narrative change")
	game._skip_story_intro()
	require(game._running and game._phone.transfer_count==1,"short skip never transfers a second time")
	game._go_home()
	# Replay Story is separate from Play Again. Skip at every phase,
	# including immediately before and after the abstract holder event.
	var skip_times:Array[float]=[0.8,2.8,3.9,4.8,6.1,8.0,10.2]
	for i in range(skip_times.size()):
		wallet=int(game._progress_data["coins_wallet"])
		runs=int(game._progress_data["runs"])
		if i==0:
			game._ui_flow.shell.replay_story_requested.emit()
		else:
			game._replay_story()
		require(game._opening_full and game._opening_active,"explicit replay opens full compact story")
		run_id=game._progress_run_id
		next_id=game._progress_data["next_run_id"]
		ticks(game,roundi(skip_times[i]/STEP))
		if i==0:
			game._cinema_overlay._skip.pressed.emit() # real touch button signal route
		elif i==1:
			var key:=InputEventKey.new()
			key.keycode=KEY_S
			key.pressed=true
			game._unhandled_input(key)
		else:
			require(game._skip_story_intro(),"skip accepted in phase %d"%i)
		_assert_handoff(game,run_id,phone_id,wallet,runs,next_id)
		require(absf(game._player_anim.current_animation_position-natural_phase)<.005 and (game._pursuer.position-game._player.position).distance_to(natural_relative)<.001 and game._camera.position.distance_to(natural_camera)<.001,"skip and natural final pose, camera and owner separation agree")
		require(game._player.get_instance_id()==actor_id and game._ui_flow.shell.get_instance_id()==shell_id,"replay reuses actual scene and UI")
		game._go_home()

	# An abandoned first-run cinematic does not mark seen or bank a run.
	var candidate:Dictionary=game._progress_data.duplicate(true)
	candidate["story_seen"]=false
	candidate["headstarts"]=1
	require(game._progress.commit(candidate),"earned headstart fixture")
	game._progress_data=game._progress.data
	game._story_seen_for_session=false
	runs=int(game._progress_data["runs"])
	wallet=int(game._progress_data["coins_wallet"])
	game._on_start_pressed()
	ticks(game,roundi((Timeline.TRANSFER_AT-0.2)/STEP))
	game._go_home()
	require(not bool(game._progress_data.get("story_seen",false)) and int(game._progress_data["runs"])==runs and int(game._progress_data["coins_wallet"])==wallet,"abandon leaves unbanked receipt and first-run preference intact")
	require(game._phone.holder==game._phone.Holder.OWNER and game._phone.transfer_count==0,"abandon resets same phone")
	game._start_headstart()
	run_id=game._progress_run_id
	next_id=game._progress_data["next_run_id"]
	require(game._opening_full and int(game._progress_data["headstarts"])==0 and bool(game._progress_data["active_headstart"]),"earned headstart committed once before full intro")
	ticks(game,roundi((Timeline.TRANSFER_AT-0.1)/STEP))
	require(game._skip_story_intro(),"headstart full story can skip")
	_assert_handoff(game,run_id,phone_id,wallet,runs,next_id)
	require(game._headstart_timer>0.0 and int(game._progress_data["headstarts"])==0 and game._score_multiplier()==2,"same purchased headstart lives through skipped story")
	game._prepare_capture_shutdown()
	game.queue_free()
	await process_frame
	print("STORY_CINEMATIC checks=",checks," failures=",failures," seconds=",Timeline.TOTAL_SECONDS)
	quit(0 if failures==0 else 1)
