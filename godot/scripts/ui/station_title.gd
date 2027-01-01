extends Control
## Original sign lettering and speed stripes, redrawn only on resize.
const Style = preload("res://scripts/ui/arcade_shell_theme.gd")

func _ready() -> void:
	custom_minimum_size.y = Style.u(122)
	mouse_filter = MOUSE_FILTER_IGNORE
	accessibility_name = "Indian Subway Runner"
	resized.connect(queue_redraw)

func _draw() -> void:
	var k := minf(size.x / 670.0, size.y / 183.0)
	var center := size * 0.5
	draw_set_transform(center, 0, Vector2.ONE * k)
	for direction in [-1, 1]:
		for line in 3:
			var x := 94.0 + (2 - line) * 3.0
			var y := -61.0 + line * 14.0
			var length := 140.0 - line * 26
			var a := Vector2(x * direction, y)
			var b := a + Vector2(length * direction, 0)
			draw_line(a, b, Style.INK, 15, true)
			draw_line(a, b, Style.GOLD if line != 1 else Style.PAPER, 8, true)
	_line("INDIAN", 62, -25, Style.PAPER, 14)
	_line("SUBWAY RUNNER", 100, 66, Color("#FFB529"), 19)

func _line(title: String, px: int, baseline: int, fill: Color, outline: int) -> void:
	var font := Style.display_font()
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var start := Vector2(-width * 0.5 - 4, baseline)
	draw_string_outline(font, start + Vector2(0, 7), title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Style.INK)
	draw_string_outline(font, start, title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Style.INK)
	draw_string(font, start, title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, fill)
