extends Control
## Warm catalogue viewport; only the selected actor is visible/processing.
## Economies and purchases remain owned by the game/store, never this menu.
const Style = preload("res://scripts/ui/arcade_shell_theme.gd")
const Goals = preload("res://scripts/ui/mission_progress.gd")
const Icons = preload("res://scripts/ui/arcade_theme.gd")
const Store = preload("res://scripts/save/progress_store.gd")
const Finish = preload("res://scripts/world/character_finish.gd")
const GearCatalog=preload("res://scripts/world/gear_catalog.gd")
const GearArt=preload("res://scripts/world/powerup_art.gd")
const SkinCatalog = preload("res://scripts/world/skin_catalog.gd")
const RosterV19 = preload("res://scripts/world/character_roster_v19.gd")
const Chapters=preload("res://scripts/world/rail_chapter_catalog.gd")
const RailLife=preload("res://scripts/world/rail_life_stage.gd")
const SkinManager = preload("res://scripts/world/skin_manager.gd")
const StoryMotion = preload("res://scripts/world/story_actor_motion.gd")

const MAGNET_COSTS := [250,500,1000,2000,4000]

signal close_requested
signal screen_requested(screen: String)
signal purchase_requested(id: String)
signal selection_requested(id: String)
signal chapter_requested(id:String)
signal retry_requested
signal home_requested
signal clicked
signal magnet_upgrade_requested
signal token_redeem_requested(id: String)
signal board_requested(id:String,buy:bool)

var current := ""
var _state: Dictionary = {}
var _result: Dictionary = {}
var _preview_id := "classic"
var _board_index:=0
var _deck_view:SubViewport
var _deck_visual:MeshInstance3D
var _deck_title:Label
var _deck_status:Label
var _deck_action:Button
var _deck_family:OptionButton
var _deck_palette:OptionButton
var _title: Label
var _back_button: Button
var _nav_buttons: Dictionary = {}
var _wallet: Label
var _notice: Label
var _body: VBoxContainer
var _scroll: ScrollContainer
var _preview_description: Label
var _preview_status: Label
var _preview_index: Label
var _preview_primary: Button
var _preview_camera: Camera3D
var _preview_pedestal: MeshInstance3D
var _preview_arrows: HBoxContainer
var _preview_strip: Control
var _strip_touch := -1
var _strip_mouse := false
var _strip_delta := 0.0
var _focus_shop_id := ""
var _confirm_overlay: Control
var _confirm_safe: MarginContainer
var _confirm_text: Label
var _confirm_accept_button: Button
var _confirm_cancel_button: Button
var _confirm_kind := ""
var _confirm_id := ""
var _confirm_cost := 0
var _confirm_source: Button
var _notice_tween: Tween
var _safe: MarginContainer
var _runner_tabs: Dictionary = {}
var _outfit_tabs: HBoxContainer
var _preview_card: PanelContainer
var _preview: SubViewportContainer
var _preview_world: SubViewport
var _preview_actor: Node3D
var _preview_actors: Dictionary = {}
var _preview_animators: Dictionary = {}
var _preview_library: AnimationLibrary
var _preview_libraries: Dictionary = {}
var _preview_profiles: Dictionary = {}
var _preview_name: Label
var _motion: Tween
var _closing := false
var _preview_touch := -1

