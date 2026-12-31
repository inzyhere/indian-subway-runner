extends Control
## Lightweight vector fixture. A licensed icon texture may replace this node.
var opened := false

func set_opened(value: bool) -> void:
	opened = value
	queue_redraw()

func _ready() -> void:
	resized.connect(queue_redraw)

func _draw() -> void:
	var c := size * 0.5
	var w := minf(minf(size.x,size.y),144.0)
	var s := w / 96.0
	var dark := Color("#174566")
	var turquoise := Color("#34D2B0")
	var yellow := Color("#FFCF52")
	var ribbon := Color("#FBAF41")
	draw_rect(Rect2(c + Vector2(-30, -12)*s, Vector2(60, 41)*s), dark)
	draw_rect(Rect2(c + Vector2(-27, -9)*s, Vector2(54, 35)*s), turquoise)
	draw_rect(Rect2(c + Vector2(-6,-9)*s, Vector2(12, 35)*s), yellow)
	var lid_y := -36.0 if opened else -18.0
	draw_rect(Rect2(c + Vector2(-35, lid_y)*s, Vector2(70, 13)*s), dark)
	draw_rect(Rect2(c + Vector2(-32,lid_y+3.0)*s, Vector2(64, 7)*s), yellow)
	draw_rect(Rect2(c + Vector2(-6,lid_y+3.0)*s, Vector2(12, 7)*s), ribbon)
	var bow := c + Vector2(0,lid_y)*s
	draw_polyline(PackedVector2Array([bow,bow+Vector2(-18,-9)*s,bow+Vector2(-10,-18)*s,bow]),ribbon,4.0*s,true)
	draw_polyline(PackedVector2Array([bow,bow+Vector2(18,-9)*s,bow+Vector2(10,-18)*s,bow]),ribbon,4.0*s,true)
