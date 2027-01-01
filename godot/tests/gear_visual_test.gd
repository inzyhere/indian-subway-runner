extends SceneTree
const Gear = preload("res://scripts/player/skyrail.gd")
const Catalog = preload("res://scripts/world/skin_catalog.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, context: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",context)

func _round_trip() -> void:
	var path := "user://gear_check_" + str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	var actor := Node3D.new()
	var fixture := Gear.new()
	fixture.mount(actor,path)
	var keys := fixture.designs.keys()
	check(fixture.equip("../../outside") == ERR_INVALID_DATA,"reject a path as a board title")
	check(fixture.equip(keys[1]) == OK,"persist a second board")
	var next := Gear.new()
	next.mount(actor,path)
	check(next.selected == keys[1] and next.deck.mesh == fixture.deck.mesh,"restore the selected surface")
	var bad := ConfigFile.new()
	bad.set_value("gear","board",["wrong type"])
	bad.save(path.path_join("skyrail.cfg"))
	var restored := Gear.new()
	restored.mount(actor,path)
	check(restored.selected == keys[0],"invalid preference returns to first design")
	actor.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path.path_join("skyrail.cfg")))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	game.presentation_audio_enabled = false
	game.progress_persistence_enabled = false
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	var gear: Gear = game._gear
	var local := DirAccess.dir_exists_absolute(Gear.LOCAL)
	if not local:
		check(gear.designs.keys() == Gear.Art.BOARDS,"built-in board order")
		check(gear.magnet == Gear.Art.mesh_for("magnet"),"built-in pickup")
		check(gear.jet.get_node("Canisters").mesh == Gear.Art.mesh_for("jet"),"built-in pack")
	for name in gear.designs:
		var mesh := gear.preview(name)
		check(mesh != null and mesh.get_surface_count() <= 5,"load "+name)
		if mesh == null:
			continue
		var bounds := mesh.get_aabb().size
		check(bounds.is_finite() and bounds.x < 1.14 and bounds.y < .43 and bounds.z > 1.35 and bounds.z < 1.65,"fit "+name)
		check(mesh.get_faces().size() <= 3300,"mobile budget "+name)
		if gear.designs[name] != "":
			check(mesh.get_surface_count() == 1 and mesh.surface_get_material(0).albedo_texture != null,"mapped deck "+name)
	check(gear.jet.get_node("Canisters").mesh.get_aabb().size.y < .88,"pack scale")
	check(gear.exhaust.get_node("Plumes").mesh != null,"exhaust")
	check(game._magnet_visual.get_node("CoinMagnet").mesh == gear.magnet,"held mesh")
	check(gear.magnet.get_aabb().size.x >= .8,"magnet visibility")
	var snapshot: Dictionary = game._progress_data.duplicate(true)
	var initial := gear.selected
	if gear.designs.size() > 1:
		_round_trip()
		game._open_arcade("store")
		for i in 4:
			await process_frame
		var menu = game._arcade_menu
		var picker = menu.find_child("Hoverboards",true,false)
		check(picker != null,"reachable in Shop")
		if picker != null:
			print("GEAR_SHOP size=",picker.size," bounds=",menu._scroll.size," viewport=",picker._view.size)
			check(picker.size.x <= menu._scroll.size.x+1 and picker._view.size.x >= 130,"portrait bounds")
			picker.find_child("PreviousBoard",true,false).pressed.emit()
			check(picker.cursor == gear.designs.size()-1,"wrap backwards")
			picker.find_child("NextBoard",true,false).pressed.emit()
			if gear.designs.size() > 8:
				picker.find_child("NextGroup",true,false).pressed.emit()
				check(picker.cursor == 8,"jump eight")
				picker.find_child("PreviousGroup",true,false).pressed.emit()
			picker.find_child("NextBoard",true,false).pressed.emit()
			check(gear.selected == initial and picker._model.mesh != gear.deck.mesh,"isolated preview")
			picker._action.pressed.emit()
			check(gear.selected == gear.designs.keys()[1] and gear.deck.mesh == picker._model.mesh,"mounted chosen mesh")
			check(picker._action.disabled,"active selection")
		check(snapshot == game._progress_data,"no wardrobe or wallet edits")
		menu.close_requested.emit()
		for i in 4:
			await process_frame
	for id in Catalog.ids():
		var binding: Dictionary = game._skin_bindings[id]
		var anim: AnimationPlayer = binding.anim
		var rig: Skeleton3D = binding.rig
		check(anim.has_animation("board_ride"),"board animation "+id)
		anim.play("board_ride")
		for time in [0.0,.4,.8,1.2]:
			anim.seek(time,true)
			rig.force_update_all_bone_transforms()
			for foot in ["Sole.L","Sole.R"]:
				var pos: Vector3 = rig.get_bone_global_pose(rig.find_bone(foot)).origin * game.CHARACTER_SCALE
				check(absf(pos.y-.065)<.009 and absf(pos.z)<.25 and absf(pos.x)<.1,"sole position "+id)
	game._reset_run(true,7)
	var selected_mesh := gear.deck.mesh
	for i in 12:
		game._spawn_coin(1,0.0)
		game._collect_coin(game._coins.size()-1)
	game._update_player(1./60.)
	check(gear.board.visible and gear.deck.mesh == selected_mesh,"coin activation")
	check(game._player_anim.assigned_animation == "board_ride","board stance in chase")
	check(gear.equip(initial) == ERR_BUSY,"cannot change mounted deck")
	check(gear.deflect() and not gear.board.visible and gear.grace > 0,"impact shielding")
	gear.tick(1.3,0)
	for i in 16:
		game._spawn_coin(1,0.0)
		game._collect_coin(game._coins.size()-1)
	gear.tick(1.0,0)
	check(gear.jet.visible and is_equal_approx(gear.lift,4.65),"main flight curve")
	game._spawn_powerup(1,0.0,"magnet")
	var pickup: Node3D = game._powerups.back().node
	check(pickup.get_node("CoinMagnet").mesh == gear.magnet,"same pooled and held magnet")
	game._apply_powerup("magnet")
	check(game._magnet_visual.visible and game._magnet_timer > 0,"magnet effect")
	game._reset_run(true,8)
	check(gear.deck.mesh == selected_mesh and not gear.jet.visible and not game._magnet_visual.visible,"retry")
	print("GEAR_VISUAL boards=",gear.designs.size()," selected=",gear.selected," local=",local," checks=",checks," failures=",failures)
	game._prepare_capture_shutdown()
	await create_timer(.24).timeout
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
