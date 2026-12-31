extends SceneTree
const Menu = preload("res://scripts/ui/arcade_menu.gd")
const Store = preload("res://scripts/save/progress_store.gd")
var failures := 0
func _initialize() -> void:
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
	var prior := menu._preview_actor.get_instance_id()
	menu._preview_id="metro"
	menu._apply_preview()
	require(menu._preview_name.text=="Metro blue","locked outfit preview selected")
	var next := Store.purchase_candidate(data,"metro")
	menu.refresh(next,"Unlocked and equipped!")
	require(menu._preview_actor.get_instance_id()==prior,"refresh reuses same character rig instead of rebuilding")
	require(menu._wallet.text=="300" and next["selected_outfit"]=="metro","purchase state displays actual wallet")
	menu.show_screen("store",next)
	await process_frame
	require(menu.current=="store" and menu._preview_actor==null,"store releases heavy avatar preview")
	menu.show_screen("records",next)
	require(menu.current=="records","records screen")
	menu.show_screen("results",next,{"score":123,"distance":88,"coins":9})
	require(menu.current=="results" and menu._result["coins"]==9,"results reflect actual run numbers")
	menu.hide_screen(true)
	require(not menu.visible and menu.current.is_empty(),"close clears overlay")
	await process_frame
	menu.queue_free()
	await process_frame
	print("arcade_menu_test failures=",failures)
	quit(0 if failures==0 else 1)
