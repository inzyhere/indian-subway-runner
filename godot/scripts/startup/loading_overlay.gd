extends CanvasLayer
## A single persistent presentation covers threaded loading, world build
## and mobile shader warmup. Never replace it with a second artwork frame.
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
	caption.add_theme_color_override("font_color",Color.WHITE)
	caption.add_theme_color_override("font_outline_color",Color.BLACK)
	caption.add_theme_constant_override("outline_size",6)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -128
	caption.offset_bottom = -92
	report(0.0,"Loading railway…")

func report(value:float, message:String) -> void:
	bar.value = maxf(bar.value,clampf(value,0.0,1.0))
	caption.text = message

func fail(message:String) -> void:
	caption.text = message
	bar.hide()
