extends CanvasLayer
## A single persistent presentation covers threaded loading, world build
## and mobile shader warmup. Never replace it with a second artwork frame.
const Style = preload("res://scripts/ui/arcade_shell_theme.gd")
const GROUP := "RunnerStartupOverlay"
var bar: ProgressBar
var caption: Label

func _ready() -> void:
	name = "RunnerLoadingOverlay"
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GROUP)
	var cover := TextureRect.new()
	cover.texture = preload("res://assets/ui/runner_splash.png")
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar = ProgressBar.new()
	bar.name = "ActualWarmupProgress"
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background",Style.arcade_box("stat-frame",0))
	bar.add_theme_stylebox_override("fill",Style.arcade_box("stat-fill",0))
	bar.max_value = 1.0
	bar.step = 0.0
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 42
	bar.offset_right = -42
	bar.offset_top = -85
	bar.offset_bottom = -69
	caption = Label.new()
	caption.name = "LoadingLabel"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_override("font",Style.BODY_FONT)
	caption.add_theme_font_size_override("font_size",Style.u(18))
	caption.add_theme_color_override("font_color",Style.PAPER)
	caption.add_theme_color_override("font_outline_color",Color.BLACK)
	caption.add_theme_constant_override("outline_size",6)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -128
	caption.offset_bottom = -92
	get_viewport().size_changed.connect(_layout_safe)
	_layout_safe()
	report(0.0,"Loading railway…")

func report(value:float, message:String) -> void:
	bar.value = maxf(bar.value,clampf(value,0.0,1.0))
	caption.text = message

func fail(message:String) -> void:
	caption.text = message
	bar.hide()

func _layout_safe() -> void:
	var margins := Vector4i(Style.u(14),Style.u(14),Style.u(14),Style.u(14))
	if OS.has_feature("mobile"):
		var cuts: Array[Rect2i]=[]
		for cut in DisplayServer.get_display_cutouts():
			cuts.append(Rect2i(cut))
		margins=Style.safe_margins(get_viewport().get_visible_rect().size,Rect2i(DisplayServer.window_get_position(),DisplayServer.window_get_size()),DisplayServer.get_display_safe_area(),cuts)
	bar.offset_left=42+margins.x
	bar.offset_right=-42-margins.z
	bar.offset_top=-85-margins.w
	bar.offset_bottom=-69-margins.w
	caption.offset_left=margins.x
	caption.offset_right=-margins.z
	caption.offset_top=-128-margins.w
	caption.offset_bottom=-92-margins.w