func configure() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var backdrop := TextureRect.new()
	backdrop.name = "StageScrim"
	backdrop.texture=Style.STATION_WALL
	backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode=TextureRect.STRETCH_SCALE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	_safe = MarginContainer.new()
	_safe.name = "SafeArea"
	_safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_safe)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",Style.u(8))
	_safe.add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",Style.u(6))
	column.add_child(header)
	var back := Style.button("",false,"arrow-left",Style.SKY)
	_back_button = back
	back.custom_minimum_size = Style.v(50,48)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.tooltip_text = "Back"
	back.pressed.connect(func(): clicked.emit();close_requested.emit())
	header.add_child(back)
	_title = Style.display_label("CHARACTERS",27,Style.PAPER)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.add_theme_color_override("font_outline_color",Style.INK)
	_title.add_theme_constant_override("outline_size",Style.u(2))
	header.add_child(_title)
	var coin_panel := Style.panel("WalletPill",Style.GOLD,15,8)
	header.add_child(coin_panel)
	var coin_row := HBoxContainer.new()
	coin_panel.add_child(coin_row)
	var coin := TextureRect.new()
	coin.texture = preload("res://assets/ui/original_gear/coin.svg")
	coin.custom_minimum_size = Style.v(24,24)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.modulate = Style.WHITE
	coin_row.add_child(coin)
	_wallet = Style.label("0",16)
	coin_row.add_child(_wallet)
	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.name="PageScroll"
	scroll.follow_focus=true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation",Style.u(8))
	scroll.add_child(_body)
	_notice = Style.label("",15,Style.GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.add_theme_color_override("font_outline_color",Style.INK)
	_notice.add_theme_constant_override("outline_size",Style.u(2))
	column.add_child(_notice)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation",Style.u(5))
	column.add_child(nav)
	nav.name = "PageNavigation"
	for row in [["Home","home","home"],["Runners","users","characters"],["Shop","shopping-cart","store"],
			["Missions","flag","missions"],["Records","podium","records"]]:
		var button := Style.nav_button(String(row[0]),String(row[1]),Style.NAVY_LIGHT)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", Style.u(12))
		var destination := String(row[2])
		_nav_buttons[destination] = button
		button.pressed.connect(func():
			clicked.emit()
			if destination=="home":
				home_requested.emit()
			else:
				screen_requested.emit(destination))
		nav.add_child(button)
	# Import/instantiate each authorized skin before run. No allocation on selecting a model.
	_warm_preview()
	_build_confirmation()
	_clear()
	resized.connect(_layout_safe_area)
	_layout_safe_area()
	hide()

func _layout_safe_area() -> void:
	if is_instance_valid(_safe):
		Style.apply_safe_area(self,_safe)
	if is_instance_valid(_confirm_safe):
		Style.apply_safe_area(self,_confirm_safe)

func show_screen(screen: String, data: Dictionary, results: Dictionary = {}) -> void:
	if screen not in ["characters","store","records","results","missions","map"] or (screen=="map" and not Chapters.enabled()):
		return
	_close_confirmation(false)
	var was_visible := visible
	var new_page := current != screen or not visible
	current = screen
	_closing = false
	_state = data.duplicate(true)
	_result = results.duplicate(true)
	_wallet.text = str(int(data.get("coins_wallet",0)))
	_notice.text = ""
	if new_page:
		_preview_id = String(data.get("selected_outfit","classic"))
		_board_index=maxi(0,GearCatalog.index_of(String(data.get("selected_board",GearCatalog.DEFAULT_BOARD))))
		_render()
	show()
	_sync_nav()
	if screen=="store" and not _focus_shop_id.is_empty():
		call_deferred("_scroll_to_skin",_focus_shop_id)
		_focus_shop_id=""
	elif new_page:
		_scroll.set_deferred("scroll_vertical",0)
	if new_page:
		call_deferred("_focus_back")
		if _motion != null:
			_motion.kill()
		_motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if was_visible:
			modulate.a = 1.0
			_body.modulate.a = 0.15
			_motion.tween_property(_body,"modulate:a",1.0,0.20)
		else:
			modulate.a = 0.0
			_body.modulate.a = 1.0
			_motion.tween_property(self,"modulate:a",1.0,0.20)

func refresh(data: Dictionary, notice: String = "") -> void:
	if current.is_empty():
		return
	_state = data.duplicate(true)
	_wallet.text = str(int(data.get("coins_wallet",0)))
	_notice.text = notice
	if not notice.is_empty():
		if _notice_tween!=null and _notice_tween.is_valid():
			_notice_tween.kill()
		_notice.modulate.a=0.4
		_notice_tween=create_tween()
		_notice_tween.tween_property(_notice,"modulate:a",1.0,0.18)
	if current=="characters":
		_preview_id = String(data.get("selected_outfit","classic"))
	_render()
	_sync_nav()
	call_deferred("_focus_back")

func _focus_back() -> void:
	if is_visible_in_tree() and not current.is_empty() and is_instance_valid(_back_button):
		_back_button.grab_focus()

func _sync_nav() -> void:
	for id in _nav_buttons:
		var button := _nav_buttons[id] as Button
		var active: bool = String(id)==current
		button.disabled = active
		if active:
			button.add_theme_stylebox_override("disabled",Style.arcade_box("button-cyan",8))
			button.add_theme_color_override("font_disabled_color",Style.PAPER)
			button.add_theme_color_override("icon_disabled_color",Style.PAPER)

func handle_back() -> bool:
	if is_instance_valid(_confirm_overlay) and _confirm_overlay.visible:
		_close_confirmation(true)
		return true
	if not visible or current.is_empty():
		return false
	close_requested.emit()
	return true

func hide_screen(immediate: bool = false) -> void:
	_close_confirmation(false)
	current = ""
	_closing = true
	if _motion != null:
		_motion.kill()
	if immediate:
		hide()
		_closing = false
		_clear()
		return
	_motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_property(self,"modulate:a",0.0,0.16)
	_motion.tween_callback(func():
		hide()
		_closing = false
		_clear())

func _park_preview() -> void:
	_preview_touch = -1
	_strip_touch=-1
	_strip_mouse=false
	_strip_delta=0.0
	_preview_card.hide()
	_preview_world.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for id in _preview_actors:
		var actor := _preview_actors[id] as Node3D
		actor.hide()
		actor.process_mode = Node.PROCESS_MODE_DISABLED
		var animator := _preview_animators.get(id) as AnimationPlayer
		if animator != null:
			animator.pause()
	_preview_actor = null

func _clear() -> void:
	# Preserve the catalogue, not its rendering load. The viewport is disabled on every other screen.
	for child in _body.get_children():
		if child == _preview_card:
			continue
		_body.remove_child(child)
		child.queue_free()
	if is_instance_valid(_preview_card) and current != "characters":
		_park_preview()

func _render() -> void:
	_clear()
	match current:
		"map":
			_title.text="INDIA BY RAIL"
			_build_chapter_map()
		"characters":
			_title.text = "CHARACTERS"
			_add_text("CHOOSE A RUNNER")
			_build_preview()
			_add_text("RUNNER COLLECTION")
			_build_roster(false)
		"store":
			_title.text = "COIN SHOP"
			_add_text("Spend coins and tokens earned in runs.")
			if not RosterV19.verified_ready():
				_stat_card("star","Skin tokens",str(int(_state.get("skin_tokens",0))))
			elif int(_state.get("skin_tokens",0))>0:
				_stat_card("star","Legacy tokens (not used for new characters)",str(int(_state.get("skin_tokens",0))))
			_stat_card("next","Headstarts",str(int(_state.get("headstarts",0))))
			_add_text("POWER-UPS")
			_magnet_card()
			_add_text("HOVER DECK COLLECTION")
			_build_board_collection()
			_add_text("RUNNER COLLECTION")
			_build_roster(true)
		"records":
			_title.text = "YOUR RECORDS"
			_stat_card("podium","BEST SCORE",str(int(_state.get("best_score",0))))
			_stat_card("flag","BEST DISTANCE","%d m" % int(_state.get("best_distance_m",0)))
			_stat_card("coin","LIFETIME COINS",str(int(_state.get("coins_total",0))))
			_stat_card("reload","RUNS",str(int(_state.get("runs",0))))
			_add_text("EARNED INVENTORY")
			var boxes: Array=_state.get("pending_boxes",[])
			_stat_card("star","UNOPENED BOXES",str(boxes.size()))
			_stat_card("next","HEADSTARTS",str(int(_state.get("headstarts",0))))
		"missions":
			_title.text = "MISSIONS"
			_stat_card("podium", "MILESTONES COMPLETE", "%d / %d" % [Goals.completed(_state), Goals.GOALS.size()])
			for goal in Goals.GOALS:
				_mission_card(goal, int(_state.get(goal.key,0)))
		"results":
			# Legacy callers stay compatible; new game shell owns live result modal.
			_title.text = "PHONE RECOVERED"
			_add_text("The owner recovered the phone. Your earned run results are below.")
			_stat_card("podium","SCORE",str(int(_result.get("score",0))))
			_stat_card("flag","DISTANCE","%d m" % int(_result.get("distance",0)))
			_stat_card("coin","COINS COLLECTED","+%d" % int(_result.get("coins",0)))
			var retry := Style.button("PLAY AGAIN",true,"reload")
			retry.pressed.connect(func(): clicked.emit();retry_requested.emit())
			_body.add_child(retry)

func _build_chapter_map()->void:
	var available:=Chapters.available_ids()
	var unlocked:=Chapters.unlocked_ids(_state,available)
	var selected:=Chapters.selected(_state,available)
	_add_text("%d / %d chapters unlocked • Reach %d m in a new chapter to unlock another."%[unlocked.size(),Chapters.available_ids().size(),Chapters.GOAL_METERS])
	var best:Dictionary=_state.get("chapter_best",{})
	for row in Chapters.ROWS:
		var id:=String(row.id)
		var ready:=available.has(id)
		var open:=unlocked.has(id)
		var panel:=_card()
		panel.name="ChapterCard_"+id
		var box:=VBoxContainer.new()
		box.add_theme_constant_override("separation",Style.u(5))
		panel.add_child(box)
		var heading:=Style.display_label("%s • %s"%[id,row.landmark],19,Style.INK)
		heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		box.add_child(heading)
		var subtitle:=Style.label(String(row.title)+" • "+String(row.region),14,Style.INK)
		subtitle.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		box.add_child(subtitle)
		var meters:=int(best.get(id,0))
		var status:Label=Style.label(("Best %d m / %d m"%[meters,Chapters.GOAL_METERS]) if open else ("LOCKED • Complete another chapter" if ready else "NOT AVAILABLE YET"),15,Style.INK)
		status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		box.add_child(status)
		var b:=Style.button("SELECTED" if id==selected else ("SELECT ROUTE" if open else "LOCKED"),open,"flag" if open else "lock",Style.GOLD if open else Style.NAVY_LIGHT)
		b.name="SelectChapter_"+id
		b.disabled=not open or id==selected
		b.pressed.connect(func():clicked.emit();chapter_requested.emit(id))
		box.add_child(b)
		if id==selected and open:
			var cards:=RailLife.available_cards(id)
			if not cards.is_empty():
				var preview:=Style.button("LIFE ON THE RAILS",false,"users",Style.SKY)
				preview.name="RailLifePreview"
				box.add_child(preview)
				preview.pressed.connect(func():
					clicked.emit();preview.hide();_add_rail_life(box,cards))

func _add_rail_life(box:VBoxContainer,cards:Array[Dictionary])->void:
	var caption:=Style.label("Fictional travel vignette",15,Style.INK)
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(caption)
	var life:=RailLife.new();life.name="RailLifeStage"
	box.add_child(life);life.configure(cards)
	caption.text=life.label()+" • Fictional travel vignette"+("\n"+life.story_caption() if not life.story_caption().is_empty() else "")
	var row:=HBoxContainer.new();box.add_child(row)
	var replay:=Style.button("REPLAY",false,"reload",Style.SKY);row.add_child(replay)
	replay.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	replay.pressed.connect(func():clicked.emit();life.replay())
	if cards.size()>1:
		var next:=Style.button("NEXT",true,"",Style.GOLD);row.add_child(next)
		next.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		next.pressed.connect(func():clicked.emit();life.next();caption.text=life.label()+" • Fictional travel vignette"+("\n"+life.story_caption() if not life.story_caption().is_empty() else ""))

func _add_text(content: String) -> void:
	var label := Style.display_label(content,15,Style.PAPER)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_outline_color",Style.INK)
	label.add_theme_constant_override("outline_size",Style.u(2))
	_body.add_child(label)

func _card(fill: Color = Style.PAPER, edge: Color = Color.TRANSPARENT) -> PanelContainer:
	var card := Style.panel("Card",fill,16,12,edge)
	_body.add_child(card)
	return card

func _stat_card(icon_id: String, caption: String, value: String) -> void:
	var fill := Style.PAPER
	match icon_id:
		"podium": fill = Style.PAPER
		"coin": fill = Style.GOLD
		"flag","next": fill = Style.SKY
		"star": fill = Style.PAPER
	var text_color := Style.INK if fill in [Style.GOLD,Style.PAPER,Style.SUBTLE,Style.GREEN,Style.SKY] else Style.PAPER
	var card := _card(fill,Style.GOLD if icon_id=="podium" else Color.TRANSPARENT)
	var row := HBoxContainer.new()
	card.add_child(row)
	var icon_node := TextureRect.new()
	icon_node.texture = Icons.icon(icon_id)
	icon_node.custom_minimum_size = Style.v(32,32)
	icon_node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_node.modulate = text_color
	row.add_child(icon_node)
	var label := Style.label(caption,14,text_color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	row.add_child(Style.display_label(value,24 if icon_id=="podium" else 21,Style.INK if icon_id=="podium" else text_color))

func _mission_card(goal: Dictionary, value: int) -> void:
	var target := int(goal.target)
	var reached := value >= target
	var card := _card(Style.PAPER)
	card.name = "Mission_" + String(goal.key)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", Style.u(8))
	card.add_child(col)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", Style.u(10))
	col.add_child(line)
	var badge := TextureRect.new()
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.texture = Icons.icon("check" if reached else goal.icon)
	badge.modulate = Color("#067453") if reached else Style.SKY
	badge.custom_minimum_size = Style.v(25,25)
	line.add_child(badge)
	var title := Style.display_label(goal.title,21,Style.INK)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(title)
	var count := Style.label("COMPLETE" if reached else "%d / %d" % [maxi(0,value),target],14,Color("#067453") if reached else Style.NAVY_LIGHT)
	line.add_child(count)
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = Style.u(11)
	bar.max_value = target
	bar.value = clampi(value,0,target)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", Style.box(Style.SUBTLE,6,0))
	bar.add_theme_stylebox_override("fill", Style.box(Style.GREEN if reached else Style.SKY,6,0))
	col.add_child(bar)

func _magnet_card() -> void:
	var card := _card(Style.PAPER,Style.GOLD)
	var col := VBoxContainer.new()
	card.add_child(col)
	var level := clampi(int(_state.get("magnet_level",0)),0,MAGNET_COSTS.size())
	var feature:=HBoxContainer.new()
	var artwork:=TextureRect.new()
	artwork.texture=preload("res://assets/ui/original_gear/magnet.svg")
	artwork.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	artwork.custom_minimum_size=Style.v(52,50)
	feature.add_child(artwork)
	var heading:=Style.display_label("COIN MAGNET • LEVEL %d" % level,22,Style.NAVY_LIGHT)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	feature.add_child(heading)
	col.add_child(feature)
	col.add_child(Style.label("Duration: %ds" % (10+2*level),15,Style.INK))
	if level >= MAGNET_COSTS.size():
		col.add_child(Style.label("MAX LEVEL",15,Style.NAVY_LIGHT))
		return
	var price: int = MAGNET_COSTS[level]
	var button := Style.button("UPGRADE  ₹ %d" % price,true,"next",Style.GOLD)
	button.name="UpgradeMagnet"
	var wallet:=int(_state.get("coins_wallet",0))
	button.disabled = wallet<price
	if button.disabled:
		col.add_child(Style.label("Need ₹ %d more coins" % (price-wallet),14,Style.INK))
	button.pressed.connect(func(): _ask_confirmation("magnet","",price,button))
	col.add_child(button)

## Only one real deck viewport and mesh are visible in the shop; all 208
## entries are reached by two compact selectors, not 208 instantiated scenes.
func _build_board_collection()->void:
	var card:=_card(Style.PAPER,Style.SKY)
	card.name="HoverDeckCollection"
	var col:=VBoxContainer.new()
	col.add_theme_constant_override("separation",Style.u(6))
	card.add_child(col)
	_deck_title=Style.display_label("",22,Style.INK,HORIZONTAL_ALIGNMENT_CENTER)
	_deck_title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_deck_title)
	var container:=SubViewportContainer.new()
	container.name="DeckPreview"
	container.stretch=true
	container.custom_minimum_size=Style.v(0,155)
	col.add_child(container)
	_deck_view=SubViewport.new()
	_deck_view.size=Vector2i(384,192)
	_deck_view.own_world_3d=true
	_deck_view.transparent_bg=true
	_deck_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	container.add_child(_deck_view)
	var stage:=Node3D.new();_deck_view.add_child(stage)
	var env:=WorldEnvironment.new();env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color.TRANSPARENT
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("deedff")
	env.environment.ambient_light_energy=.80
	stage.add_child(env)
	var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-45,-22,0);light.light_energy=1.5;stage.add_child(light)
	_deck_visual=MeshInstance3D.new();_deck_visual.name="ActualBoardMesh"
	_deck_visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_deck_visual.rotation.y=.45
	stage.add_child(_deck_visual)
	var camera:=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.35;camera.position=Vector3(1.2,1.85,2.25)
	stage.add_child(camera);camera.look_at(Vector3.ZERO);camera.current=true
	container.gui_input.connect(func(event):
		if event is InputEventScreenDrag or (event is InputEventMouseMotion and (event.button_mask&MOUSE_BUTTON_MASK_LEFT)!=0):
			_deck_visual.rotate_y(-event.relative.x*.012)
			_deck_view.render_target_update_mode=SubViewport.UPDATE_ONCE
			container.accept_event())
	var selectors:=HBoxContainer.new();col.add_child(selectors)
	_deck_family=OptionButton.new();_deck_family.name="BoardFamily"
	_deck_palette=OptionButton.new();_deck_palette.name="BoardPalette"
	for button in [_deck_family,_deck_palette]:
		button.custom_minimum_size=Style.v(0,48)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.add_theme_font_override("font",Style.BODY_FONT)
		button.add_theme_font_size_override("font_size",Style.u(15))
		selectors.add_child(button)
	for name_value in GearCatalog.FAMILY_NAMES:_deck_family.add_item(name_value)
	for name_value in GearCatalog.PALETTE_NAMES:_deck_palette.add_item(name_value)
	_deck_family.select(_board_index/13);_deck_palette.select(_board_index%13)
	_deck_family.item_selected.connect(func(i):_board_index=i*13+_deck_palette.selected;_sync_board_preview())
	_deck_palette.item_selected.connect(func(i):_board_index=_deck_family.selected*13+i;_sync_board_preview())
	var nav:=HBoxContainer.new();col.add_child(nav)
	var prev:=Style.button("‹",false,"",Style.SKY);prev.name="PreviousBoard";nav.add_child(prev)
	_deck_status=Style.label("",14,Style.INK,HORIZONTAL_ALIGNMENT_CENTER)
	_deck_status.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_deck_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	nav.add_child(_deck_status)
	var next:=Style.button("›",false,"",Style.SKY);next.name="NextBoard";nav.add_child(next)
	prev.pressed.connect(func():_board_index=posmod(_board_index-1,GearCatalog.BOARD_COUNT);_sync_board_preview())
	next.pressed.connect(func():_board_index=posmod(_board_index+1,GearCatalog.BOARD_COUNT);_sync_board_preview())
	_deck_action=Style.button("",true,"check",Style.GOLD);_deck_action.name="EquipBoard"
	col.add_child(_deck_action)
	_deck_action.pressed.connect(func():
		var id:=GearCatalog.id_at(_board_index)
		var owned:bool=_state.get("owned_boards",[GearCatalog.DEFAULT_BOARD]).has(id)
		if owned:
			clicked.emit();board_requested.emit(id,false)
		else:
			_ask_confirmation("board",id,GearCatalog.price(id),_deck_action))
	_sync_board_preview()

