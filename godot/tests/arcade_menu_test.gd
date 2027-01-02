extends SceneTree
const Menu = preload("res://scripts/ui/arcade_menu.gd")
const Store = preload("res://scripts/save/progress_store.gd")
const Catalog = preload("res://scripts/world/skin_catalog.gd")
var failures := 0
func _initialize() -> void:
	# V22Legacy exercises the former catalog on the supported migration path.
	# The V19 and map integration suites load the shipped manifest separately.
	var legacy_roster=preload("res://scripts/world/character_roster_v19.gd")
	legacy_roster._ready_checked=true
	legacy_roster._ready=false
	var legacy_map=preload("res://scripts/world/rail_chapter_catalog.gd")
	legacy_map._checked=true
	legacy_map._enabled=false
	call_deferred("_run")
func require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)
func _run() -> void:
	var menu := Menu.new()
	root.add_child(menu)
	menu.configure()
	var data := Store.defaults()
	data["coins_total"]=400
	data["coins_wallet"]=400
	menu.show_screen("characters",data)
	await process_frame
	require(menu.visible and menu.current=="characters" and menu._preview_actor!=null,"actual character preview in Characters")
	var classic := menu._preview_actor.get_instance_id()
	var warmed := {}
	require(menu._preview_actors.size()==Catalog.rows().size(),"all runner-eligible imported variants prewarmed")
	for id in menu._preview_actors:
		warmed[id] = menu._preview_actors[id].get_instance_id()
		var profile: String = menu._preview_profiles.get(id,"")
		require(not profile.is_empty() and menu._preview_animators[id].get_animation_library(&"")==menu._preview_libraries[profile],"preview shares animation library only within validated rig profile")
	menu._preview_id="metro"
	menu._apply_preview()
	require(menu._preview_name.text=="Metro blue","locked outfit preview selected")
	var prior := menu._preview_actor.get_instance_id()
	require(prior!=classic and prior==warmed["metro"],"locked preview selects already-warmed GLB actor")
	var yaw: float = menu._preview_actor.rotation.y
	var drag := InputEventMouseMotion.new()
	drag.button_mask=MOUSE_BUTTON_MASK_LEFT
	drag.relative=Vector2(40,0)
	menu._on_preview_input(drag)
	require(not is_equal_approx(yaw,menu._preview_actor.rotation.y),"manual turntable swipe rotates active skin")
	var next := Store.purchase_candidate(data,"metro")
	menu.refresh(next,"Unlocked and equipped!")
	require(menu._preview_actor.get_instance_id()==prior,"refresh reuses same character rig instead of rebuilding")
	require(menu._wallet.text=="300" and next["selected_outfit"]=="metro","purchase state displays actual wallet")
	menu.show_screen("store",next)
	await process_frame
	require(menu.current=="store" and menu._preview_actor==null,"store parks heavy avatar preview")
	require(menu._preview_world.render_target_update_mode==SubViewport.UPDATE_DISABLED,"store stops preview rendering")
	for id in warmed:
		require(menu._preview_actors[id].get_instance_id()==warmed[id] and not menu._preview_actors[id].visible,"store retains hidden warmed rig")
	menu.show_screen("characters",next)
	require(menu._preview_actor.get_instance_id()==prior,"revisiting characters never re-instantiates GLB")
	require(menu._runner_tabs.size()==6, "one portrait per runner, independent of outfit count")
	menu._runner_tabs["meera"].pressed.emit()
	require(menu._preview_id=="meera" and not menu._outfit_tabs.visible,"direct preview hides unrelated outfits")
	menu._runner_tabs["inzy"].pressed.emit()
	require(menu._preview_id=="metro" and menu._outfit_tabs.visible, "returning to Inzy restores equipped outfit")
	menu._outfit_tabs.get_node("sunset").pressed.emit()
	require(menu._preview_id=="sunset" and next.selected_outfit=="metro" and menu._wallet.text=="300", "outfit browsing cannot purchase or equip")
	require(menu._nav_buttons.size()==5, "primary pages can be reached from each other")
	menu.show_screen("missions",next)
	require(menu.current=="missions","mission milestones route")
	menu.show_screen("records",next)
	require(menu.current=="records","records screen")
	var backs := [0]
	menu.close_requested.connect(func(): backs[0]+=1)
	require(menu.handle_back() and backs[0]==1,"Catalogue Back uses authoritative navigation")
	menu.show_screen("results",next,{"score":123,"distance":88,"coins":9})
	require(menu.current=="results" and menu._result["coins"]==9 and menu._title.text=="PHONE RECOVERED","results reflect actual run numbers and recovered story")
	menu.hide_screen(true)
	require(not menu.visible and menu.current.is_empty(),"close clears overlay")
	await process_frame
	menu.queue_free()
	await process_frame
	print("arcade_menu_test failures=",failures)
	quit(0 if failures==0 else 1)
