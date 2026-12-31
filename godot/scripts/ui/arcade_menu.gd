extends Control
## Offline character/outfit selection, coin store, records and results.
## Overlay navigation is separate from the fixed-tick chase motor.
const Style = preload("res://scripts/ui/arcade_theme.gd")
const Store = preload("res://scripts/save/progress_store.gd")
const Finish = preload("res://scripts/world/character_finish.gd")
const MODEL = preload("res://assets/models/quaternius/runner.glb")
const OUTFITS := [
	{"id":"classic","name":"Street runner","desc":"The original red sweater","color":Color("#c45232")},
	{"id":"metro","name":"Metro blue","desc":"Cool blue railway style","color":Color("#407fbd")},
	{"id":"monsoon","name":"Monsoon green","desc":"Fresh green casuals","color":Color("#499572")},
	{"id":"sunset","name":"Golden hour","desc":"Mustard evening look","color":Color("#cf983b")}
]
signal close_requested
signal screen_requested(screen: String)
signal purchase_requested(id: String)
signal selection_requested(id: String)
signal retry_requested
signal home_requested
signal clicked

var current := ""
var _state: Dictionary = {}
var _result: Dictionary = {}
var _preview_id := "classic"
var _title: Label
var _wallet: Label
var _notice: Label
var _body: VBoxContainer
var _preview_card: PanelContainer
var _preview: SubViewportContainer
var _preview_world: SubViewport
var _preview_actor: Node3D
var _preview_name: Label
var _motion: Tween
var _closing := false

func configure() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.025,0.08,0.10,0.93)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,22)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	margin.add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",10)
	column.add_child(header)
	var back := Style.button("", "arrow-left",Style.TEAL,Vector2(65,64))
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.tooltip_text = "Back"
	back.pressed.connect(func(): clicked.emit();close_requested.emit())
	header.add_child(back)
	_title = Style.label("CHARACTERS",31,Style.GOLD)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_title)
	var coin_panel := PanelContainer.new()
	coin_panel.add_theme_stylebox_override("panel",Style.panel(Style.INK,Style.GOLD,15,10,2))
	header.add_child(coin_panel)
	var coin_row := HBoxContainer.new()
	coin_panel.add_child(coin_row)
	var coin := TextureRect.new()
	coin.texture = Style.icon("coin")
	coin.custom_minimum_size = Vector2(28,28)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.modulate = Style.GOLD
	coin_row.add_child(coin)
	_wallet = Style.label("0",24,Style.GOLD)
	coin_row.add_child(_wallet)
	# One scrollable page, regardless of phone aspect or font sizing.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation",12)
	scroll.add_child(_body)
	_notice = Style.label("",19,Style.GOLD)
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_notice)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation",8)
	column.add_child(nav)
	for row in [["Home","home","home"],["Characters","users","characters"],["Store","shopping-cart","store"]]:
		var button := Style.button(String(row[0]),String(row[1]),Style.TEAL)
		var destination := String(row[2])
		button.pressed.connect(func():
			clicked.emit()
			if destination=="home":
				home_requested.emit()
			else:
				screen_requested.emit(destination))
		nav.add_child(button)
	hide()

func show_screen(screen: String, data: Dictionary, results: Dictionary = {}) -> void:
	if screen not in ["characters","store","records","results"]:
		return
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
	_render()
	show()
	if new_page:
		if _motion != null:
			_motion.kill()
		_motion = create_tween()
		_motion.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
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
	if current=="characters":
		_preview_id = String(data.get("selected_outfit","classic"))
	_render()

func hide_screen(immediate: bool = false) -> void:
	current = ""
	_closing = true
	if _motion != null:
		_motion.kill()
	if immediate:
		hide()
		_closing = false
		_clear()
		return
	_motion = create_tween()
	_motion.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_property(self,"modulate:a",0.0,0.16)
	_motion.tween_callback(func():
		hide()
		_closing = false
		_clear())

func _clear() -> void:
	var preserve_preview := current=="characters" and is_instance_valid(_preview_card)
	for child in _body.get_children():
		_body.remove_child(child)
		if not preserve_preview or child!=_preview_card:
			child.queue_free()
	if not preserve_preview:
		_preview_card = null
		_preview = null
		_preview_world = null
		_preview_actor = null
		_preview_name = null

func _render() -> void:
	_clear()
	match current:
		"characters":
			_title.text = "CHARACTERS"
			_add_text("Choose your runner's look. No gameplay advantage.")
			_build_preview()
			for row in OUTFITS:
				_outfit_card(row,false)
		"store":
			_title.text = "COIN STORE"
			_add_text("Spend coins you earned during runs. No real money.")
			for row in OUTFITS:
				_outfit_card(row,true)
		"records":
			_title.text = "YOUR RECORDS"
			_stat_card("flag","BEST DISTANCE","%d m" % int(_state.get("best_distance_m",0)))
			_stat_card("podium","BEST SCORE",str(int(_state.get("best_score",0))))
			_stat_card("coin","LIFETIME COINS",str(int(_state.get("coins_total",0))))
			_stat_card("reload","RUNS",str(int(_state.get("runs",0))))
		"results":
			_title.text = "RUN COMPLETE"
			_add_text("The ticket collector caught up. Try another run!")
			_stat_card("podium","SCORE",str(int(_result.get("score",0))))
			_stat_card("flag","DISTANCE","%d m" % int(_result.get("distance",0)))
			_stat_card("coin","COINS COLLECTED","+%d" % int(_result.get("coins",0)))
			var retry := Style.button("PLAY AGAIN","reload",Style.GOLD,Vector2(0,90))
			retry.pressed.connect(func(): clicked.emit();retry_requested.emit())
			_body.add_child(retry)

