extends RefCounted
## Projection only. Gameplay, pause, save and scene state remain authoritative in main.
## All overlays are instantiated once; switching/replay never rebuilds game geometry.
const Style = preload("res://scripts/ui/arcade_shell_theme.gd")
const Stations = preload("res://scripts/world/station_variants.gd")
const Chapters=preload("res://scripts/world/rail_chapter_catalog.gd")
const Goals = preload("res://scripts/ui/mission_progress.gd")
var game: Node
var hud: Control
var shell: Control
var captions: Label
var _mode := ""
var _last_coin := -1
var _last_home := ""

func configure(owner: Node, canvas: CanvasLayer, legacy: Control, pages: Control) -> void:
	game = owner
	# The legacy widget references remain available for story/internal test state.
	# Only the modern presentation and existing real character/store pages render.
	pages.reparent(canvas, false)
	pages.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	legacy.hide()
	hud = (load("res://scenes/ui/arcade_hud.tscn") as PackedScene).instantiate() as Control
	shell = (load("res://scenes/ui/arcade_shell.tscn") as PackedScene).instantiate() as Control
	canvas.add_child(hud)
	canvas.add_child(shell)
	captions=Label.new()
	captions.name="OptionalCaptions"
	captions.mouse_filter=Control.MOUSE_FILTER_IGNORE
	canvas.add_child(captions)
	captions.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	captions.offset_left=24
	captions.offset_right=-24
	captions.offset_top=-222
	captions.offset_bottom=-142
	captions.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	captions.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	captions.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	captions.add_theme_font_override("font",Style.BODY_FONT)
	captions.add_theme_color_override("font_color",Color.WHITE)
	captions.add_theme_color_override("font_outline_color",Color.BLACK)
	captions.add_theme_constant_override("outline_size",6)
	captions.add_theme_font_size_override("font_size",28)
	captions.hide()
	hud.resized.connect(_layout_captions)
	_layout_captions()
	hud.pause_requested.connect(func(): game._set_paused(true))
	shell.start_requested.connect(func(): game._on_start_pressed())
	shell.play_again_requested.connect(func(): game._restart_playable_run())
	shell.replay_story_requested.connect(func():
		# Settings replay returns through the usual owner before starting.
		if game._home_settings and not game._paused: game._close_menu()
		game._replay_story())
	shell.headstart_requested.connect(func(): game._start_headstart())
	shell.characters_requested.connect(func(): game._open_arcade("characters"))
	shell.rail_map_requested.connect(func(): game._open_arcade("map"))
	shell.shop_requested.connect(func(): game._open_arcade("store"))
	shell.missions_requested.connect(func(): game._open_arcade("missions"))
	shell.records_requested.connect(func(): game._open_arcade("records"))
	shell.settings_requested.connect(func(): game._open_home_settings())
	shell.resume_requested.connect(func(): game._close_menu())
	shell.restart_requested.connect(func(): game._restart_paused_run())
	shell.home_requested.connect(func():
		if shell.can_leave(): game._go_home())
	shell.audio_setting_changed.connect(func(key:String,enabled:bool): game._set_audio_setting(key,enabled))
	shell.preference_changed.connect(func(key:String,value:Variant): game._set_preference(key,value))
	shell.gifts_requested.connect(_show_saved_gifts)
	shell.open_box_requested.connect(_open_reward)
	shell.reward_acknowledged.connect(_ack_reward)
	shell.retry_save_requested.connect(_retry_save)
	pages.magnet_upgrade_requested.connect(func(): game._upgrade_magnet_from_store())
	pages.token_redeem_requested.connect(func(id:String): game._redeem_skin_from_store(id))
	hud.hide()
	shell.hide()

func _pending() -> int:
	var boxes: Variant=game._progress_data.get("pending_boxes",[])
	return boxes.size() if boxes is Array else 0

func _has_reveal() -> bool:
	var reveal: Variant=game._progress_data.get("last_reveal",{})
	return reveal is Dictionary and not reveal.is_empty()

func _save_failed() -> bool:
	return not game._pending_run_save.is_empty()

func can_leave() -> bool:
	return shell==null or shell.can_leave()

func refresh_safe_area()->void:
	for control in [hud,shell,game._arcade_menu if game!=null else null]:
		if is_instance_valid(control) and control.has_method("_layout_safe_area"):
			control.call("_layout_safe_area")
	_layout_captions()

func _layout_captions()->void:
	if not is_instance_valid(captions) or not is_instance_valid(hud): return
	var margins:=Vector4i(Style.u(14),Style.u(14),Style.u(14),Style.u(14))
	if OS.has_feature("mobile"):
		var holes:Array[Rect2i]=[]
		for cut in DisplayServer.get_display_cutouts(): holes.append(Rect2i(cut))
		margins=Style.safe_margins(hud.size,Rect2i(DisplayServer.window_get_position(),DisplayServer.window_get_size()),DisplayServer.get_display_safe_area(),holes)
	captions.offset_left=margins.x
	captions.offset_right=-margins.z
	captions.offset_top=-222-margins.w
	captions.offset_bottom=-142-margins.w

func reset_projection() -> void:
	_mode=""
	_last_coin=-1
	_last_home=""

