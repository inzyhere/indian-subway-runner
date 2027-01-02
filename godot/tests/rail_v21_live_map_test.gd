extends SceneTree
const Chapters=preload("res://scripts/world/rail_chapter_catalog.gd")
var checks:=0
func chk(ok:bool,why:String)->void:
	checks+=1
	if not ok:push_error(why);quit(1);assert(ok,why)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var game:Node=load("res://main.tscn").instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game);current_scene=game
	var until:=Time.get_ticks_msec()+60000
	while not game._startup_ready and Time.get_ticks_msec()<until:await process_frame
	chk(game._startup_ready,"actual game startup")
	game.set_process(false);game.set_physics_process(false)
	game._open_arcade("map")
	var menu=game._arcade_menu
	chk(menu.find_children("ChapterCard_*","PanelContainer",true,false).size()==40,"40 chapter cards in actual UI")
	var btn:=menu.find_child("SelectChapter_33",true,false) as Button
	chk(btn!=null and btn.disabled,"expansion map locked by default")
	game._select_chapter("33")
	chk(game._chapter_world.selected_id=="01","locked new map cannot bypass selection")
	# Controlled memory-only progress through the already-unlocked routes
	# demonstrates the normal unlocking ladder without altering user saves.
	var next:Dictionary=game._progress_data.duplicate(true)
	var ids:=Chapters.available_ids()
	while not Chapters.unlocked_ids(next,ids).has("33"):
		for id in Chapters.unlocked_ids(next,ids):
			next.active_chapter=id
			next=Chapters.record_finish(next,1001)
	chk(game._progress.commit(next),"controlled memory progress commits")
	game._progress_data=game._progress.data
	menu.refresh(game._progress_data)
	btn=menu.find_child("SelectChapter_33",true,false) as Button
	chk(btn!=null and not btn.disabled,"new chapter earned through gameplay ladder")
	btn.pressed.emit()
	chk(game._chapter_world.selected_id=="33" and game._chapter_extras._route=="33","new world and trains mounted in actual game")
	chk(game._progress_data.selected_chapter=="33","selected new chapter stored")
	chk(game._crowd.has_route_cast() and game._crowd.actors[0].profile=="P33","new regional NPC alive in title world")
	var preview:=menu.find_child("RailLifePreview",true,false) as Button
	chk(preview!=null,"new story button exists")
	preview.pressed.emit()
	var life=menu.find_child("RailLifeStage",true,false)
	chk(life!=null and life.event_id()=="S22" and life._playing,"new stage renders through live map route")
	game._go_home()
	game._begin_chase(314159)
	chk(game._running and game._chapter_world.selected_id=="33","new route playable")
	var preload_count:int=game._chapter_extras.loads
	for i in range(15):game._physics_process(1.0/60.0)
	chk(game._running and game._distance>0.0 and game._chapter_extras.loads==preload_count,"new route moves without new loads")
	game._select_chapter("02")
	chk(game._chapter_world.selected_id=="33","midrun map change rejected")
	game._distance=1020;game._coin_count=3;game._end_run()
	chk(int(game._progress_data.chapter_best.get("33",0))>=1000,"new route result banked")
	game._prepare_capture_shutdown()
	await create_timer(.2).timeout
	game.queue_free();await process_frame
	print("V21_LIVE_MAP_OK checks=",checks)
	quit(0)