func _sync_board_preview()->void:
	if not is_instance_valid(_deck_visual):return
	var id:=GearCatalog.id_at(_board_index);var row:=GearCatalog.row(id)
	_deck_family.select(_board_index/13);_deck_palette.select(_board_index%13)
	_deck_visual.mesh=GearArt.board_mesh(id)
	_deck_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	_deck_title.text=String(row.name)
	var selected:=String(_state.get("selected_board",GearCatalog.DEFAULT_BOARD))==id
	var owned:bool=_state.get("owned_boards",[GearCatalog.DEFAULT_BOARD]).has(id)
	_deck_status.text="%d / %d  •  %s"%[_board_index+1,GearCatalog.BOARD_COUNT,"EQUIPPED" if selected else ("OWNED" if owned else "₹ %d coins"%int(row.price))]
	_deck_action.text="EQUIPPED" if selected else ("EQUIP DECK" if owned else "UNLOCK  ₹ %d"%int(row.price))
	_deck_action.disabled=selected or (not owned and int(_state.get("coins_wallet",0))<int(row.price))

func _build_roster(buying:bool) -> void:
	var grid:=GridContainer.new()
	grid.name="RunnerCollection"
	grid.columns=2
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",Style.u(7))
	grid.add_theme_constant_override("v_separation",Style.u(7))
	_body.add_child(grid)
	for row in SkinCatalog.rows():
		_outfit_card(row,buying,grid)

