extends SceneTree
const Catalog=preload("res://scripts/world/gear_catalog.gd")
const Art=preload("res://scripts/world/powerup_art.gd")
const Store=preload("res://scripts/save/progress_store.gd")
const Skyrail=preload("res://scripts/player/skyrail.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("_run")
func require(ok:bool,detail:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: ",detail)
func _run()->void:
	var names:Dictionary={}
	var ids:Dictionary={}
	var form_hashes:Dictionary={}
	for i in range(Catalog.BOARD_COUNT):
		var id:=Catalog.id_at(i);var row:=Catalog.row(id)
		require(Catalog.index_of(id)==i and not ids.has(id) and not names.has(row.name),"unique original board identity "+id)
		ids[id]=true;names[row.name]=true
		var mesh:=Art.board_mesh(id)
		var box:=mesh.get_aabb()
		require(mesh.get_surface_count()<=5 and box.size.z>1.3 and box.size.x>.35,"real mobile deck geometry "+id)
		var tris:=0
		for surface in range(mesh.get_surface_count()):
			var arrays:=mesh.surface_get_arrays(surface)
			var indices=arrays[Mesh.ARRAY_INDEX]
			tris+=int(indices.size()/3) if indices!=null and not indices.is_empty() else int(arrays[Mesh.ARRAY_VERTEX].size()/3)
			require(not arrays[Mesh.ARRAY_NORMAL].is_empty(),"normals "+id)
		require(tris>0 and tris<=750,"bounded board mesh "+id)
		require((mesh.surface_get_material(0) as StandardMaterial3D).albedo_color.is_equal_approx(row.base),"actual palette "+id)
		if i%13==0:
			var hash_value:int=hash(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
			require(not form_hashes.has(hash_value),"new independent silhouette family "+id)
			form_hashes[hash_value]=true
		require(Art._deck_cache.size()<=6,"bounded browsing cache")
	require(ids.size()==208 and form_hashes.size()==16 and not Catalog.valid("deck_-1_00") and not Catalog.valid("deck_99_99"),"all original designs, invalid IDs fail closed")
	for kind in ["shield","boost","gift","magnet","jet","exhaust"]:
		var mesh:=Art.mesh_for(kind)
		require(mesh.get_surface_count()>0 and mesh.get_surface_count()<=5,"real original pickup "+kind)
	var old:=Store.defaults();old.erase("owned_boards");old.erase("selected_board")
	require(Store._valid_payload(old) and Store._normalize_payload(old).selected_board==Catalog.DEFAULT_BOARD,"additive v3 migration preserves deck default")
	var path:="user://gear_collection_test_%d"%Time.get_ticks_usec()
	var journal=Store.new(path);journal.load_progress()
	require(journal.record_finished_run(1000,100,1000),"earned fixture")
	var bought:=Catalog.id_at(1);var price:=Catalog.price(bought)
	require(journal.equip_board(bought,true),"purchase genuine deck")
	require(not journal.equip_board(bought,true) and journal.data.coins_wallet==1000-price,"duplicate cannot debit")
	var again=Store.new(path);again.load_progress()
	require(again.data.selected_board==bought and again.data.owned_boards.has(bought),"durable selected deck")
	require(not again.equip_board(Catalog.id_at(2)) and not again.equip_board("unknown",true),"unowned and unknown selection rejected")
	for f in ["runner_progress_0.json","runner_progress_1.json","settings.cfg"]:
		var file:=path.path_join(f)
		if FileAccess.file_exists(file):DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false;game.progress_persistence_enabled=false
	root.add_child(game);game.set_process(false);game.set_physics_process(false)
	var data:Dictionary=game._progress_data.duplicate(true);data.coins_total=1000;data.coins_wallet=1000
	require(game._progress.commit(data),"actual game earned-wallet fixture")
	game._progress_data=game._progress.data
	game._open_arcade("store")
	var menu:Control=game._arcade_menu
	require(is_instance_valid(menu._deck_visual) and menu._deck_visual.mesh!=null,"actual shop 3D preview")
	menu._board_index=1;menu._sync_board_preview()
	require(menu._deck_visual.mesh==Art.board_mesh(bought),"shop previews real selected deck")
	menu._deck_action.pressed.emit()
	require(menu._confirm_overlay.visible and game._progress_data.coins_wallet==1000,"confirmation before debit")
	menu._confirm_accept_button.pressed.emit()
	require(game._progress_data.selected_board==bought and game._progress_data.coins_wallet==1000-price,"actual UI commits one purchase")
	require(game._gear.board_id==bought and game._gear.board_visual.mesh==Art.board_mesh(bought),"equipped in actual live game")
	game._go_home();game._begin_chase(42)
	for i in range(12):game._gear.coin()
	require(game._gear.mode==Skyrail.BOARD and game._gear.board.visible and game._gear.board_id==bought,"earned automatic board now uses chosen design")
	require(not game._gear.select_board(Catalog.DEFAULT_BOARD),"cannot swap active gear geometry")
	game._gear.deflect();game._gear.reset()
	require(game._gear.board_id==bought,"in-place replay keeps equipped design")
	for kind in ["shield","boost","gift"]:
		var n:Node3D=game._create_powerup(kind)
		require(n.get_child(0).mesh==Art.mesh_for(kind),"actual gameplay pool art path "+kind);n.free()
	game._prepare_capture_shutdown();await create_timer(.3).timeout;game.queue_free();await process_frame
	print("ORIGINAL_GEAR_COLLECTION_RESULT checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
