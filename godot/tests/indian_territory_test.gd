extends SceneTree
const Territory=preload("res://scripts/world/indian_territory.gd")
var failures:=0
func _initialize()->void:
	call_deferred("run")
func require(ok: bool, detail: String)->void:
	if not ok:
		failures+=1
		printerr("FAIL: ",detail)
func run()->void:
	var game: Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var t=game._territory
	require(t.segments.size()==6,"six pooled route chunks")
	var ids: Array[int]=[]
	for i in range(t.segments.size()):
		var s: Node3D=t.segments[i]
		ids.append(s.get_instance_id())
		require(String(s.get_meta("territory"))==Territory.kind(i),"deterministic biome")
		if Territory.is_station(i):
			require(s.has_node("Neighbourhood") and s.has_node("RailwayDetail"),"station scenery preserved")
		else:
			require(s.has_node("IndianTerritory") and not s.has_node("Neighbourhood"),"actual nonstation territory")
			require(s.find_children("*","CollisionObject3D",true,false).is_empty(),"decorative territory no collision")
	for biome in ["jungle","farmland","ghat_bridge","road_overpass"]:
		for side in [-1.0,1.0]:
			require(absf(Territory.height_at(biome,10.0,-18.0,side))<0.01 and absf(Territory.height_at(biome,10.0,18.0,side))<0.01,"height boundary continuity")
	require(t.animals.size()==4 and t.traffic.size()==4,"four actual real asset animals and four road vehicles")
	for item in t.animals:
		var actor: Node3D=item["actor"]
		var animator: AnimationPlayer=item["anim"]
		require(absf(actor.position.x)>7.5,"wildlife outside runner lanes")
		require(animator!=null and animator.has_animation("Idle") and animator.has_animation("Eating"),"real imported animal rig clips")
	for item in t.traffic:
		var actor: Node3D=item["actor"]
		require(actor.position.y>Territory.ROAD_CLEARANCE,"vehicles on bridge deck")
	game._reset_run(true,42)
	var initial: Vector3=t.traffic[0]["actor"].position
	for tick in range(900):
		game._speed=32.0
		game._update_world(1.0/60.0)
		require(t.active_animals<=4,"bounded visible animal pool")
		if DisplayServer.get_name()!="headless" and tick%150==0:
			await RenderingServer.frame_post_draw
	require(t.traffic_updates>0 and not t.traffic[0]["actor"].position.is_equal_approx(initial),"traffic actually moves across deck")
	for biome in Territory.KINDS:
		require(t.seen.has(biome),"run passes "+biome)
	for i in range(ids.size()):
		require(t.segments[i].get_instance_id()==ids[i],"same chunk reused")
	game._reset_run(false,42)
	require(is_zero_approx(t.elapsed),"restart resets territory time")
	game.queue_free()
	await process_frame
	print("indian_territory_test failures=",failures)
	quit(0 if failures==0 else 1)
