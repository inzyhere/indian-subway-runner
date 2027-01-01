extends VBoxContainer
## One still render per selection. No ongoing 3D preview when the shop is idle.
const Style = preload("res://scripts/ui/arcade_shell_theme.gd")
const Skyrail = preload("res://scripts/player/skyrail.gd")
signal clicked

var gear: Skyrail
var titles: Array
var cursor: int
var _caption: Label
var _view: SubViewport
var _model: MeshInstance3D
var _action: Button

func configure(source: Skyrail) -> void:
	name = "Hoverboards"
	gear = source
	titles = gear.designs.keys()
	cursor = maxi(0,titles.find(gear.selected))
	_caption = Style.display_label("",21,Style.INK,HORIZONTAL_ALIGNMENT_CENTER)
	_caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_caption)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",Style.u(5))
	add_child(row)
	if titles.size() > 8:
		_arrow(row,-8)
	_arrow(row,-1)
	var stage := SubViewportContainer.new()
	stage.custom_minimum_size = Style.v(100,98)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.stretch = true
	row.add_child(stage)
	_arrow(row,1)
	if titles.size() > 8:
		_arrow(row,8)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	stage.add_child(_view)
	stage.resized.connect(_reframe.bind(stage))
	var lens := Camera3D.new()
	lens.name = "Lens"
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.keep_aspect = Camera3D.KEEP_WIDTH
	_view.add_child(lens)
	lens.position = Vector3(0,3.2,1.6)
	lens.look_at(Vector3.ZERO)
	for side in [-1,1]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-46,side*44,0)
		light.light_energy = .95 if side == 1 else .50
		_view.add_child(light)
	_model = MeshInstance3D.new()
	_model.rotation.y = 1.44
	_view.add_child(_model)
	_action = Style.button("",true,"check",Style.GOLD)
	_action.name = "EquipBoard"
	_action.pressed.connect(_equip)
	add_child(_action)
	_reframe(stage)
	_step(0)

func _reframe(stage: Control) -> void:
	var lens := _view.get_node_or_null("Lens") as Camera3D
	if lens != null:
		lens.size = maxf(1.86,1.24*stage.size.x/maxf(stage.size.y,1.0))
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE

func _arrow(row: HBoxContainer, step: int) -> void:
	var icon := "arrow-left" if step < 0 else "next"
	var skip := absi(step) > 1
	var button := Style.button("%+d"%step if skip else "",true,"" if skip else icon,Style.VIOLET if skip else Style.SKY)
	button.name = ("Previous" if step < 0 else "Next") + ("Group" if skip else "Board")
	button.accessibility_name = ("Back " if step < 0 else "Forward ") + str(absi(step)) + (" boards" if skip else " board")
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(_step.bind(step))
	row.add_child(button)

func _step(step: int) -> void:
	if step != 0:
		clicked.emit()
	cursor = posmod(cursor+step,titles.size())
	var title: String = titles[cursor]
	_caption.text = "HOVERBOARDS   •   %s    %d / %d" % [title.to_upper(),cursor+1,titles.size()]
	_model.mesh = gear.preview(title)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_action.disabled = _model.mesh == null or gear.selected == title
	_action.text = "EQUIPPED" if gear.selected == title else "EQUIP BOARD"
	if _model.mesh == null:
		_action.text = "UNAVAILABLE"

func _equip() -> void:
	clicked.emit()
	if gear.equip(titles[cursor]) == OK:
		_step(0)
	else:
		_action.text = "COULD NOT EQUIP · RETRY"