func _outfit_card(row: Dictionary, buying: bool, grid:GridContainer) -> void:
	var id := String(row["id"])
	var owned: bool = _state.get("owned_outfits",["classic"]).has(id)
	var selected := String(_state.get("selected_outfit","classic"))==id
	var price := int(row.get("cost",Store.OUTFIT_COSTS.get(id,0)))
	var token_cost := clampi(int(row.get("token_cost",1)),0,1000)
	var available:=RosterV19.has(id) if RosterV19.verified_ready() else is_instance_valid(_preview_actors.get(id))
	var card := Style.panel("SkinCard_"+id,Style.PAPER,16,10,Style.SKY if selected else Style.SUBTLE)
	card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid.add_child(card)
	var layout:=VBoxContainer.new()
	layout.add_theme_constant_override("separation",Style.u(6))
	card.add_child(layout)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",Style.u(4))
	layout.add_child(content)
	var swatch := PanelContainer.new()
	swatch.custom_minimum_size = Style.v(0,98)
	swatch.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	swatch.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	swatch.add_theme_stylebox_override("panel",Style.box(row["color"],13,3))
	content.add_child(swatch)
	var avatar := TextureRect.new()
	var portrait:=row.get("portrait") as Texture2D
	avatar.texture = portrait if portrait!=null else Icons.icon("user" if owned else "lock")
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	avatar.modulate = Style.WHITE if portrait!=null else Style.PAPER
	avatar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	swatch.add_child(avatar)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(details)
	var name_label := Style.display_label(String(row["name"]),19,Style.INK,HORIZONTAL_ALIGNMENT_CENTER)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(name_label)
	if buying:
		var desc := Style.label(String(row.get("desc","")),13,Style.MUTED,HORIZONTAL_ALIGNMENT_CENTER)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(desc)
	var availability_text: String
	if not available:
		availability_text="ASSET UNAVAILABLE"
	elif selected:
		availability_text="EQUIPPED"
	elif owned:
		availability_text="UNLOCKED"
	else:
		availability_text=RosterV19.display_price(id) if RosterV19.verified_ready() else ("FREE" if price==0 else "₹ %d coins" % price)
		if token_cost>0:
			availability_text+=" • %d token%s" % [token_cost,"" if token_cost==1 else "s"]
	var status := Style.label(availability_text,13,Style.INK,HORIZONTAL_ALIGNMENT_CENTER)
	status.name="SkinStatus"
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	# A wrapped label shrunk to its minimum (one glyph) produced a
	# vertical letter-by-letter price/ownership column in real renders.
	status.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	status.add_theme_stylebox_override("normal",Style.box(Style.GREEN if owned else Style.SUBTLE,8,4))
	details.add_child(status)
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation",Style.u(4))
	layout.add_child(actions)
	# Existing SelectSkin signal/button contract retained; no implicit debit or fake outfit.
	if not buying and owned:
		var view:=Style.button("VIEW",false,"user")
		view.name="ViewSkin_"+id
		view.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		view.disabled=not available
		view.pressed.connect(func(): _browse_to(id))
		actions.add_child(view)
	var text := "EQUIPPED" if selected else ("SELECT" if owned else ((RosterV19.display_price(id) if RosterV19.verified_ready() else ("FREE" if price==0 else "₹ %d" % price)) if buying else "PREVIEW"))
	var icon := "check" if selected else ("user" if owned else ("coin" if buying else "lock"))
	var action := Style.button(text,true,icon,Style.GOLD)
	action.name="SelectSkin_"+id
	action.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	action.disabled = not available or selected or (buying and not owned and int(_state.get("coins_wallet",0)) < price)
	action.pressed.connect(func():
		if action.disabled:
			return
		if owned:
			clicked.emit()
			selection_requested.emit(id)
		elif buying:
			if price>0:
				_ask_confirmation("purchase",id,price,action)
			else:
				clicked.emit()
				purchase_requested.emit(id)
		else:
			_browse_to(id))
	actions.add_child(action)
	if buying and not owned and price>0 and token_cost>0:
		var token := Style.button("%d TOKEN%s" % [token_cost,"" if token_cost==1 else "S"],false,"star",Style.SKY)
		token.name="RedeemSkin_"+id
		token.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		token.disabled=not available or int(_state.get("skin_tokens",0))<token_cost
		token.pressed.connect(func(): _ask_confirmation("token",id,token_cost,token))
		actions.add_child(token)
	if buying and not owned and price>0 and int(_state.get("coins_wallet",0))<price:
		var shortage:=Style.label("Need %d more coins" % (price-int(_state.get("coins_wallet",0))),13,Style.MUTED)
		shortage.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		layout.add_child(shortage)

