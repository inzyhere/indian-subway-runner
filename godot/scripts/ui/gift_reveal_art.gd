extends Control
## Original game gift artwork, split at the visible lid seam.
## Whole-control shake and sparkle are driven by the owning shell; this node is
## visual only and never discloses any reward before persistent commit.
const CLOSED = preload("res://assets/ui/original_gear/gift.svg")
const LID = preload("res://assets/ui/original_gear/gift-lid.svg")
const BASE = preload("res://assets/ui/original_gear/gift-base.svg")
var opened := false

func set_opened(value: bool) -> void:
	opened = value
	queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var center:=size*0.5
	var width:=minf(minf(size.x,size.y)*0.86,144.0)
	var sprite:=Rect2(center-Vector2.ONE*width*0.5,Vector2.ONE*width)
	if not opened:
		draw_texture_rect(CLOSED,sprite,false)
		return
	# The seam opens onto a gold prize light, then the shell shows the actual
	# durable reward as text beneath it.
	draw_circle(center+Vector2(0,width*0.08),width*0.43,Color("#FFF0A0"),true,-1,true)
	draw_colored_polygon(PackedVector2Array([sprite.position+Vector2(.05,.43)*width,sprite.position+Vector2(.32,.66)*width,sprite.position+Vector2(.94,.45)*width,sprite.position+Vector2(.74,.26)*width]),Color("#FFD75E"))
	draw_texture_rect(BASE,sprite,false)
	draw_texture_rect(LID,Rect2(sprite.position-Vector2(0,width*.22),sprite.size),false)
