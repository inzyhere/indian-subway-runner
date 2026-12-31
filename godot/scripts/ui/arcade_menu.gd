extends Control
## Warm catalogue viewport; only the selected actor is visible/processing.
## Economies and purchases remain owned by the game/store, never this menu.
const Style = preload("res://scripts/ui/arcade_shell_theme.gd")
const Icons = preload("res://scripts/ui/arcade_theme.gd")
const Store = preload("res://scripts/save/progress_store.gd")
const Finish = preload("res://scripts/world/character_finish.gd")
const SkinCatalog = preload("res://scripts/world/skin_catalog.gd")
const SkinManager = preload("res://scripts/world/skin_manager.gd")

const MAGNET_COSTS := [250,500,1000,2000,4000]

signal close_requested
signal screen_requested(screen: String)
signal purchase_requested(id: String)
signal selection_requested(id: String)
signal retry_requested
signal home_requested
signal clicked
signal magnet_upgrade_requested
signal token_redeem_requested(id: String)

var current := ""
var _state: Dictionary = {}
var _result: Dictionary = {}
var _preview_id := "classic"
var _title: Label
var _back_button: Button
var _nav_buttons: Dictionary = {}
var _wallet: Label
var _notice: Label
var _body: VBoxContainer
var _safe: MarginContainer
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
	var backdrop := ColorRect.new()
	backdrop.name = "StageScrim"
	backdrop.color = Color(0.063,0.157,0.239,0.78)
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
	_title = Style.label("CHARACTERS",22,Style.GOLD)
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
	coin.texture = Icons.icon("coin")
	coin.custom_minimum_size = Style.v(24,24)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.modulate = Style.INK
	coin_row.add_child(coin)
	_wallet = Style.label("0",16)
	coin_row.add_child(_wallet)
	var scroll := ScrollContainer.new()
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
	for row in [["Home","home","home"],["Characters","users","characters"],["Shop","shopping-cart","store"]]:
		var button := Style.button(String(row[0]),false,String(row[1]))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	_clear()
	resized.connect(_layout_safe_area)
	_layout_safe_area()
	hide()

func _layout_safe_area() -> void:
	if is_instance_valid(_safe):
		Style.apply_safe_area(self,_safe)

func show_screen(screen: String, data: Dictionary, results: Dictionary = {}) -> void:
	if screen not in ["characters","store","records","results","missions"]:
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
	_sync_nav()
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
			button.add_theme_stylebox_override("disabled",Style.box(Style.SKY,15,8))
			button.add_theme_color_override("font_disabled_color",Style.INK)
			button.add_theme_color_override("icon_disabled_color",Style.INK)

func handle_back() -> bool:
	if not visible or current.is_empty():
		return false
	close_requested.emit()
	return true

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
	_motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_property(self,"modulate:a",0.0,0.16)
	_motion.tween_callback(func():
		hide()
		_closing = false
		_clear())

func _park_preview() -> void:
	_preview_touch = -1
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
		"characters":
			_title.text = "CHARACTERS"
			_add_text("Choose your runner. Swipe the live preview. Outfits keep the same movement.")
			_build_preview()
			for row in SkinCatalog.rows():
				_outfit_card(row,false)
		"store":
			_title.text = "COIN SHOP"
			_add_text("Spend coins and tokens earned in runs. No real money.")
			_stat_card("star","Skin tokens",str(int(_state.get("skin_tokens",0))))
			_stat_card("next","Headstarts",str(int(_state.get("headstarts",0))))
			_magnet_card()
			for row in SkinCatalog.rows():
				_outfit_card(row,true)
		"records":
			_title.text = "YOUR RECORDS"
			_stat_card("flag","BEST DISTANCE","%d m" % int(_state.get("best_distance_m",0)))
			_stat_card("podium","BEST SCORE",str(int(_state.get("best_score",0))))
			_stat_card("coin","LIFETIME COINS",str(int(_state.get("coins_total",0))))
			_stat_card("reload","RUNS",str(int(_state.get("runs",0))))
		"missions":
			_title.text = "MISSIONS"
			_add_text("Permanent milestones. Keep improving your records.")
			_mission_card("Run 1,000 m",int(_state.get("best_distance_m",0)),1000)
			_mission_card("Score 5,000",int(_state.get("best_score",0)),5000)
			_mission_card("Collect 1,000 lifetime coins",int(_state.get("coins_total",0)),1000)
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

func _add_text(content: String) -> void:
	var label := Style.label(content,15,Style.PAPER)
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
		"podium": fill = Style.INK
		"coin": fill = Style.GOLD
		"flag","next": fill = Style.SKY
		"star": fill = Style.NAVY_LIGHT
	var text_color := Style.INK if fill.get_luminance()>0.32 else Style.PAPER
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
	row.add_child(Style.label(value,24 if icon_id=="podium" else 21,Style.GOLD if icon_id=="podium" else text_color))

func _mission_card(title: String,value: int,target: int) -> void:
	var card := _card(Style.NAVY_LIGHT,Style.SKY if value>=target else Color.TRANSPARENT)
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_child(Style.label(title,17,Style.PAPER))
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = Style.u(10)
	bar.max_value = float(target)
	bar.value = clampi(value,0,target)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background",Style.box(Style.INK,5,0))
	bar.add_theme_stylebox_override("fill",Style.box(Style.SKY,5,0))
	col.add_child(bar)
	col.add_child(Style.label("COMPLETE" if value>=target else "%d / %d" % [maxi(value,0),target],14,Style.GOLD))