## A portrait previews the identity. Selection and payment remain explicit.
func _build_runner_tabs(box: VBoxContainer) -> void:
	var tabs := GridContainer.new()
	tabs.name = "RunnerTabs"
	tabs.add_theme_constant_override("h_separation", Style.u(4))
	tabs.add_theme_constant_override("v_separation", Style.u(4))
	tabs.columns = 6
	tabs.resized.connect(func():
		tabs.columns = 6 if tabs.size.x >= 6 * Style.touch_target() + 5 * Style.u(4) else 3)
	box.add_child(tabs)
	for row in SkinCatalog.rows():
		var identity := String(row.character_id)
		if _runner_tabs.has(identity):
			continue
		var tab := Button.new()
		tab.name = "Preview_" + identity
		tab.accessibility_name = "Preview " + String(row.name)
		tab.tooltip_text = String(row.name)
		tab.icon = row.portrait
		tab.expand_icon = true
		tab.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tab.custom_minimum_size = Vector2(Style.touch_target(), maxi(Style.touch_target(), Style.u(61)))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_stylebox_override("normal",Style.box(Style.VIOLET,9,3))
		tab.add_theme_stylebox_override("hover",Style.box(Style.SKY,9,3))
		tab.add_theme_stylebox_override("pressed",Style.box(Style.SKY,9,3,Style.GOLD))
		tab.add_theme_stylebox_override("focus",Style.box(Color.TRANSPARENT,9,3,Style.PAPER))
		tab.pressed.connect(_preview_identity.bind(row.id))
		tabs.add_child(tab)
		_runner_tabs[identity] = tab

func _preview_identity(id: String) -> void:
	var selected := String(_state.get("selected_outfit","classic"))
	if id == "classic" and selected in SkinCatalog.LEGACY_IDS:
		id = selected
	_browse_to(id)