func set_caption(text:String)->void:
	if is_instance_valid(captions):
		# Pick the bundled font for the selected script. The Hindi subset lacks Latin glyphs.
		var hindi: bool = game._progress_data.get("subtitles","off") == "hindi"
		captions.add_theme_font_override("font", Style.HINDI_FONT if hindi else Style.BODY_FONT)
		captions.text=text
		captions.visible=not text.is_empty() and _mode in ["run","opening","caught"]

func sync() -> void:
	if shell==null or hud==null:
		return
	game._sync_cinematic_overlay()
	var next: String
	if game._home_settings:
		next="settings"
	elif game._paused:
		next="pause"
	elif game._arcade_menu.visible and game._arcade_menu.current not in ["","results"]:
		next="page"
	elif game._caught_active:
		next="caught"
	elif game._opening_active:
		next="opening"
	elif game._running:
		next="run"
	elif game._gap<=0.0 or _save_failed():
		next="results"
	elif _mode=="gifts":
		next="gifts"
	else:
		next="home"
	if is_instance_valid(captions):
		captions.visible=not captions.text.is_empty() and next in ["run","opening","caught"]
	if next==_mode:
		if next=="run":
			_run_projection()
		elif next=="home":
			_home_projection()
		return
	_mode=next
	hud.visible=next=="run"
	match next:
		"run":
			shell.hide()
			_last_coin=game._coin_count
			hud.set_mission(game._progress_data)
			_run_projection()
		"opening","caught","page":
			shell.hide()
		"pause":
			shell.show_pause(bool(game._progress_data["music"]),bool(game._progress_data["effects"]),"")
			shell.set_pause_stats(int(game._score), game._distance, game._coin_count, game._opening_active)
		"settings":
			shell.refresh_preferences(game._progress_data)
			shell.show_settings(bool(game._progress_data["music"]),bool(game._progress_data["effects"]),"",game._paused)
		"results":
			_show_results()
		"gifts":
			_show_saved_gifts()
		"home":
			_last_home=""
			_home_projection(true)
			if _has_reveal():
				_show_saved_gifts()

func _home_projection(force:bool=false) -> void:
	var wallet:int=int(game._progress_data.get("coins_wallet",0))
	var best:int=int(game._progress_data.get("best_score",0))
	var heads:int=int(game._progress_data.get("headstarts",0))
	var pending:=_pending()
	var station := int(game._generation.get("station", 0))
	var outfit := String(game._progress_data.get("selected_outfit","classic"))
	var completed := Goals.completed(game._progress_data)
	var route:=Chapters.selected(game._progress_data,Chapters.available_ids()) if Chapters.enabled() else ""
	var key := "%d:%d:%d:%d:%d:%s:%d:%s" % [wallet,best,heads,pending,station,outfit,completed,route]
	if force:
		shell.show_home(wallet,best)
	if force or key!=_last_home:
		_last_home=key
		shell.update_home(wallet,best,heads,pending)
		var card:Dictionary=Chapters.row(route)
		shell.set_home_context({"name":card.landmark,"hindi":card.region+" • "+String(game._chapter_weather).capitalize()} if not card.is_empty() else Stations.ROWS[station], outfit, completed)

func _run_projection() -> void:
	var coins:int=game._coin_count
	hud.update_run(int(game._score),game._score_multiplier(),coins)
	if _last_coin>=0 and coins>_last_coin:
		hud.pulse_coins()
	_last_coin=coins
	var duration:float=game._magnet_duration
	hud.update_magnet(game._magnet_timer,duration)
	hud.update_context(game._distance,maxf(0.0,game._gap),game._shield_charges,maxf(game._boost_timer,game._headstart_timer))
	var gear=game._gear
	hud.update_gear(gear.mode,gear.next,gear.charge,gear.target(),gear.remaining,gear.grace)

	# Update the same HUD controls on every platform. The objective replaces
	# the normal mission only for a challenge, so the layout never grows.
	hud.update_challenge(game._rules,game._booster_ticks,game._gear)

func _show_results() -> void:
	shell.show_results(game._distance,game._coin_count,game._run_new_best,_pending(),int(game._score))
	if not game._rules.headline().is_empty():
		shell._title.text=game._rules.headline()
	if game._rules.mode!="classic":
		shell._summary.text+="\n"+String(game._rules.MODES[game._rules.mode][0])
	elif game._rules.peak>=5:
		shell._summary.text+="\nBest chain  ×%d" % game._rules.peak
	shell.set_save_failed(_save_failed())
	if _has_reveal() and not _save_failed():
		shell.show_reward(game._progress_data["last_reveal"],_pending())

func _show_saved_gifts() -> void:
	if game._running or game._opening_active or game._caught_active or game._paused or game._home_settings:
		return
	_mode="gifts"
	hud.hide()
	shell.show_gifts(_pending())
	if _has_reveal():
		shell.show_reward(game._progress_data["last_reveal"],_pending())

func _open_reward() -> void:
	if game._running or game._opening_active or game._caught_active:
		return
	var reward: Dictionary=game._open_mystery_box()
	shell.show_reward(reward,_pending())

func _ack_reward() -> void:
	shell.acknowledge_reward(game._acknowledge_mystery_box())

func _retry_save() -> void:
	var ok:bool=game._retry_pending_save()
	if ok:
		_show_results()
	else:
		shell.set_save_failed(true)
		shell.set_notice("Progress could not be saved. Retry before starting another run.")
