class_name RunnerArcadeShell
extends Control

signal start_requested
signal play_again_requested
signal replay_story_requested
signal characters_requested
signal rail_map_requested
signal shop_requested
signal missions_requested
signal open_box_requested
signal resume_requested
signal restart_requested
signal reward_acknowledged
signal headstart_requested
signal gifts_requested
signal retry_save_requested
signal settings_requested
signal records_requested
signal home_requested
signal audio_setting_changed(key: String, enabled: bool)
signal preference_changed(key: String,value: Variant)

const Style = preload("res://scripts/ui/arcade_shell_theme.gd")
const GiftVisual = preload("res://scripts/ui/gift_reveal_art.gd")
const Celebration = preload("res://scripts/ui/score_celebration.gd")

const StationTitle = preload("res://scripts/ui/station_title.gd")
const Catalog = preload("res://scripts/world/skin_catalog.gd")
const RosterV19 = preload("res://scripts/world/character_roster_v19.gd")
const Chapters=preload("res://scripts/world/rail_chapter_catalog.gd")
const Goals = preload("res://scripts/ui/mission_progress.gd")
var _station_board: PanelContainer
var _station: Label
var _station_local: Label
var _runner_shortcut: Button
var _map_shortcut: Button
var _mission_count: Label
var _score: Label
var _screen := "home"
var _safe: MarginContainer
var _home: VBoxContainer
var _modal_layer: CenterContainer
var _scrim: ColorRect
var _card: PanelContainer
var _title: Label
var _summary: Label
var _run_button: Button
var _pause_settings: Button
var _pause_restart: Button
var _credits_stack: VBoxContainer
var _credits_scroll: ScrollContainer
var _credits_button: Button
var _settings_replay: Button
var _settings_from_pause := false
var _settings_notice := ""
var _wallet: Label
var _best: Button
var _new_best: Label
var _medal: TextureRect
var _gift_button: Button
var _action_button: Button
var _headstart_button: Button
var _gifts_button: Button
var _inventory: HBoxContainer
var _home_button: Button
var _settings_stack: VBoxContainer
var _settings_scroll: ScrollContainer
var _preference_controls: Dictionary={}
var _music_toggle: CheckButton
var _effects_toggle: CheckButton
var _notice: Label
var _gift_label: GiftVisual
var _continue_button: Button
var _reward_label: Label
var _gift_phase := "idle"
var _pending := 0
var _save_failed := false
var _gifts_only := false
var _gift_tween: Tween
var _burst: Control
var _celebration: Control
var _celebration_tween: Tween
var _sparkles: Array[Label] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scrim = ColorRect.new()
	_scrim.name = "ModalScrim"
	_scrim.color = Color(0.06,0.20,0.32,0.54)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_scrim)
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_celebration = Celebration.new()
	_celebration.name = "HighScoreSunburst"
	add_child(_celebration)
	_celebration.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_celebration.hide()
	_safe = MarginContainer.new()
	_safe.name = "SafeArea"
	_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe)
	_safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_home()
	_build_modal()
	resized.connect(_layout_safe_area)
	_layout_safe_area()
	show_home(0, 0)

func _layout_safe_area() -> void:
	if is_instance_valid(_safe):
		Style.apply_safe_area(self, _safe)
	if is_instance_valid(_settings_scroll):
		_settings_scroll.custom_minimum_size=Vector2(minf(Style.u(322),maxf(Style.u(250),size.x-Style.u(86))),minf(Style.u(495),maxf(Style.u(260),size.y*.59)))
	if is_instance_valid(_credits_scroll):
		_credits_scroll.custom_minimum_size=Vector2(minf(Style.u(322),maxf(Style.u(250),size.x-Style.u(86))),minf(Style.u(495),maxf(Style.u(260),size.y*.59)))