func _sync_runner_tabs(identity: String) -> void:
	for key in _runner_tabs:
		var tab := _runner_tabs[key] as Button
		var active: bool = key == identity
		var style := Style.box(Style.NAVY_LIGHT if active else Style.VIOLET,9,3,Style.GOLD if active else Color.TRANSPARENT)
		tab.add_theme_stylebox_override("normal", style)
		tab.add_theme_stylebox_override("hover", style if active else Style.box(Style.SKY,9,3))
	_outfit_tabs.visible = identity == "inzy"
	for child in _outfit_tabs.get_children():
		var button := child as Button
		button.disabled = String(button.name) == _preview_id

func _warm_preview() -> void:
	var panel := _card(Style.PAPER,Style.SKY)
	_preview_card = panel
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", Style.u(6))
	panel.add_child(box)
	_build_runner_tabs(box)
	_preview_name = Style.display_label("",24,Style.NAVY_LIGHT,HORIZONTAL_ALIGNMENT_CENTER)
	_preview_name.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_preview_name)
	_preview_description=Style.label("",14,Style.INK,HORIZONTAL_ALIGNMENT_CENTER)
	_preview_description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_preview_description)
	_preview = SubViewportContainer.new()
	_preview.name = "Turntable"
	_preview.custom_minimum_size = Style.v(0,290)
	_preview.stretch = true
	_preview.stretch_shrink = 2
	_preview.mouse_filter = Control.MOUSE_FILTER_STOP
	_preview.gui_input.connect(_on_preview_input)
	_preview.resized.connect(func(): call_deferred("_frame_preview_actor"))
	box.add_child(_preview)
	_preview_world = SubViewport.new()
	_preview_world.size = Vector2i(320,160)
	_preview_world.transparent_bg = true
	_preview_world.own_world_3d = true
	_preview_world.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_preview.add_child(_preview_world)
	if not RosterV19.verified_ready():
		for row in SkinCatalog.rows():_load_preview(row)
	camera_for_preview()
	_outfit_tabs = HBoxContainer.new()
	_outfit_tabs.name = "InzyOutfits"
	_outfit_tabs.add_theme_constant_override("separation",Style.u(5))
	box.add_child(_outfit_tabs)
	for id in SkinCatalog.LEGACY_IDS:
		var tab := Style.button(id.capitalize(),false,"",Style.NAVY_LIGHT)
		tab.name = id
		tab.add_theme_font_size_override("font_size", Style.u(14))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_browse_to.bind(id))
		tab.add_theme_stylebox_override("disabled",Style.button_box(Style.GOLD))
		tab.add_theme_color_override("font_disabled_color",Style.INK)
		_outfit_tabs.add_child(tab)
	_preview_arrows=HBoxContainer.new()
	_preview_arrows.add_theme_constant_override("separation",Style.u(6))
	box.add_child(_preview_arrows)
	var previous:=Style.button("",false,"arrow-left",Style.SKY)
	previous.name="PreviousRunner"
	previous.tooltip_text="Previous runner"
	previous.pressed.connect(func(): _browse_relative(-1))
	_preview_arrows.add_child(previous)
	_preview_strip=Control.new()
	_preview_strip.name="RunnerSwipe"
	_preview_strip.custom_minimum_size.y=float(Style.touch_target())
	_preview_strip.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_preview_strip.mouse_filter=Control.MOUSE_FILTER_STOP
	_preview_strip.gui_input.connect(_on_carousel_input)
	_preview_arrows.add_child(_preview_strip)
	_preview_index=Style.display_label("",15,Style.INK,HORIZONTAL_ALIGNMENT_CENTER)
	_preview_index.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_strip.add_child(_preview_index)
	_preview_index.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var next:=Style.button("",false,"next",Style.SKY)
	next.name="NextRunner"
	next.tooltip_text="Next runner"
	next.pressed.connect(func(): _browse_relative(1))
	_preview_arrows.add_child(next)
	_preview_status=Style.label("",15,Style.NAVY_LIGHT,HORIZONTAL_ALIGNMENT_CENTER)
	_preview_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_preview_status)
	_preview_primary=Style.button("SELECT",true,"check",Style.GOLD)
	_preview_primary.name="EquipPreview"
	_preview_primary.pressed.connect(_on_preview_primary)
	box.add_child(_preview_primary)
	_park_preview()

func _load_preview(row:Dictionary)->bool:
	var id := String(row["id"])
	var scene: PackedScene = SkinCatalog.model(id,true)
	if scene==null:
		return false
	var actor := scene.instantiate() as Node3D
	if actor==null:return false
	_preview_world.add_child(actor)
	actor.rotation.y = -0.25
	Finish.apply_outfit(actor,id,SkinCatalog.material_role(id))
	actor.hide()
	actor.process_mode = Node.PROCESS_MODE_DISABLED
	_preview_actors[id] = actor
	var animator := SkinManager.animator(actor)
	if animator != null:
		_preview_animators[id] = animator
		var skeletons:=actor.find_children("*","Skeleton3D",true,false)
		if not skeletons.is_empty(): StoryMotion.install(animator,skeletons[0] as Skeleton3D,String(row["character_id"]))
		var lib := animator.get_animation_library(&"") if animator.has_animation_library(&"") else null
		if SkinManager.compatible_library(lib,lib):
			var profile := String(row.get("rig_profile","legacy_runner"))
			_preview_profiles[id] = profile
			var shared := _preview_libraries.get(profile) as AnimationLibrary
			if shared==null:
				_preview_libraries[profile]=lib
				if _preview_library==null:
					_preview_library=lib
			elif SkinManager.compatible_library(shared,lib):
				animator.remove_animation_library(&"")
				if animator.add_animation_library(&"",shared)!=OK:
					push_error("Menu preview could not bind the shared animation library: "+id)
			else:
				# Never retarget a different rig merely because it shares actor role.
				profile += ":"+id
				_preview_profiles[id] = profile
				_preview_libraries[profile] = lib
			SkinManager.configure_loops(animator)
		elif animator.has_animation("idle"):
			animator.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
	return true

func _ensure_preview(id:String)->bool:
	if is_instance_valid(_preview_actors.get(id)):return true
	if not RosterV19.verified_ready():return false
	for row in SkinCatalog.rows():
		if row.id!=id:continue
		if not _load_preview(row):return false
		for other in _preview_actors.keys():
			if other==id:continue
			var actor:=_preview_actors[other] as Node3D
			if actor==_preview_actor:_preview_actor=null
			actor.free()
			_preview_actors.erase(other)
			_preview_animators.erase(other)
			_preview_libraries.erase(_preview_profiles.get(other,""))
			_preview_profiles.erase(other)
		_preview_library=null
		return true
	return false

