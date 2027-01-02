extends Control
## One pooled, read-only control for the next earned gear and live countdown.
## Original gear silhouettes, with numeric accessible status.
const Style = preload("res://scripts/ui/arcade_shell_theme.gd")
const BOARD = preload("res://assets/ui/original_gear/board.svg")
const JET = preload("res://assets/ui/original_gear/jet.svg")
var fraction := 0.0
var display_value := ""
var gear_name := ""
var _active := false
var _last_visible_fraction := -1

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Style.v(83,104)
	resized.connect(queue_redraw)

func update_gear(mode:int,next_mode:int,charge:int,target:int,remaining:float,grace:float) -> void:
	var active := mode != 0
	var icon_id := mode if active else next_mode
	var name_value := "JET" if icon_id==2 else "BOARD"
	var duration := 7.0 if icon_id==2 else 9.0
	var value := clampf(remaining/duration,0.0,1.0) if active else clampf(float(charge)/maxi(1,target),0.0,1.0)
	var numeral := "%ds"%ceili(remaining) if active else "%d/%d"%[charge,target]
	if not active and grace>0.0:
		name_value="CLEAR"
		numeral="%ds"%ceili(grace)
		value=clampf(grace/1.2,0.0,1.0)
	var visual_fraction := roundi(value*120.0)
	if name_value==gear_name and numeral==display_value and visual_fraction==_last_visible_fraction and active==_active: return
	gear_name=name_value
	display_value=numeral
	fraction=value
	_active=active
	_last_visible_fraction=visual_fraction
	accessibility_name="%s %s"%[gear_name,display_value]
	queue_redraw()

func _draw() -> void:
	var center := Vector2(size.x*0.5,Style.u(40))
	var r := float(Style.u(35))
	var thickness := float(Style.u(5))
	draw_circle(center+Vector2(0,3),r+5,Color(0.0,0.08,0.16,0.4),true,-1,true)
	draw_circle(center,r+4,Style.INK,true,-1,true)
	draw_circle(center,r+1,Color("#D9ECF8"),true,-1,true)
	draw_circle(center,r-7,Style.PAPER,true,-1,true)
	draw_arc(center,r-3,-PI/2.0,3.0*PI/2.0,48,Color("#A2BBD1"),thickness,true)
	if fraction>0.0:
		draw_arc(center,r-3,-PI/2.0,-PI/2.0+TAU*fraction,48,Style.GREEN if _active else Style.GOLD,thickness,true)
	var side := float(Style.u(45))
	var icon:Texture2D = JET if gear_name=="JET" else BOARD
	draw_texture_rect(icon,Rect2(center-Vector2.ONE*side*0.5,Vector2.ONE*side),false)
	var font:=Style.display_font()
	var title_x := center.x-font.get_string_size(gear_name,HORIZONTAL_ALIGNMENT_LEFT,-1,Style.u(13)).x*0.5
	var readout_x:=center.x-font.get_string_size(display_value,HORIZONTAL_ALIGNMENT_LEFT,-1,Style.u(17)).x*0.5
	draw_string_outline(font,Vector2(title_x,Style.u(88)),gear_name,HORIZONTAL_ALIGNMENT_LEFT,-1,Style.u(13),5,Style.INK)
	draw_string(font,Vector2(title_x,Style.u(88)),gear_name,HORIZONTAL_ALIGNMENT_LEFT,-1,Style.u(13),Style.PAPER)
	draw_string_outline(font,Vector2(readout_x,Style.u(103)),display_value,HORIZONTAL_ALIGNMENT_LEFT,-1,Style.u(17),5,Style.INK)
	draw_string(font,Vector2(readout_x,Style.u(103)),display_value,HORIZONTAL_ALIGNMENT_LEFT,-1,Style.u(17),Style.PAPER)