func _build_home() -> void:
	_home = VBoxContainer.new()
	_home.name = "Home"
	_home.add_theme_constant_override("separation", Style.u(10))
	_home.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe.add_child(_home)
	var metrics := HBoxContainer.new()
	metrics.name = "TopMetrics"
	metrics.add_theme_constant_override("separation", Style.u(8))
	metrics.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home.add_child(metrics)
	var wallet_chip := Style.panel("WalletPill", Style.GOLD, 18, 9)
	var wallet_row := HBoxContainer.new()
	wallet_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet_chip.add_child(wallet_row)
	var coin := TextureRect.new()
	coin.texture = preload("res://assets/ui/original_gear/coin.svg")
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.custom_minimum_size = Style.v(24,24)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet_row.add_child(coin)
	_wallet = Style.display_label("₹ 0", 21, Style.INK)
	wallet_row.add_child(_wallet)
	metrics.add_child(wallet_chip)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	metrics.add_child(gap)
	_best = Style.button("BEST 0",false,"podium",Style.PAPER)
	_best.name = "BestRecords"
	_best.add_theme_font_override("font", Style.SHOW_FONT)
	_best.add_theme_font_size_override("font_size", Style.u(19))
	_best.add_theme_color_override("icon_normal_color",Style.INK)
	_best.pressed.connect(func(): records_requested.emit())
	metrics.add_child(_best)
	var settings := Style.button("",false,"cog",Style.SKY)
	settings.name = "Settings"
	settings.tooltip_text = "Settings"
	settings.pressed.connect(func(): settings_requested.emit())
	metrics.add_child(settings)
	var game_title := StationTitle.new()
	game_title.name = "GameTitle"
	_home.add_child(game_title)
	var board := PanelContainer.new()
	_station_board = board
	board.name = "StationBoard"
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sign := Style.box(Style.INK, 6, 4, Style.GOLD)
	sign.content_margin_left = Style.u(12)
	sign.content_margin_right = Style.u(12)
	board.add_theme_stylebox_override("panel", sign)
	_home.add_child(board)
	var names := HBoxContainer.new()
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.add_theme_constant_override("separation", Style.u(9))
	board.add_child(names)
	_station_local = Style.label("", 16, Style.GOLD)
	_station_local.add_theme_font_override("font", Style.HINDI_FONT)
	names.add_child(_station_local)
	names.add_child(Style.label("•", 14, Style.GOLD))
	_station = Style.display_label("", 18, Style.PAPER)
	names.add_child(_station)
	board.hide()
	_home.add_child(Style.spacer())
	var run_button := Style.button("TAP TO RUN", true,"next",Style.GREEN)
	_run_button = run_button
	run_button.name = "TapToRun"
	run_button.custom_minimum_size.y = Style.u(72)
	run_button.custom_minimum_size.x = Style.u(313)
	run_button.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	run_button.add_theme_font_size_override("font_size", Style.u(35))
	run_button.add_theme_constant_override("icon_max_width",Style.u(30))
	run_button.pressed.connect(func(): start_requested.emit())
	_home.add_child(run_button)
	var actions := HBoxContainer.new()
	actions.name = "RunnerAndStory"
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", Style.u(8))
	_home.add_child(actions)
	_runner_shortcut = Style.button("",false,"user",Style.PAPER)
	_runner_shortcut.name = "EquippedRunner"
	_runner_shortcut.custom_minimum_size.x = Style.u(129)
	_runner_shortcut.add_theme_constant_override("icon_max_width",Style.u(32))
	_runner_shortcut.tooltip_text = "Change runner"
	_runner_shortcut.pressed.connect(func(): characters_requested.emit())
	_runner_shortcut.hide()
	actions.add_child(_runner_shortcut)
	var replay := Style.button("Replay Story",false,"reload",Style.PAPER)
	replay.name = "ReplayStory"
	replay.custom_minimum_size.x = Style.u(169)
	replay.pressed.connect(func(): replay_story_requested.emit())
	actions.add_child(replay)
	_map_shortcut=Style.button("RAIL MAP",false,"flag",Style.GOLD)
	_map_shortcut.name="RailMap"
	_map_shortcut.pressed.connect(func(): rail_map_requested.emit())
	_map_shortcut.visible=Chapters.enabled()
	actions.add_child(_map_shortcut)
	_inventory = HBoxContainer.new()
	_inventory.name = "InventoryActions"
	_inventory.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inventory.add_theme_constant_override("separation",Style.u(8))
	_inventory.alignment=BoxContainer.ALIGNMENT_CENTER
	_home.add_child(_inventory)
	_headstart_button = Style.button("HEADSTART",false,"next",Style.SKY)
	_headstart_button.name = "Headstart"
	_headstart_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_headstart_button.pressed.connect(func(): headstart_requested.emit())
	_inventory.add_child(_headstart_button)
	_headstart_button.hide()
	_gifts_button = Style.button("GIFTS",false,"star",Style.NAVY_LIGHT)
	_gifts_button.name = "Gifts"
	_gifts_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_gifts_button.pressed.connect(func(): gifts_requested.emit())
	_inventory.add_child(_gifts_button)
	_gifts_button.hide()
	_inventory.hide()
	# Compact counted utility actions leave the live character stage and CTA clear.
	_home.move_child(_inventory,run_button.get_index())
	var nav := GridContainer.new()
	nav.name = "BottomNavigation"
	nav.columns = 4
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav.add_theme_constant_override("h_separation",Style.u(8))
	nav.add_theme_constant_override("v_separation",Style.u(6))
	_home.add_child(nav)
	# Four icon-first navigation tiles preserve the live-stage center.
	for route in [
		["Characters","users",Style.NAVY_LIGHT,"characters"],
		["Shop","shopping-cart",Style.NAVY_LIGHT,"shop"],
		["Missions","flag",Style.NAVY_LIGHT,"missions"],
		["Records","podium",Style.NAVY_LIGHT,"records"]
	]:
		var button := Style.nav_button(route[0],route[1],route[2])
		button.name=String(route[0])
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var destination:String=String(route[3])
		button.pressed.connect(func(): _home_route(destination))
		nav.add_child(button)
		if destination == "missions":
			_mission_count = Style.label("", 11, Style.INK, HORIZONTAL_ALIGNMENT_CENTER)
			_mission_count.name = "CompletedGoals"
			_mission_count.add_theme_stylebox_override("normal", Style.box(Style.GOLD, 9, 3))
			button.add_child(_mission_count)
			_mission_count.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			_mission_count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			_mission_count.offset_right = -Style.u(3)
			_mission_count.offset_top = Style.u(3)
			_mission_count.hide()