func _magnet_card() -> void:
	var card := _card(Style.INK,Style.GOLD)
	var col := VBoxContainer.new()
	card.add_child(col)
	var level := clampi(int(_state.get("magnet_level",0)),0,MAGNET_COSTS.size())
	col.add_child(Style.label("COIN MAGNET • LEVEL %d" % level,19,Style.GOLD))
	col.add_child(Style.label("Duration: %ds" % (10+2*level),15,Style.PAPER))
	if level >= MAGNET_COSTS.size():
		col.add_child(Style.label("MAX LEVEL",15,Style.SKY))
		return
	var price: int = MAGNET_COSTS[level]
	var button := Style.button("UPGRADE  ₹ %d" % price,true,"next")
	button.disabled = int(_state.get("coins_wallet",0))<price
	button.pressed.connect(func(): clicked.emit();magnet_upgrade_requested.emit())
	col.add_child(button)

func _outfit_card(row: Dictionary, buying: bool) -> void:
	var id := String(row["id"])
	var owned: bool = _state.get("owned_outfits",["classic"]).has(id)
	var selected := String(_state.get("selected_outfit","classic"))==id
	var price := int(row.get("cost",Store.OUTFIT_COSTS.get(id,0)))
	var token_cost := clampi(int(row.get("token_cost",1)),0,1000)
	var card := _card(Style.PAPER,Style.SKY if selected else Style.SUBTLE)
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation",Style.u(8))
	card.add_child(content)
	var swatch := PanelContainer.new()
	swatch.custom_minimum_size = Style.v(45,52)
	swatch.add_theme_stylebox_override("panel",Style.box(row["color"],13,8))
	content.add_child(swatch)
	var avatar := TextureRect.new()
	avatar.texture = Icons.icon("user" if owned else "lock")
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	avatar.modulate = Style.PAPER
	swatch.add_child(avatar)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(details)
	var name_label := Style.label(String(row["name"]),17)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(name_label)
	var desc := Style.label(String(row.get("desc","")),13,Style.MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(desc)
	var actions := VBoxContainer.new()
	actions.size_flags_horizontal = Control.SIZE_SHRINK_END
	content.add_child(actions)
	var action_text := "SELECTED" if selected else ("SELECT" if owned else (("FREE" if price==0 else "₹ %d" % price) if buying else "PREVIEW"))
	var action_icon := "check" if selected else ("user" if owned else ("coin" if buying else "lock"))
	var action := Style.button(action_text,true,action_icon)
	action.name="SelectSkin_"+id
	action.custom_minimum_size.x = Style.u(90)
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
			_notice.text = "%s • unlock for %d coins in Shop" % [String(row["name"]),price])
	actions.add_child(action)
	if buying and not owned and price>0 and token_cost>0 and int(_state.get("skin_tokens",0))>=token_cost:
		var token := Style.button("%d TOKEN%s" % [token_cost,"" if token_cost==1 else "S"],false,"star",Style.SKY)
		token.pressed.connect(func(): clicked.emit();token_redeem_requested.emit(id))
		actions.add_child(token)

func _warm_preview() -> void:
	var panel := _card(Style.INK,Style.SKY)
	_preview_card = panel
	var box := VBoxContainer.new()
	panel.add_child(box)
	_preview_name = Style.label("",21,Style.GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(_preview_name)
	_preview = SubViewportContainer.new()
	_preview.name = "Turntable"
	_preview.custom_minimum_size = Style.v(0,210)
	_preview.stretch = true
	_preview.stretch_shrink = 2
	_preview.mouse_filter = Control.MOUSE_FILTER_STOP
	_preview.gui_input.connect(_on_preview_input)
	box.add_child(_preview)
	_preview_world = SubViewport.new()
	_preview_world.size = Vector2i(320,160)
	_preview_world.transparent_bg = true
	_preview_world.own_world_3d = true
	_preview_world.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_preview.add_child(_preview_world)
	for row in SkinCatalog.rows():
		var id := String(row["id"])
		var scene: PackedScene = SkinCatalog.model(id)
		if scene==null:
			continue
		var actor := scene.instantiate() as Node3D
		_preview_world.add_child(actor)
		actor.rotation.y = -0.25
		Finish.apply_outfit(actor,id,SkinCatalog.material_role(id))
		actor.hide()
		actor.process_mode = Node.PROCESS_MODE_DISABLED
		_preview_actors[id] = actor
		var animator := SkinManager.animator(actor)
		if animator != null:
			_preview_animators[id] = animator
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
	camera_for_preview()
	box.add_child(Style.label("Swipe to rotate • live preview",13,Style.PAPER,HORIZONTAL_ALIGNMENT_CENTER))
	_park_preview()

func camera_for_preview() -> void:
	var camera := Camera3D.new()
	camera.position = Vector3(2.1,1.15,3.5)
	camera.fov = 35.0
	_preview_world.add_child(camera)
	camera.look_at(Vector3(0,0.90,0),Vector3.UP)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-32,-24,0)
	light.light_energy = 0.9
	light.shadow_enabled = false
	_preview_world.add_child(light)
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
					animator.play("idle")
				else:
					animator.pause()
		_preview_actor = next
	for row in SkinCatalog.rows():
		if row["id"]==_preview_id:
			_preview_name.text = String(row["name"])
			break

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
