extends SceneTree
const Chapters=preload("res://scripts/world/rail_chapter_catalog.gd")
var checks:=0
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:push_error(why);quit(1);assert(ok,why)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var game:Node=load("res://main.tscn").instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	current_scene=game
	var until:=Time.get_ticks_msec()+45000
	while not game._startup_ready and Time.get_ticks_msec()<until:await process_frame
	check(game._startup_ready,"new actual map builds")
	game.set_process(false);game.set_physics_process(false)
	check(Chapters.enabled(),"actual route gate enabled")
	check(game._chapter_world.selected_id=="01" and game._chapter_world.count()>0,"Nanded actual scenery mounted")
	check(Chapters.unlocked_ids(game._progress_data,Chapters.available_ids()).size()==3,"three initially unlocked")
	check(game._chapter_extras._catalog.keys().filter(func(id):return not String(id).begins_with("v21_")).size()==120 and game._chapter_extras.logical_length_m>0,"actual train scenery consist")
	game._open_arcade("map")
	var menu=game._arcade_menu
	check(menu.current=="map","map reachable")
	check(menu.find_children("ChapterCard_*","PanelContainer",true,false).size()==Chapters.ROWS.size(),"all route cards")
	var life_preview:=menu.find_child("RailLifePreview",true,false) as Button
	check(life_preview!=null,"optional selected unlocked route life preview")
	life_preview.pressed.emit()
	var life=menu.find_child("RailLifeStage",true,false)
	check(life!=null and life.event_id()=="S01" and life._playing,"actual Nanded trio preview")
	check(game._crowd._live_card.get("event_id","")=="S01","actual live Nanded group prewarmed")
	var locked:=menu.find_child("SelectChapter_03",true,false) as Button
	check(locked!=null and locked.disabled,"locked route button")
	game._select_chapter("03")
	check(game._chapter_world.selected_id=="01","locked route cannot mount")
	var open:=menu.find_child("SelectChapter_02",true,false) as Button
	check(open!=null and not open.disabled,"free starter button")
	open.pressed.emit()
	check(game._chapter_world.selected_id=="02" and game._progress_data.selected_chapter=="02","actual Ghats selected")
	check(game._chapter_extras._route=="02","actual selected extra assets")
	game._go_home()
	game._begin_chase(42)
	check(game._running,"actual run starts selected map")
	var count:int=game._chapter_world.load_count
	game._select_chapter("25")
	check(game._chapter_world.load_count==count and game._chapter_world.selected_id=="02","midrun reload blocked")
	for i in range(15):game._physics_process(1.0/60.0)
	check(game._running and game._distance>0.0,"route advances")
	# Memory-only controlled completion receipt to validate unlock/selection.
	game._distance=1002
	game._coin_count=5
	game._end_run()
	check(game._progress_data.chapter_best["02"]>=1000,"completion persisted in atomic receipt")
	check(Chapters.unlocked_ids(game._progress_data,Chapters.available_ids()).has("03"),"next route unlocked")
	game._go_home()
	game._open_arcade("map")
	game._select_chapter("03")
	check(game._chapter_world.selected_id=="03","new unlock selects actual imported route")
	check(game._chapter_extras.active_car_count<=8,"bounded visible train pool")
	game._prepare_capture_shutdown()
	await create_timer(.2).timeout
	game.queue_free()
	await process_frame
	print("V20_LIVE_MAP_OK checks=",checks)
	quit(0)
