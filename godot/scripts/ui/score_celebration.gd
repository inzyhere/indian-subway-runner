extends Control
## Original, static radial arc art; no textures, particles, or per-frame allocations.
## Under a modal, never consumes touch or keyboard input.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var center := size * 0.5
	var radius := size.length()
	draw_rect(Rect2(Vector2.ZERO,size),Color("#FBBF24"))
	for i in range(12):
		var a := TAU * i / 12.0
		var b := a + TAU / 24.0
		draw_colored_polygon(PackedVector2Array([center, center+Vector2.RIGHT.rotated(a)*radius, center+Vector2.RIGHT.rotated(b)*radius]), Color("#FFD965"))
	for i in range(3):
		draw_circle(center, radius*(0.27-0.07*i),Color(1.0,0.94,0.65,0.17))
