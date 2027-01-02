extends RefCounted
## Cream / sky / emerald / gold arcade design system. CC0 icons, OFL fonts; shared nine-slice textures.
const WHITE := Color.WHITE
const INK := Color("#143452")
const PAPER := Color("#F8FAFC")
const SKY := Color("#0EA5E9")
const GOLD := Color("#FACC15")
const TERRACOTTA := Color("#EF4444")
const SUBTLE := Color("#D9E8F2")
const NAVY_LIGHT := Color("#1682BC")
const MUTED := Color("#506C86")
const LegacyIcons = preload("res://scripts/ui/arcade_theme.gd")
const SCALE := 1.5
const SHOW_FONT = preload("res://assets/fonts/BarlowCondensed_700Bold_Italic.ttf")
const BODY_FONT = preload("res://assets/fonts/Nunito_700Bold.ttf")
const HINDI_FONT = preload("res://assets/fonts/NotoSansDevanagari-Bold.ttf")
const STATION_WALL = preload("res://assets/ui/arcade/station-wall.svg")
const VIOLET := Color("#2463A8")
const GREEN := Color("#22C55E")
static var _style_textures: Dictionary={}

static func u(value: float) -> int:
	return roundi(value * SCALE)

static func v(x: float, y: float) -> Vector2:
	return Vector2(u(x),u(y))

## Logical target under canvas_items stretch, using physical Android display DPI when reported.
## 72 is the minimum reference hitbox at 480-dp design width.
static func minimum_touch_logical(window_size: Vector2, dpi: float) -> int:
	if window_size.x<=0.0 or window_size.y<=0.0 or dpi<=0.0:
		return u(48)
	var window_scale := minf(window_size.x/720.0,window_size.y/1280.0)
	return maxi(u(48),ceili(48.0*dpi/160.0/maxf(window_scale,0.001)))

static func touch_target() -> int:
	if not OS.has_feature("mobile"):
		return u(48)
	return minimum_touch_logical(Vector2(DisplayServer.window_get_size()),float(DisplayServer.screen_get_dpi()))

static func enforce_touch_targets(control: Node) -> void:
	if control is BaseButton:
		var button := control as BaseButton
		var minimum := float(touch_target())
		button.custom_minimum_size=Vector2(maxf(button.custom_minimum_size.x,minimum),maxf(button.custom_minimum_size.y,minimum))
	elif control is Slider:
		var slider := control as Slider
		slider.custom_minimum_size.y=maxf(slider.custom_minimum_size.y,float(touch_target()))
	for child in control.get_children():
		if child is Control:
			enforce_touch_targets(child)

static func display_font() -> Font:
	return SHOW_FONT

## Shared textures retain the upstream frame and highlight; content margins are independent.
static func arcade_box(asset: String, margin: int) -> StyleBoxTexture:
	if not _style_textures.has(asset):
		_style_textures[asset]=load("res://assets/ui/arcade/"+asset+".png") as Texture2D
	var texture:Texture2D=_style_textures[asset]
	var style:=StyleBoxTexture.new()
	style.texture=texture
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		var tex_margin:=24 if side in [SIDE_LEFT,SIDE_RIGHT] else 18
		if asset.begins_with("panel-"): tex_margin=18
		if asset=="title-ribbon": tex_margin=22 if side in [SIDE_LEFT,SIDE_RIGHT] else 16
		if asset.begins_with("stat-") or asset.begins_with("slider-"): tex_margin=6
		style.set_texture_margin(side,tex_margin)
		style.set_content_margin(side,u(margin))
	return style

static func asset_color(fill:Color,pressed:bool=false) -> String:
	var base:="purple"
	if fill==GOLD: base="gold"
	elif fill==GREEN: base="green"
	elif fill==SKY: base="cyan"
	elif fill==TERRACOTTA: base="pink"
	elif fill==PAPER or fill==SUBTLE: base="paper"
	elif fill==INK: base="navy"
	return "button-"+base+("-pressed" if pressed else "")