func camera_for_preview() -> void:
	var camera := Camera3D.new()
	_preview_camera=camera
	camera.position = Vector3(2.1,1.15,3.5)
	camera.fov = 34.0
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	_preview_world.add_child(camera)
	camera.look_at(Vector3(0,0.90,0),Vector3.UP)
	_preview_pedestal=MeshInstance3D.new()
	_preview_pedestal.name="ShowcaseBase"
	var base:=CylinderMesh.new()
	base.top_radius=0.63
	base.bottom_radius=0.67
	base.height=0.075
	base.radial_segments=32
	_preview_pedestal.mesh=base
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Style.NAVY_LIGHT
	mat.roughness=0.7
	_preview_pedestal.material_override=mat
	_preview_pedestal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_preview_world.add_child(_preview_pedestal)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-32,-24,0)
	light.light_energy = 0.9
	light.shadow_enabled = false
	_preview_world.add_child(light)
	var rim:=DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-24,135,0)
	rim.light_color=Color(0.47,0.79,0.88)
	rim.light_energy=0.5
	rim.shadow_enabled=false
	_preview_world.add_child(rim)
	var fill := WorldEnvironment.new()
	fill.environment = Environment.new()
	fill.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	fill.environment.ambient_light_color = Color(0.92,0.79,0.63)
	fill.environment.ambient_light_energy = 0.62
	_preview_world.add_child(fill)

func _build_preview() -> void:
	_preview_card.show()
	_body.move_child(_preview_card,mini(1,_body.get_child_count()-1))
	_preview_world.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_apply_preview()

func _apply_preview() -> void:
	if RosterV19.verified_ready():_ensure_preview(_preview_id)
	var next := _preview_actors.get(_preview_id) as Node3D
	if not is_instance_valid(next):
		next = _preview_actors.get("classic") as Node3D
	if _preview_actor != next:
		for id in _preview_actors:
			var actor := _preview_actors[id] as Node3D
			var active := actor==next
			actor.visible = active
			actor.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
			var animator := _preview_animators.get(id) as AnimationPlayer
			if animator != null:
				if active and animator.has_animation("idle"):
					animator.play("idle_character" if animator.has_animation("idle_character") else "idle")
				else:
					animator.pause()
		_preview_actor = next
		_frame_preview_actor()
	var rows:=SkinCatalog.rows()
	for i in range(rows.size()):
		var row:Dictionary=rows[i]
		if row["id"]==_preview_id:
			_sync_runner_tabs(row.character_id)
			_preview_name.text = String(row["name"])
			_preview_description.text="%s • %s" % [String(row.get("gender","")),String(row.get("desc",""))]
			_preview_index.text="Drag to turn   •   Swipe to browse"
			var owned:bool=_state.get("owned_outfits",["classic"]).has(_preview_id)
			var equipped:bool=String(_state.get("selected_outfit","classic"))==_preview_id
			var price:=int(row.get("cost",0))
			_preview_status.visible = not owned
			_preview_status.text = RosterV19.display_price(_preview_id) if RosterV19.verified_ready() else ("FREE" if price == 0 else "₹ %d  or  %d token" % [price,int(row.token_cost)])
			_preview_primary.text="EQUIPPED" if equipped else ("SELECT RUNNER" if owned else "VIEW IN SHOP")
			_preview_primary.disabled=equipped or not is_instance_valid(_preview_actors.get(_preview_id))
			break

func _frame_preview_actor() -> void:
	if not is_instance_valid(_preview_actor) or not is_instance_valid(_preview_camera):
		return
	# Fit each real imported rig, using its transformed rest bounds, not hardcoded human proportions.
	var bounds:=AABB()
	var has_bounds:=false
	for node in _preview_actor.find_children("*","MeshInstance3D",true,false):
		var mesh:=node as MeshInstance3D
		if mesh.mesh==null:
			continue
		var box:AABB=mesh.global_transform*mesh.get_aabb()
		bounds=bounds.merge(box) if has_bounds else box
		has_bounds=true
	if not has_bounds or bounds.size.y<=0.1:
		return
	var center:=bounds.get_center()
	var aspect:=maxf(0.3,float(_preview_world.size.x)/maxf(1.0,float(_preview_world.size.y)))
	var tangent:=tan(deg_to_rad(_preview_camera.fov*0.5))
	var height_distance:=bounds.size.y*0.5/tangent
	var width_distance:=maxf(bounds.size.x,bounds.size.z)*0.5/(tangent*aspect)
	var distance:=maxf(height_distance,width_distance)*1.23+0.1
	_preview_camera.position=center+Vector3(0.38,0.08,1.0).normalized()*distance
	_preview_camera.look_at(center,Vector3.UP)
	_preview_pedestal.position=Vector3(center.x,bounds.position.y-0.041,center.z)

func _browse_to(id:String) -> void:
	if current!="characters" or not _ensure_preview(id):
		return
	clicked.emit()
	_preview_id=id
	_apply_preview()
	_scroll.set_deferred("scroll_vertical",0)

func _browse_relative(direction:int) -> void:
	var ids:Array[String]=[]
	for row in SkinCatalog.rows():
		if RosterV19.verified_ready() or is_instance_valid(_preview_actors.get(row["id"])):
			ids.append(String(row["id"]))
	if ids.is_empty():
		return
	var index:=ids.find(_preview_id)
	_browse_to(ids[posmod(maxi(index,0)+direction,ids.size())])

func _on_carousel_input(event:InputEvent) -> void:
	if current!="characters":
		return
	if event is InputEventScreenTouch:
		if event.pressed and _strip_touch<0:
			_strip_touch=event.index
			_strip_delta=0.0
		elif event.index==_strip_touch and not event.pressed:
			if not event.canceled and absf(_strip_delta)>=Style.u(35):
				_browse_relative(1 if _strip_delta<0.0 else -1)
			_strip_touch=-1
		_preview_strip.accept_event()
	elif event is InputEventScreenDrag and event.index==_strip_touch:
		_strip_delta+=event.relative.x
		_preview_strip.accept_event()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and _strip_touch<0:
		if event.pressed:
			_strip_mouse=true
			_strip_delta=0.0
		elif _strip_mouse:
			_strip_mouse=false
			if absf(_strip_delta)>=Style.u(35):
				_browse_relative(1 if _strip_delta<0.0 else -1)
		_preview_strip.accept_event()
	elif event is InputEventMouseMotion and _strip_mouse and _strip_touch<0:
		_strip_delta+=event.relative.x
		_preview_strip.accept_event()

