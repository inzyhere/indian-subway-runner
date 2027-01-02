extends RefCounted
## Original playful palette, sourced CC0 Kenney game glyphs.
const INK := Color("#102e36")
const PAPER := Color("#fff2d0")
const TEAL := Color("#167f82")
const GOLD := Color("#ffca45")
const CORAL := Color("#e66b43")
const BLUE := Color("#2e70a1")
const ROOT := "res://assets/ui/kenney/"

static func icon(id: String) -> Texture2D:
	var custom:Dictionary={"coin":"coin","star":"token","podium":"medal","next":"headstart","shield":"shield","boost":"boost","gift":"gift","magnet":"magnet","board":"board","jetpack":"jet","multiplier":"multiplier"}
	if custom.has(id):
		return load("res://assets/ui/original_gear/"+String(custom[id])+".svg") as Texture2D
	return load(ROOT+id+".svg") as Texture2D

static func panel(color: Color, edge: Color, radius: int = 22, margin: int = 16, depth: int = 5) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = margin
	style.content_margin_bottom = margin
	style.shadow_color = Color(0.02,0.05,0.06,0.53)
	style.shadow_size = depth
	style.shadow_offset = Vector2(0,depth)
	return style

static func style_button(button: Button, color: Color, text_color: Color, symbol: String = "") -> void:
	button.add_theme_stylebox_override("normal",panel(color,color.lightened(0.23),16,10,4))
	button.add_theme_stylebox_override("hover",panel(color.lightened(0.09),color.lightened(0.30),16,10,4))
	button.add_theme_stylebox_override("pressed",panel(color.darkened(0.14),color.lightened(0.15),16,10,1))
	button.add_theme_stylebox_override("disabled",panel(Color("#344b50"),Color("#52666a"),16,10,1))
	button.add_theme_color_override("font_color",text_color)
	button.add_theme_color_override("font_hover_color",text_color)
	button.add_theme_color_override("font_pressed_color",text_color)
	button.add_theme_color_override("font_disabled_color",Color("#a1b0b1"))
	button.add_theme_font_size_override("font_size",22)
	if not symbol.is_empty():
		button.icon = icon(symbol)
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width",30)
		button.add_theme_color_override("icon_normal_color",text_color)
		button.add_theme_color_override("icon_hover_color",text_color)
		button.add_theme_color_override("icon_pressed_color",text_color)
		button.add_theme_color_override("icon_disabled_color",Color("#a1b0b1"))

static func button(text: String, symbol: String, color: Color, minimum: Vector2 = Vector2(0,72)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = minimum
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	style_button(b,color,INK if color==GOLD else PAPER,symbol)
	return b

static func label(text: String, size: int, color: Color = PAPER) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	return l