func set_home_context(station: Dictionary, outfit: String, completed: int) -> void:
	_station.text = station.name
	_station_local.text = station.hindi
	_station_board.show()
	var runner := Catalog.skin(outfit)
	_runner_shortcut.visible = runner != null
	if runner != null:
		_runner_shortcut.text = runner.character_id.capitalize()
		_runner_shortcut.icon = runner.portrait_icon
		_runner_shortcut.accessibility_name = "Change runner, currently " + runner.display_name
	_mission_count.text = "%d/%d" % [completed, Goals.GOALS.size()]
	_mission_count.visible = completed > 0

func _home_route(destination:String) -> void:
	match destination:
		"characters": characters_requested.emit()
		"shop": shop_requested.emit()
		"missions": missions_requested.emit()
		"records": records_requested.emit()

func _build_modal() -> void:
	_modal_layer = CenterContainer.new()
	_modal_layer.name = "Modal"
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe.add_child(_modal_layer)
	_card = Style.panel("SummaryCard", Style.PAPER, 24, 18,Style.GOLD)
	# Width must remain below logical portrait safe width, including side margins.
	_card.custom_minimum_size.x = Style.u(338)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(_card)

	var body := VBoxContainer.new()
	body.name = "CardBody"
	body.add_theme_constant_override("separation", Style.u(10))
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(body)
	_title = Style.display_label("PHONE RECOVERED", 29, Style.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	_title.name = "Title"
	_title.add_theme_color_override("font_outline_color",Style.INK)
	_title.add_theme_constant_override("outline_size",Style.u(2))
	_title.custom_minimum_size.y = Style.u(46)
	_title.add_theme_stylebox_override("normal",Style.arcade_box("title-ribbon",8))
	body.add_child(_title)
	_new_best = Style.label("★ NEW HIGH SCORE!", 16, Style.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_new_best.name = "NewBest"
	_new_best.add_theme_stylebox_override("normal",Style.arcade_box("button-gold",6))
	body.add_child(_new_best)
	_score = Style.display_label("", 40, Style.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_score.name = "RunScore"
	body.add_child(_score)
	_score.hide()
	_medal=TextureRect.new()
	_medal.name="ResultMedal"
	_medal.texture=preload("res://assets/ui/original_gear/medal.svg")
	_medal.custom_minimum_size=Style.v(0,64)
	_medal.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_medal.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_medal.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body.add_child(_medal)
	_medal.hide()
	_summary = Style.label("Distance  0 m\nCoins  ₹ 0", 20, Style.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_summary.name = "Summary"
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary.add_theme_stylebox_override("normal",Style.box(Color("#E4F1F8"),10,10,Style.SUBTLE))
	body.add_child(_summary)
	_notice = Style.label("",14,Color("#9D2828"),HORIZONTAL_ALIGNMENT_CENTER)
	_notice.name = "Notice"
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_notice)
	_notice.hide()
	_settings_scroll=ScrollContainer.new()
	_settings_scroll.name="SettingsScroll"
	_settings_scroll.custom_minimum_size=Style.v(250,300)
	_settings_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_settings_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_child(_settings_scroll)
	_settings_stack = VBoxContainer.new()
	_settings_stack.name = "AudioSettings"
	_settings_stack.add_theme_constant_override("separation",Style.u(6))
	_settings_scroll.add_child(_settings_stack)
	_settings_stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_music_toggle = CheckButton.new()
	_music_toggle.name = "Music"
	_music_toggle.text = "BGM • Music"
	_music_toggle.custom_minimum_size.y = Style.u(48)
	_music_toggle.add_theme_font_size_override("font_size", Style.u(16))
	for theme_key in ["font_color","font_pressed_color","font_hover_color","font_hover_pressed_color","font_focus_color"]:
		_music_toggle.add_theme_color_override(theme_key,Style.INK)
	_skin_toggle(_music_toggle)
	_music_toggle.toggled.connect(func(enabled): audio_setting_changed.emit("music",enabled))
	_section("SOUND")
	_settings_stack.add_child(_music_toggle)
	_effects_toggle = CheckButton.new()
	_effects_toggle.name = "Effects"
	_effects_toggle.text = "Sound effects"
	_effects_toggle.custom_minimum_size.y = Style.u(48)
	_effects_toggle.add_theme_font_size_override("font_size", Style.u(16))
	for theme_key in ["font_color","font_pressed_color","font_hover_color","font_hover_pressed_color","font_focus_color"]:
		_effects_toggle.add_theme_color_override(theme_key,Style.INK)
	_skin_toggle(_effects_toggle)
	_effects_toggle.toggled.connect(func(enabled): audio_setting_changed.emit("effects",enabled))
	_add_volume("Music volume","music_volume")
	_settings_stack.add_child(_effects_toggle)
	for toggle in [_music_toggle,_effects_toggle]:
		toggle.add_theme_stylebox_override("focus",Style.box(Color.TRANSPARENT,10,0,Style.GOLD))
	_add_volume("Effects volume","effects_volume")
	_add_toggle("Character voices","voices")
	_add_volume("Voice volume","voice_volume")
	_section("DISPLAY & CONTROLS")
	_add_option("Graphics quality","graphics_quality",["Low","Medium","High"],["low","medium","high"])
	_add_option("Subtitles","subtitles",["Off","English","Hindi"],["off","english","hindi"])
	_add_toggle("Haptic feedback","haptics")
	_settings_replay=Style.button("REPLAY STORY",false,"reload",Style.NAVY_LIGHT)
	_settings_replay.name="ReplayStoryFromSettings"
	_settings_replay.pressed.connect(func():
		if _screen=="settings" and not _settings_from_pause: replay_story_requested.emit())
	_settings_stack.add_child(_settings_replay)
	_credits_button = Style.button("CREDITS",false,"star",Style.SKY)
	_credits_button.name = "Credits"
	_credits_button.pressed.connect(_show_credits)
	_settings_stack.add_child(_credits_button)
	_settings_scroll.hide()
	_settings_stack.hide()

	_pause_settings = Style.button("SETTINGS",false,"cog",Style.SKY)
	_pause_settings.name = "PauseSettings"
	_pause_settings.pressed.connect(func(): settings_requested.emit())
	body.add_child(_pause_settings)
	_pause_settings.hide()
	_pause_restart=Style.button("RESTART RUN",false,"reload",Style.SKY)
	_pause_restart.name="PauseRestart"
	_pause_restart.pressed.connect(func(): restart_requested.emit())
	body.add_child(_pause_restart)
	_pause_restart.hide()

	_credits_stack = VBoxContainer.new()
	_credits_stack.name = "CreditsBody"
	_credits_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_credits_stack)
	_credits_scroll = ScrollContainer.new()
	_credits_scroll.name = "Scroll"
	_credits_scroll.custom_minimum_size = Style.v(250,300)
	_credits_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_credits_scroll.focus_mode = Control.FOCUS_ALL
	_credits_stack.add_child(_credits_scroll)
	var credits := RichTextLabel.new()
	credits.name = "Sources"
	credits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	credits.scroll_active = false
	credits.fit_content = true
	credits.add_theme_font_size_override("normal_font_size",Style.u(14))
	credits.add_theme_color_override("default_color",Style.INK)
	credits.text = "DEVELOPMENT\nInzy · Indian Subway Runner\n\nPLAYBACK AND UI\nRobot Farm — BaDoink, CC0\nKenney Game Icons, CC0\nGDevelop Gumdrop UI, CC0\nSkateboard — Delapouite, Jetpack — Lorc, game-icons.net, CC BY 3.0 (recolored transparent icons)\nNunito and Barlow Condensed, SIL OFL 1.1\nPlayable runner roster (adapted geometry, new wardrobe palettes, PBR and retargeted animation) — CC BY 4.0: creativecommons.org/licenses/by/4.0/\nNodeaxis Interactive: Indian Teenager (sketchfab.com/3d-models/indian-teenager-b2804b40f671431ca7b5cc53b239175e), Woman in Hoodie (sketchfab.com/3d-models/indian-teenager-woman-in-hoodie-3cffef3bcde9469aa3d1ad36755b363c), Indian Teen In Shorts Female (sketchfab.com/3d-models/indian-teen-in-shorts-female-a9e39f6c8e214776a02bfce983ec093f), Modern Indian Woman 2 (sketchfab.com/3d-models/modern-indian-woman-2-1ab2e8ecceee4e6e897f8fddb17d2b02).\nAarav source: rohitkashyap88593, Indian 3d boy (sketchfab.com/3d-models/indian-3d-boy-dfc451b66a8045a98dcc8297ef3282b1). Kabir source: ankitanimationstudio, Ankit Avatar (sketchfab.com/3d-models/ankit-avatar-rigged-high-quality-boy-character-47534fbc2c5f438b954ee18e6dc3573e). Avaturn (avaturn.me) source avatars modified for fictional characters.\nMakeHuman Community rig assets · CC0\nRohan commuter — Microsoft Rocketbox © Microsoft 2020, MIT (adapted Male_Adult_10; full notice in assets/models/rocketbox/LICENSE.md)\nPhone — smallbigsquare, Poly Pizza, CC0\nQuaternius animations, CC0\n\nFIELD AND FOLEY\nRailway PA — chhavi, CC BY 4.0, edited excerpt: freesound.org/people/chhavi/sounds/471832/\nTrain wheels — chhavi, CC0\nGravel — Nox_Sound, CC0\nMetal footsteps — RFCaldas, CC0\nJadavpur station — Sukanta Majumdar, Public Domain Mark 1.0\nSparrow — Gypsypkd, public domain\nTrain horn — HarveyHenkelmann, CC0\nCoin — Mediasaur, CC0\nRoll — Joao_Janz, CC0\nUI click — DeWildAshDev, CC0\nImpact — DeqstersLab, CC0\nBreath — darranambler, CC0\nCloth — brandondelehoy, CC0\nReaction — bolkmar, CC0\nNight ambience — prabuddhamukhopadhyay, Public Domain Mark 1.0\nTruck pass — AdrianoAnjos, CC0\nIndian market — florianreichelt, CC0\nMagnet foley — FOSSarts, CC0 (transformer recording)\nSplash — original generated illustration, not gameplay screenshot\n\nFull source, changes and license records are provided in the in-app asset notices and private project documentation."
	if RosterV19.verified_ready():
		var old_start:=credits.text.find("Playable runner roster")
		var old_end:=credits.text.find("Phone —")
		if old_start>=0 and old_end>old_start:
			credits.text=credits.text.substr(0,old_start)+"32 original fictional characters — Indian Subway Runner project. Independently modeled and rigged in Blender from original concept references. Offline authoring: TripoSR (MIT) and Google MediaPipe landmark tools. Existing game motion clips retargeted. No third-party finished avatar included in this roster.\n"+credits.text.substr(old_end)
	credits.text += "\n\nMICROSOFT ROCKETBOX FULL LICENSE\n" + """MIT License

Copyright (c) 2020 Microsoft

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE."""
	_credits_scroll.add_child(credits)
	_credits_stack.hide()

	var gift_area := Control.new()
	gift_area.name = "GiftReveal"
	gift_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gift_area.custom_minimum_size = Style.v(0, 84)
	body.add_child(gift_area)
	_gift_label = GiftVisual.new()
	_gift_label.name = "AnimatedGift"
	_gift_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gift_area.add_child(_gift_label)
	_gift_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_burst = Control.new()
	_burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gift_area.add_child(_burst)
	_burst.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 8:
		var sparkle := Style.label("✦", 22, Style.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		sparkle.name = "Spark%d" % i
		sparkle.custom_minimum_size = Style.v(26, 30)
		_burst.add_child(sparkle)
		sparkle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		sparkle.hide()
		_sparkles.append(sparkle)
	_reward_label = Style.label("", 19, Style.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_reward_label.name = "Reward"
	_reward_label.add_theme_stylebox_override("normal",Style.box(Style.SKY,12,8))
	_reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_reward_label)
	_gift_button = Style.button("OPEN MYSTERY BOX", true,"",Style.GOLD)
	_gift_button.name = "OpenBox"
	_gift_button.pressed.connect(_on_open_box)
	body.add_child(_gift_button)
	_continue_button = Style.button("CONTINUE", true,"check",Style.GOLD)
	_continue_button.name = "AcknowledgeReward"
	_continue_button.pressed.connect(func():
		if _gift_phase == "revealed":
			_continue_button.disabled = true
			reward_acknowledged.emit())
	body.add_child(_continue_button)
	_continue_button.hide()
	_action_button = Style.button("PLAY AGAIN", true,"reload",Style.GREEN)
	_action_button.name = "PrimaryAction"
	_action_button.add_theme_font_size_override("font_size",Style.u(22))
	_action_button.custom_minimum_size.y = Style.u(54)
	_action_button.pressed.connect(func():
		if _screen in ["pause","settings","credits"]:
			handle_back()
		elif _screen == "results" and _gift_phase == "idle":
			if _save_failed:
				retry_save_requested.emit()
			elif _gifts_only:
				home_requested.emit()
			else:
				play_again_requested.emit())
	body.add_child(_action_button)
	_home_button = Style.button("HOME",false,"home",Style.PAPER)
	_home_button.name = "ReturnHome"
	_home_button.pressed.connect(func():
		if can_leave():
			home_requested.emit())
	body.add_child(_home_button)

func _cancel_gift_motion() -> void:
	if _celebration_tween != null and _celebration_tween.is_valid(): _celebration_tween.kill()
	if is_instance_valid(_celebration): _celebration.hide()
	if _gift_tween != null and _gift_tween.is_valid():
		_gift_tween.kill()
	_gift_phase = "idle"
	_continue_button.hide()
	_continue_button.disabled = false
	_home_button.disabled = false
	_gift_label.rotation = 0.0
	_gift_label.scale = Vector2.ONE
	for sparkle in _sparkles:
		sparkle.hide()

func update_home(wallet: int,best: int,headstarts: int,pending: int) -> void:
	_wallet.text = "₹ %d" % maxi(0,wallet)
	_best.text = "BEST %d" % maxi(0,best)
	set_headstarts(headstarts)
	set_pending_gifts(pending)

func show_home(wallet: int, best: int) -> void:
	_cancel_gift_motion()
	_screen = "home"
	_save_failed = false
	_gifts_only = false
	_wallet.text = "₹ %d" % maxi(0, wallet)
	_best.text = "BEST %d" % maxi(0, best)
	_home.show()
	_scrim.hide()
	_modal_layer.hide()
	show()
	_focus(_run_button)

# Optional inventory projection: root consumes a headstart only after commit.
func set_headstarts(count: int) -> void:
	_headstart_button.visible = count > 0
	_headstart_button.text = "HEADSTART (%d)" % maxi(count, 0)
	_inventory.visible = _headstart_button.visible or _gifts_button.visible

func set_pending_gifts(count: int) -> void:
	_gifts_button.visible = count > 0
	_gifts_button.text = "GIFTS (%d)" % maxi(count,0)
	_inventory.visible = _headstart_button.visible or _gifts_button.visible

func show_results(distance: float, coins: int, new_best: bool, pending: int, score: int = -1) -> void:
	_cancel_gift_motion()
	_screen = "results"
	_save_failed = false
	_gifts_only = false
	_pending = maxi(0, pending)
	_home.hide()
	_scrim.show()
	_modal_layer.show()
	_title.text = "PHONE RECOVERED"
	_summary.show()
	_action_button.icon = Style.LegacyIcons.icon("reload")
	_new_best.visible = new_best
	_medal.visible = new_best
	if new_best:
		_celebration.show()
		_celebration.modulate.a = 0.0
		_celebration_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_celebration_tween.tween_property(_celebration,"modulate:a",1.0,0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_summary.text = "Distance  %d m\nCoins  ₹ %d" % [roundi(maxf(distance, 0.0)), maxi(0, coins)]
	_score.visible = score >= 0
	_score.text = "SCORE   %d" % score if score >= 0 else ""
	_score.add_theme_font_size_override("font_size", Style.u(32 if score >= 10000000 else 40))
	_settings_scroll.hide()
	_settings_stack.hide()
	_pause_settings.hide()
	_pause_restart.hide()
	_credits_stack.hide()
	set_notice("")
	_home_button.text = "HOME"
	_home_button.add_theme_stylebox_override("normal",Style.button_box(Style.PAPER))
	_home_button.add_theme_stylebox_override("hover",Style.button_box(Style.PAPER))
	_home_button.add_theme_stylebox_override("pressed",Style.button_box(Style.PAPER,true))
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color"]: _home_button.add_theme_color_override(key,Style.INK)
	_home_button.show()
	_reward_label.hide()
	_gift_label.set_opened(false)
	_gift_label.get_parent().visible = _pending > 0
	_gift_button.visible = _pending > 0
	_gift_button.disabled = false
	_gift_button.text = "OPEN BOX  (%d)" % _pending
	_action_button.text = "PLAY AGAIN"
	_action_button.disabled = false
	show()
	_focus(_action_button)

## Saved inventory may be opened without pretending a new run happened.
func show_gifts(pending: int) -> void:
	show_results(0,0,false,pending)
	_gifts_only = true
	_title.text = "MYSTERY BOXES"
	_action_button.icon = Style.LegacyIcons.icon("arrow-left")
	_summary.text = "Open boxes earned on your runs."
	_action_button.text = "BACK HOME"
	_home_button.hide()

## The root owns the pending run transaction. Never discard a failed finish.
func set_save_failed(failed: bool) -> void:
	if _screen != "results":
		return
	_save_failed = failed
	if failed:
		if _celebration_tween != null and _celebration_tween.is_valid(): _celebration_tween.kill()
		_celebration.hide()
		_new_best.hide()
		_medal.hide()
	_action_button.icon = Style.LegacyIcons.icon("arrow-left" if _gifts_only and not failed else "reload")
	_action_button.text = "RETRY SAVE" if failed else ("BACK HOME" if _gifts_only else "PLAY AGAIN")
	_action_button.disabled = _gift_phase != "idle"
	_gift_button.disabled = failed or _pending<=0 or _gift_phase!="idle"
	_home_button.disabled = failed or _gift_phase!="idle"
	set_notice("Progress could not be saved. Retry before leaving." if failed else "")
	if failed:
		_focus(_action_button)

func _section(title: String) -> void:
	var heading := Style.display_label(title, 17, Style.NAVY_LIGHT)
	_settings_stack.add_child(heading)

func _skin_toggle(control:CheckButton)->void:
	for key in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		control.add_theme_color_override(key,Style.INK)
	control.add_theme_font_override("font",Style.BODY_FONT)
	control.accessibility_name=control.text
	control.add_theme_icon_override("checked",preload("res://assets/ui/arcade/toggle-on.png"))
	control.add_theme_icon_override("unchecked",preload("res://assets/ui/arcade/toggle-off.png"))

func _add_volume(label:String,key:String)->void:
	var row:=VBoxContainer.new()
	var heading:=HBoxContainer.new()
	var title:=Style.label(label,14,Style.INK)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	var percentage:=Style.display_label("100%",14,Style.NAVY_LIGHT)
	heading.add_child(percentage)
	row.add_child(heading)
	var slider:=HSlider.new()
	slider.name=key
	slider.min_value=0
	slider.max_value=100
	slider.step=5
	slider.custom_minimum_size.y=Style.u(40)
	# HSlider uses StyleBox.get_minimum_size().y as the draw height.
	# Zero vertical content margins make the track and fill invisible even though the thumb renders.
	var track:=Style.arcade_box("slider-track",0)
	var fill:=Style.arcade_box("slider-fill",0)
	for side in [SIDE_TOP,SIDE_BOTTOM]:
		track.set_content_margin(side,Style.u(8))
		fill.set_content_margin(side,Style.u(6))
	slider.add_theme_stylebox_override("slider",track)
	slider.add_theme_stylebox_override("grabber_area",fill)
	slider.add_theme_stylebox_override("grabber_area_highlight",fill)
	slider.add_theme_icon_override("grabber",preload("res://assets/ui/arcade/slider-thumb.png"))
	slider.add_theme_icon_override("grabber_highlight",preload("res://assets/ui/arcade/slider-thumb.png"))
	slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	slider.set_meta("percentage_label",percentage)
	slider.value_changed.connect(func(value:float): percentage.text="%d%%"%roundi(value))
	slider.drag_ended.connect(func(changed:bool):
		if changed: preference_changed.emit(key,int(slider.value)))
	slider.gui_input.connect(func(event:InputEvent):
		if event is InputEventKey and not event.pressed:
			preference_changed.emit(key,int(slider.value)))
	row.add_child(slider)
	_settings_stack.add_child(row)
	_preference_controls[key]=slider
func _add_toggle(label:String,key:String)->void:
	var control:=CheckButton.new()
	control.name=key
	control.text=label
	control.custom_minimum_size.y=Style.u(48)
	control.add_theme_color_override("font_color",Style.INK)
	_skin_toggle(control)
	control.toggled.connect(func(enabled:bool): preference_changed.emit(key,enabled))
	_settings_stack.add_child(control)
	_preference_controls[key]=control
func _add_option(label:String,key:String,names:Array,values:Array)->void:
	_settings_stack.add_child(Style.label(label,14,Style.INK))
	var control:=OptionButton.new()
	control.name=key
	control.custom_minimum_size.y=Style.u(48)
	control.add_theme_font_override("font",Style.BODY_FONT)
	control.add_theme_font_size_override("font_size",Style.u(15))
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		control.add_theme_color_override(state,Style.INK)
	control.add_theme_stylebox_override("normal",Style.arcade_box("button-paper",8))
	control.add_theme_stylebox_override("hover",Style.arcade_box("button-paper",8))
	control.add_theme_stylebox_override("pressed",Style.arcade_box("button-paper-pressed",8))
	control.add_theme_stylebox_override("focus",Style.box(Color.TRANSPARENT,12,8,Style.GOLD))
	for value:String in names: control.add_item(value)
	control.set_meta("values",values)
	control.item_selected.connect(func(index:int): preference_changed.emit(key,values[index]))
	_settings_stack.add_child(control)
	_preference_controls[key]=control
func refresh_preferences(values:Dictionary)->void:
	for key:String in _preference_controls:
		if not values.has(key): continue
		var control:Control=_preference_controls[key]
		if control is Slider:
			control.set_value_no_signal(float(values[key]))
			var percentage:Label=control.get_meta("percentage_label")
			percentage.text="%d%%"%int(values[key])
		elif control is CheckButton: control.set_pressed_no_signal(bool(values[key]))
		elif control is OptionButton:
			var index:int=control.get_meta("values").find(values[key])
			if index>=0: control.select(index)

func show_pause(music: bool = true,effects: bool = true,notice: String = "") -> void:
	_show_settings_panel(false,music,effects,notice)

func set_pause_stats(score: int, distance: float, coins: int, in_story: bool) -> void:
	if in_story:
		_summary.text = "Story paused"
		return
	_score.text = "SCORE   %d" % score
	_score.add_theme_font_size_override("font_size", Style.u(32 if score >= 10000000 else 40))
	_score.show()
	_summary.text = "%d m     •     ₹ %d" % [floori(distance), coins]

func show_settings(music: bool,effects: bool,notice: String = "",from_pause: bool = false) -> void:
	_settings_from_pause = from_pause
	_settings_notice = notice
	_show_settings_panel(true,music,effects,notice)

func _show_settings_panel(home_settings: bool,music: bool,effects: bool,notice: String) -> void:
	_cancel_gift_motion()
	_screen = "settings" if home_settings else "pause"
	_save_failed = false
	_gifts_only = false
	_home.hide()
	_scrim.show()
	_modal_layer.show()
	_title.text = "SETTINGS" if home_settings else "PAUSED"
	_new_best.hide()
	_medal.hide()
	_score.hide()
	_summary.visible = not home_settings
	_summary.text = "Catch your breath."
	_action_button.icon = Style.LegacyIcons.icon("arrow-left" if home_settings else "next")
	if home_settings:
		_settings_scroll.set_deferred("scroll_vertical", 0)
	_credits_stack.hide()
	_settings_scroll.visible=home_settings
	_settings_stack.visible = home_settings
	_settings_replay.visible=home_settings and not _settings_from_pause
	_pause_settings.visible = not home_settings
	_pause_restart.visible=not home_settings
	_music_toggle.set_pressed_no_signal(music)
	_effects_toggle.set_pressed_no_signal(effects)
	set_notice(notice)
	_home_button.text = "END RUN & HOME"
	_home_button.add_theme_stylebox_override("normal",Style.button_box(Style.TERRACOTTA))
	_home_button.add_theme_stylebox_override("hover",Style.button_box(Style.TERRACOTTA))
	_home_button.add_theme_stylebox_override("pressed",Style.button_box(Style.TERRACOTTA,true))
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color"]: _home_button.add_theme_color_override(key,Style.PAPER)
	_home_button.visible = not home_settings
	_gift_label.get_parent().hide()
	_reward_label.hide()
	_gift_button.hide()
	_action_button.disabled = false
	_action_button.text = "BACK TO PAUSE" if home_settings and _settings_from_pause else ("BACK" if home_settings else "RESUME")
	show()
	_focus(_music_toggle if home_settings else _action_button)

func _show_credits() -> void:
	if _screen!="settings":
		return
	_settings_notice = _notice.text
	_screen = "credits"
	_title.text = "CREDITS"
	_summary.show()
	_summary.text = "The people and assets behind the game."
	_settings_scroll.hide()
	_settings_stack.hide()
	_pause_settings.hide()
	_pause_restart.hide()
	_credits_stack.show()
	_credits_scroll.set_deferred("scroll_vertical",0)
	_action_button.text = "BACK TO SETTINGS"
	set_notice("")
	_focus(_action_button)

## Root calls this before legacy Escape/Android Back handling.
## A blocked reward/save consumes Back but cannot abandon its receipt.
func handle_back() -> bool:
	if not is_visible_in_tree() or _screen=="home":
		return false
	if _screen=="credits":
		show_settings(_music_toggle.button_pressed,_effects_toggle.button_pressed,_settings_notice,_settings_from_pause)
	elif _screen in ["pause","settings"]:
		resume_requested.emit()
	elif _screen=="results" and can_leave():
		home_requested.emit()
	return true

func _focus(target: Control) -> void:
	# Layout/visibility may settle next frame; never focus a hidden or disabled control.
	if target==null:
		return
	call_deferred("_apply_focus",target)

func _apply_focus(target: Control) -> void:
	if is_instance_valid(target) and target.is_visible_in_tree() and (not target is BaseButton or not (target as BaseButton).disabled):
		target.grab_focus()

func set_notice(text: String) -> void:
	_notice.text = text
	_notice.visible = not text.is_empty()

func can_leave() -> bool:
	return _gift_phase == "idle" and not _save_failed

func current_screen() -> String:
	return _screen

func _on_open_box() -> void:
	if _screen != "results" or _save_failed or _pending <= 0 or _gift_phase != "idle":
		return
	_gift_phase = "opening"
	_gift_button.disabled = true
	_action_button.disabled = true
	_home_button.disabled = true
	_reward_label.hide()
	_gift_label.set_opened(false)
	_gift_label.pivot_offset = _gift_label.size * 0.5
	_gift_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	for step in [-0.14, 0.14, -0.12, 0.12, 0.0]:
		_gift_tween.tween_property(_gift_label, "rotation", step, 0.055)
	_gift_tween.tween_property(_gift_label, "scale", Vector2(1.18, 1.18), 0.09)
	_gift_tween.tween_callback(func():
		_gift_phase = "awaiting"
		open_box_requested.emit())

## The root must persist reward before invoking this method. Empty dictionary means
## save failure; keep pending unchanged and allow retry.
func show_reward(reward: Dictionary, pending: int) -> void:
	if _screen != "results" or _save_failed or _gift_phase not in ["awaiting", "idle"]:
		return
	_pending = maxi(0, pending)
	_gift_label.rotation = 0.0
	_gift_label.scale = Vector2.ONE
	_reward_label.show()
	if reward.is_empty():
		_action_button.disabled = false
		_home_button.disabled = false
		_reward_label.text = "Unable to save reward. Try again."
		_gift_phase = "idle"
		_gift_button.visible = _pending > 0
		_gift_button.disabled = _pending == 0
		return
	var amount := maxi(0, int(reward.get("amount", 0)))
	var kind := String(reward.get("kind", reward.get("type", "")))
	match kind:
		"coins", "coin":
			_reward_label.text = "₹ %d COINS!" % amount
		"skin_tokens", "skin_token", "tokens":
			_reward_label.text = "%d SKIN TOKENS!" % amount
		"headstart", "headstart_boost", "headstarts":
			_reward_label.text = "%d HEADSTARTS!" % amount
		_:
			_reward_label.text = String(reward.get("label", "REWARD SAVED!"))
	_gift_phase = "revealed"
	_gift_label.get_parent().show()
	_gift_label.set_opened(true)
	_gift_button.hide()
	_gift_button.disabled = true
	_continue_button.show()
	_continue_button.disabled = false
	_action_button.disabled = true
	_home_button.disabled = true
	_focus(_continue_button)
	_gift_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_gift_tween.set_parallel(true)
	for i in _sparkles.size():
		var sparkle := _sparkles[i]
		var origin := _burst.size * 0.5 - sparkle.size * 0.5
		sparkle.position = origin
		sparkle.modulate.a = 1.0
		sparkle.show()
		var direction := Vector2.RIGHT.rotated(TAU * float(i) / float(_sparkles.size()))
		_gift_tween.tween_property(sparkle, "position", origin + direction * float(Style.u(45)), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_gift_tween.tween_property(sparkle, "modulate:a", 0.0, 0.28)
	_gift_tween.chain().tween_callback(func():
		for sparkle in _sparkles:
			sparkle.hide()
		)

## Root calls this only after the durable economy acknowledgement has returned.
func acknowledge_reward(success: bool) -> void:
	if _gift_phase != "revealed":
		return
	if not success:
		_reward_label.text = "Your reward is saved. Continue to dismiss."
		_continue_button.disabled = false
		_focus(_continue_button)
		return
	_cancel_gift_motion()
	_reward_label.hide()
	_gift_label.set_opened(false)
	_gift_label.get_parent().visible = _pending > 0
	_gift_button.visible = _pending > 0
	_gift_button.text = "OPEN ANOTHER  (%d)" % _pending
	_gift_button.disabled = false
	_action_button.disabled = false
	_focus(_gift_button if _pending>0 else _action_button)