func _on_preview_primary() -> void:
	if current!="characters" or _preview_primary.disabled:
		return
	clicked.emit()
	if _state.get("owned_outfits",["classic"]).has(_preview_id):
		selection_requested.emit(_preview_id)
	else:
		_focus_shop_id=_preview_id
		screen_requested.emit("store")

func _scroll_to_skin(id:String) -> void:
	await get_tree().process_frame
	if current!="store":
		return
	var card:=_body.find_child("SkinCard_"+id,true,false) as Control
	if is_instance_valid(card):
		_scroll.ensure_control_visible(card)

func _build_confirmation() -> void:
	_confirm_overlay=Control.new()
	_confirm_overlay.name="PurchaseConfirmation"
	_confirm_overlay.mouse_filter=Control.MOUSE_FILTER_STOP
	_confirm_overlay.z_index=100
	add_child(_confirm_overlay)
	_confirm_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade:=ColorRect.new()
	shade.color=Color(0.06,0.15,0.23,0.78)
	_confirm_overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_safe=MarginContainer.new()
	_confirm_overlay.add_child(_confirm_safe)
	_confirm_safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	_confirm_safe.add_child(center)
	var card:=Style.panel("ConfirmCard",Style.PAPER,18,16,Style.GOLD)
	card.custom_minimum_size.x=Style.u(252)
	center.add_child(card)
	var body:=VBoxContainer.new()
	body.add_theme_constant_override("separation",Style.u(8))
	card.add_child(body)
	body.add_child(Style.display_label("CONFIRM UNLOCK",21,Style.INK,HORIZONTAL_ALIGNMENT_CENTER))
	_confirm_text=Style.label("",17,Style.INK,HORIZONTAL_ALIGNMENT_CENTER)
	_confirm_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_confirm_text)
	_confirm_accept_button=Style.button("CONFIRM",true,"check")
	_confirm_accept_button.name="AcceptPurchase"
	_confirm_accept_button.pressed.connect(_accept_confirmation)
	body.add_child(_confirm_accept_button)
	_confirm_cancel_button=Style.button("CANCEL",false,"arrow-left")
	_confirm_cancel_button.name="CancelPurchase"
	_confirm_cancel_button.pressed.connect(func(): _close_confirmation(true))
	body.add_child(_confirm_cancel_button)
	_confirm_overlay.hide()

func _ask_confirmation(kind:String,id:String,cost:int,source:Button) -> void:
	if current!="store" or _confirm_overlay.visible or cost<=0 or source.disabled:
		return
	_close_confirmation(false)
	_confirm_kind=kind
	_confirm_id=id
	_confirm_cost=cost
	_confirm_source=source
	match kind:
		"magnet":
			_confirm_text.text="Spend ₹ %d coins to upgrade your magnet?" % cost
		"board":
			if not GearCatalog.valid(id):_close_confirmation(false);return
			_confirm_text.text="Spend ₹ %d earned coins to unlock %s?"%[cost, GearCatalog.row(id).name]

		"purchase","token":
			var skin:=SkinCatalog.skin(id)
			if skin==null:
				_close_confirmation(false)
				return
			_confirm_text.text=("Spend %d coins" % cost if kind=="purchase" else "Use %d skin token%s" % [cost,"" if cost==1 else "s"])+" to unlock "+String(skin.display_name)+"?"
		_:
			_close_confirmation(false)
			return
	_confirm_overlay.show()
	clicked.emit()
	call_deferred("_focus_confirm_cancel")

func _focus_confirm_cancel() -> void:
	if _confirm_overlay.visible:
		_confirm_cancel_button.grab_focus()

func _close_confirmation(restore_focus:bool) -> void:
	if not is_instance_valid(_confirm_overlay):
		return
	_confirm_overlay.hide()
	_confirm_kind=""
	_confirm_id=""
	_confirm_cost=0
	if restore_focus and is_instance_valid(_confirm_source) and _confirm_source.is_visible_in_tree() and not _confirm_source.disabled:
		_confirm_source.grab_focus()
	_confirm_source=null

func _accept_confirmation() -> void:
	if not _confirm_overlay.visible or current!="store":
		return
	var kind:=_confirm_kind
	var id:=_confirm_id
	var cost:=_confirm_cost
	_close_confirmation(false)
	var wallet:=int(_state.get("coins_wallet",0))
	# Recheck displayed requirements; root still commits/revalidates actual save state.
	match kind:
		"magnet":
			var level:=int(_state.get("magnet_level",0))
			if level>=0 and level<MAGNET_COSTS.size() and cost==MAGNET_COSTS[level] and wallet>=cost:
				clicked.emit()
				magnet_upgrade_requested.emit()
		"board":
			if GearCatalog.valid(id) and cost==GearCatalog.price(id) and not _state.get("owned_boards",[GearCatalog.DEFAULT_BOARD]).has(id) and wallet>=cost:
				clicked.emit();board_requested.emit(id,true)
		"purchase":
			var skin:=SkinCatalog.skin(id)
			if skin!=null and not _state.get("owned_outfits",["classic"]).has(id) and cost==skin.unlock_cost and wallet>=cost:
				clicked.emit()
				purchase_requested.emit(id)
		"token":
			var skin:=SkinCatalog.skin(id)
			if skin!=null and not _state.get("owned_outfits",["classic"]).has(id) and cost==skin.token_cost and int(_state.get("skin_tokens",0))>=cost:
				clicked.emit()
				token_redeem_requested.emit(id)

func _on_preview_input(event: InputEvent) -> void:
	if not is_instance_valid(_preview_actor) or current!="characters":
		return
	if event is InputEventScreenTouch:
		if event.pressed and _preview_touch<0:
			_preview_touch = event.index
		elif not event.pressed and _preview_touch==event.index:
			_preview_touch = -1
		_preview.accept_event()
	elif event is InputEventScreenDrag and event.index==_preview_touch:
		_preview_actor.rotate_y(-event.relative.x*0.009)
		_preview.accept_event()
	elif event is InputEventMouseMotion and _preview_touch<0 and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_preview_actor.rotate_y(-event.relative.x*0.009)
		_preview.accept_event()

func _exit_tree() -> void:
	if _motion != null:
		_motion.kill()