static func display_label(value: String, font_size: int,color: Color=INK,align: HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var result:=label(value,font_size,color,align)
	result.add_theme_font_override("font",display_font())
	return result

static func box(fill: Color, radius: int, pad: int = 10, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(u(radius))
	style.set_border_width_all(u(2) if border.a > 0.0 else 0)
	style.border_color = border
	style.content_margin_left = u(pad)
	style.content_margin_right = u(pad)
	style.content_margin_top = u(pad)
	style.content_margin_bottom = u(pad)
	return style

static func label(value: String, font_size: int, color: Color = INK, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var result := Label.new()
	result.text = value
	result.add_theme_font_override("font",BODY_FONT)
	result.add_theme_font_size_override("font_size", u(font_size))
	result.add_theme_color_override("font_color", color)
	result.horizontal_alignment = align
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

static func button_box(fill: Color,pressed: bool=false) -> StyleBoxTexture:
	return arcade_box(asset_color(fill,pressed),8)

static func button(value: String, primary: bool = false, symbol: String = "", accent: Color = Color.TRANSPARENT) -> Button:
	var result := Button.new()
	result.text = value
	result.custom_minimum_size = Vector2.ONE*float(touch_target())
	result.focus_mode = Control.FOCUS_ALL
	result.add_theme_font_size_override("font_size", u(17))
	result.add_theme_font_override("font",BODY_FONT if not primary else SHOW_FONT)
	var fill := accent if accent.a>0.0 else (GREEN if primary else SKY)
	var text_color := INK if fill in [GOLD,GREEN,PAPER,SUBTLE,SKY] else PAPER
	if fill==TERRACOTTA: text_color=PAPER
	result.add_theme_color_override("font_outline_color",Color("#143452") if text_color==PAPER else fill.lightened(0.12))
	result.add_theme_constant_override("outline_size",1)
	result.add_theme_color_override("font_color", text_color)
	result.add_theme_color_override("font_hover_color", text_color)
	result.add_theme_color_override("font_pressed_color", text_color)
	result.add_theme_color_override("font_focus_color", text_color)
	result.add_theme_color_override("font_disabled_color", MUTED)
	result.add_theme_stylebox_override("normal", button_box(fill))
	result.add_theme_stylebox_override("hover", button_box(fill))
	result.add_theme_stylebox_override("pressed", button_box(fill,true))
	result.add_theme_stylebox_override("disabled", arcade_box("button-paper-pressed",8))
	result.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, 15, 8, GOLD if fill.get_luminance()<0.32 else INK))
	if value.is_empty() and not symbol.is_empty():
		var hints:Dictionary={"cog":"Settings","pause":"Pause","arrow-left":"Back","arrow-right":"Next","next":"Next","reload":"Retry"}
		result.accessibility_name=String(hints.get(symbol,symbol.capitalize()))
	if not symbol.is_empty():
		result.icon = LegacyIcons.icon(symbol)
		result.expand_icon = true
		result.add_theme_constant_override("icon_max_width", u(22))
		result.add_theme_color_override("icon_normal_color", text_color)
		result.add_theme_color_override("icon_hover_color", text_color)
		result.add_theme_color_override("icon_pressed_color", text_color)
		result.add_theme_color_override("icon_disabled_color", MUTED)
		result.add_theme_color_override("icon_focus_color",text_color)
	result.button_down.connect(func():
		result.pivot_offset=result.size*0.5
		_animate_press(result,Vector2(0.98,0.98)))
	result.button_up.connect(func(): _animate_press(result,Vector2.ONE))
	return result

static func _animate_press(button:Button, target:Vector2)->void:
	if not button.is_inside_tree(): return
	var old:Tween=button.get_meta("press_tween",null)
	if is_instance_valid(old): old.kill()
	var animation:=button.create_tween()
	animation.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	animation.tween_property(button,"scale",target,0.075).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	button.set_meta("press_tween",animation)

static func nav_button(value: String,symbol: String,accent: Color) -> Button:
	var result:=button(value,false,symbol,accent)
	result.custom_minimum_size.y=u(76)
	result.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	result.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	result.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
	result.alignment=HORIZONTAL_ALIGNMENT_CENTER
	result.add_theme_constant_override("icon_max_width",u(29))
	result.add_theme_constant_override("h_separation",0)
	result.add_theme_font_size_override("font_size",u(13))
	var stamps:Dictionary={"Characters":"characters","Shop":"shop","Missions":"missions","Records":"records"}
	if stamps.has(value):
		result.icon=load("res://assets/ui/arcade/"+String(stamps[value])+".png") as Texture2D
		for key in ["icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color","icon_disabled_color"]:
			result.add_theme_color_override(key,WHITE)
	return result

static func panel(name_value: String, fill: Color, radius: int, pad: int, edge: Color = Color.TRANSPARENT) -> PanelContainer:
	var result := PanelContainer.new()
	result.name = name_value
	var panel_asset:="panel-navy"
	if fill==PAPER or fill==SUBTLE: panel_asset="panel-paper"
	elif fill==GOLD: panel_asset="panel-gold"
	elif fill==SKY: panel_asset="panel-cyan"
	elif fill==TERRACOTTA: panel_asset="panel-pink"
	elif fill==INK: panel_asset="panel-navy"
	elif fill in [NAVY_LIGHT,VIOLET]: panel_asset="panel-purple"
	elif fill==GREEN: panel_asset="panel-green"
	result.add_theme_stylebox_override("panel",arcade_box(panel_asset,pad))
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

static func spacer() -> Control:
	var result := Control.new()
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return result

## Pure safe-area math. Cutouts absent from the OS safe rect are ignored;
## intersecting punch holes reserve the nearest edge, protecting the whole rectangular UI.
static func safe_margins(logical_size: Vector2,window_rect: Rect2i,display_safe: Rect2i,cutouts: Array[Rect2i]) -> Vector4i:
	var padding := u(14)
	if window_rect.size.x<=0 or window_rect.size.y<=0:
		return Vector4i(padding,padding,padding,padding)
	var safe := display_safe.intersection(window_rect)
	if not safe.has_area():
		safe=window_rect
	var left := safe.position.x-window_rect.position.x
	var top := safe.position.y-window_rect.position.y
	var right := window_rect.end.x-safe.end.x
	var bottom := window_rect.end.y-safe.end.y
	for raw in cutouts:
		var cut:=raw.intersection(window_rect)
		if not cut.has_area() or not cut.intersects(safe):
			continue
		var distances: Array[int]=[cut.position.x-window_rect.position.x,cut.position.y-window_rect.position.y,window_rect.end.x-cut.end.x,window_rect.end.y-cut.end.y]
		var edge:=distances.find(distances.min())
		match edge:
			0: left=maxi(left,cut.end.x-window_rect.position.x)
			1: top=maxi(top,cut.end.y-window_rect.position.y)
			2: right=maxi(right,window_rect.end.x-cut.position.x)
			3: bottom=maxi(bottom,window_rect.end.y-cut.position.y)
	var ratio:=logical_size/Vector2(window_rect.size)
	return Vector4i(padding+ceili(left*ratio.x),padding+ceili(top*ratio.y),padding+ceili(right*ratio.x),padding+ceili(bottom*ratio.y))

## canvas_items/keep_width root conversion; desktop/headless padding is deterministic.
static func apply_safe_area(root: Control, safe: MarginContainer) -> void:
	var padding := u(14)
	var margins:=Vector4i(padding,padding,padding,padding)
	if OS.has_feature("mobile"):
		var window_rect:=Rect2i(DisplayServer.window_get_position(),DisplayServer.window_get_size())
		var cutouts: Array[Rect2i]=[]
		for cut in DisplayServer.get_display_cutouts():
			cutouts.append(Rect2i(cut))
		margins=safe_margins(root.size,window_rect,DisplayServer.get_display_safe_area(),cutouts)
	for i in range(4):
		safe.add_theme_constant_override(["margin_left","margin_top","margin_right","margin_bottom"][i],margins[i])
	enforce_touch_targets(root)