func _add_text(content: String) -> void:
	var label := Style.label(content,22)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(label)

func _card() -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel",Style.panel(Color("#20454b"),Color("#34747a"),19,13,3))
	_body.add_child(card)
	return card

func _stat_card(icon_id: String, caption: String, value: String) -> void:
	var card := _card()
	var row := HBoxContainer.new()
	card.add_child(row)
	var icon_node := TextureRect.new()
	icon_node.texture = Style.icon(icon_id)
	icon_node.custom_minimum_size = Vector2(54,54)
	icon_node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_node.modulate = Style.GOLD
	row.add_child(icon_node)
	var label := Style.label(caption,20)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	row.add_child(Style.label(value,34,Style.GOLD))

func _outfit_card(row: Dictionary, buying: bool) -> void:
	var id := String(row["id"])
	var owned: bool = _state.get("owned_outfits",["classic"]).has(id)
	var selected := String(_state.get("selected_outfit","classic"))==id
	var price := int(Store.OUTFIT_COSTS[id])
	var card := _card()
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation",12)
	card.add_child(content)
	var swatch := PanelContainer.new()
	swatch.custom_minimum_size = Vector2(72,72)
	swatch.add_theme_stylebox_override("panel",Style.panel(row["color"],row["color"].lightened(0.35),15,10,2))
	content.add_child(swatch)
	var avatar := TextureRect.new()
	avatar.texture = Style.icon("user" if owned else "lock")
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	swatch.add_child(avatar)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(details)
	var name_label := Style.label(String(row["name"]),25)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(name_label)
	var desc := Style.label(String(row["desc"]),17,Color("#c9e4df"))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(desc)
	var action_text := "SELECTED" if selected else ("SELECT" if owned else ("BUY %d" % price if buying else "PREVIEW"))
	var action_icon := "check" if selected else ("user" if owned else ("coin" if buying else "lock"))
	var action := Style.button(action_text,action_icon,Style.GOLD,Vector2(145,64))
	action.size_flags_horizontal = Control.SIZE_SHRINK_END
	action.disabled = selected or (buying and not owned and int(_state.get("coins_wallet",0)) < price)
	action.pressed.connect(func():
		clicked.emit()
		if selected:
			return
		if owned:
			selection_requested.emit(id)
		elif buying:
			purchase_requested.emit(id)
		else:
			_preview_id = id
			_apply_preview()
			_notice.text = "%s • unlock for %d coins in Store" % [String(row["name"]),price])
	content.add_child(action)

func _build_preview() -> void:
	if is_instance_valid(_preview_card):
		_body.add_child(_preview_card)
		_apply_preview()
		return
	var panel := _card()
	_preview_card = panel
	var box := VBoxContainer.new()
	panel.add_child(box)
	_preview_name = Style.label("",24,Style.GOLD)
	_preview_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_preview_name)
	_preview = SubViewportContainer.new()
	_preview.custom_minimum_size = Vector2(0,300)
	_preview.stretch = true
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_preview)
	_preview_world = SubViewport.new()
	_preview_world.size = Vector2i(420,300)
	_preview_world.transparent_bg = true
	_preview_world.own_world_3d = true
	_preview_world.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_preview.add_child(_preview_world)
	_preview_actor = MODEL.instantiate() as Node3D
	_preview_world.add_child(_preview_actor)
	_preview_actor.rotation.y = -0.25
	var animator := _preview_actor.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if animator != null and animator.has_animation("idle"):
		animator.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
		animator.play("idle")
	var camera := Camera3D.new()
	camera.position = Vector3(2.1,1.15,3.5)
	camera.fov = 35.0
	_preview_world.add_child(camera)
	camera.look_at(Vector3(0,0.90,0),Vector3.UP)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-32,-24,0)
	light.light_energy = 0.9
	_preview_world.add_child(light)
	var fill := WorldEnvironment.new()
	fill.environment = Environment.new()
	fill.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	fill.environment.ambient_light_color = Color(0.60,0.81,0.96)
	fill.environment.ambient_light_energy = 0.62
	_preview_world.add_child(fill)
	_apply_preview()

func _apply_preview() -> void:
	if is_instance_valid(_preview_actor):
		Finish.apply_outfit(_preview_actor,_preview_id)
		# Tiny smooth showroom turn, never modifies the live runner motor.
		var turn := _preview_actor.create_tween()
		turn.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		turn.tween_property(_preview_actor,"rotation:y",-0.12,0.22)
	if is_instance_valid(_preview_name):
		for row in OUTFITS:
			if row["id"]==_preview_id:
				_preview_name.text = String(row["name"])

func _exit_tree() -> void:
	if _motion != null:
		_motion.kill()
