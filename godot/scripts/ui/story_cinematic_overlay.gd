extends Control
## Prewarmed, transparent layer for both short and extended story sequences.
signal skip_requested
signal pause_requested
const Style=preload("res://scripts/ui/arcade_shell_theme.gd")
var _safe:MarginContainer
var _skip:Button
var _pause:Button
var _transition:ColorRect

func _ready()->void:
	name="StoryCinematicOverlay"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_transition=ColorRect.new()
	_transition.name="EditorialFade"
	_transition.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_transition.color=Color(0.018,0.025,0.04,0.0)
	add_child(_transition)
	_transition.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_transition.hide()
	_safe=MarginContainer.new()
	_safe.name="StorySafeArea"
	_safe.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(_safe)
	_safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stack:=VBoxContainer.new()
	stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_safe.add_child(stack)
	var controls:=HBoxContainer.new()
	controls.name="StoryControls"
	controls.mouse_filter=Control.MOUSE_FILTER_IGNORE
	controls.add_theme_constant_override("separation",Style.u(10))
	stack.add_child(controls)
	_pause=Style.button("",false,"pause",Style.INK)
	_pause.name="PauseStory"
	_pause.tooltip_text="Pause story"
	_pause.focus_mode=Control.FOCUS_NONE
	_pause.pressed.connect(func(): pause_requested.emit())
	controls.add_child(_pause)
	var gap:=Control.new()
	gap.mouse_filter=Control.MOUSE_FILTER_IGNORE
	gap.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	controls.add_child(gap)
	_skip=Style.button("SKIP",false,"next",Style.PAPER)
	_skip.name="SkipStory"
	_skip.tooltip_text="Skip story (Enter, Space or S)"
	_skip.focus_mode=Control.FOCUS_NONE
	_skip.pressed.connect(func(): skip_requested.emit())
	controls.add_child(_skip)
	stack.add_child(Style.spacer())
	resized.connect(_layout_safe_area)
	_layout_safe_area()
	hide()

func _layout_safe_area()->void:
	if is_instance_valid(_safe):Style.apply_safe_area(self,_safe)

func project(active:bool)->void:
	visible=active
	if is_instance_valid(_skip):_skip.disabled=not active
	if is_instance_valid(_pause):_pause.disabled=not active

func set_transition_opacity(amount:float)->void:
	if not is_instance_valid(_transition):return
	_transition.color.a=clampf(amount,0.0,1.0)
	_transition.visible=amount>0.001
