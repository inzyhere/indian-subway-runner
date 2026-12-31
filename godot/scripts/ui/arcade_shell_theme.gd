extends RefCounted
## Shared UI primitives; no asset dependency or runtime shader effects.
const WHITE := Color.WHITE
const INK := Color("#10283D")
const PAPER := Color("#FFF3D8")
const SKY := Color("#18B8A6")
const GOLD := Color("#FFBF36")
const TERRACOTTA := Color("#C65335")
const SUBTLE := Color("#E9DCC0")
const NAVY_LIGHT := Color("#24445B")
const MUTED := Color("#51687A")
const LegacyIcons = preload("res://scripts/ui/arcade_theme.gd")
const SCALE := 1.5
static var _display_font: FontVariation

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
	if _display_font==null:
		# Reuse Godot's bundled fallback font. No unverified font download.
		_display_font=FontVariation.new()
		_display_font.base_font=ThemeDB.fallback_font
		_display_font.variation_embolden=0.9
	return _display_font

static func display_label(value: String, font_size: int,color: Color=INK,align: HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var result:=label(value,font_size,color,align)
	result.add_theme_font_override("font",display_font())
	return result

static func box(fill: Color, radius: int, pad: int = 10, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(u(radius))
	style.set_border_width_all(u(1.5) if border.a > 0.0 else 0)
	style.border_color = border
	style.content_margin_left = u(pad)
	style.content_margin_right = u(pad)
	style.content_margin_top = u(pad)
	style.content_margin_bottom = u(pad)
	return style

static func label(value: String, font_size: int, color: Color = INK, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var result := Label.new()
	result.text = value
	result.add_theme_font_size_override("font_size", u(font_size))
	result.add_theme_color_override("font_color", color)
	result.horizontal_alignment = align
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

static func button_box(fill: Color,pressed: bool=false) -> StyleBoxFlat:
	var style:=box(fill,15,8,fill.lightened(0.13))
	style.shadow_color=Color(0.02,0.06,0.10,0.25)
	style.shadow_size=u(1 if pressed else 3)
	style.shadow_offset=Vector2(0,u(1 if pressed else 3))
	return style

static func button(value: String, primary: bool = false, symbol: String = "", accent: Color = Color.TRANSPARENT) -> Button:
	var result := Button.new()
	result.text = value
	result.custom_minimum_size = Vector2.ONE*float(touch_target())
	result.focus_mode = Control.FOCUS_ALL
	result.add_theme_font_size_override("font_size", u(17))
	if primary:
		result.add_theme_font_override("font",display_font())
	var fill := accent if accent.a>0.0 else (GOLD if primary else INK)
	var text_color := INK if fill.get_luminance()>0.32 else PAPER
	result.add_theme_color_override("font_color", text_color)
	result.add_theme_color_override("font_hover_color", text_color)
	result.add_theme_color_override("font_pressed_color", text_color)
	result.add_theme_color_override("font_focus_color", text_color)
	result.add_theme_color_override("font_disabled_color", MUTED)
	result.add_theme_stylebox_override("normal", button_box(fill))
	result.add_theme_stylebox_override("hover", button_box(fill.lightened(0.10)))
	result.add_theme_stylebox_override("pressed", button_box(fill.darkened(0.12),true))
	result.add_theme_stylebox_override("disabled", box(SUBTLE, 15, 8))
	result.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, 15, 8, GOLD if fill.get_luminance()<0.32 else INK))
	if not symbol.is_empty():
		result.icon = LegacyIcons.icon(symbol)
		result.expand_icon = true
		result.add_theme_constant_override("icon_max_width", u(22))
		result.add_theme_color_override("icon_normal_color", text_color)
		result.add_theme_color_override("icon_hover_color", text_color)
		result.add_theme_color_override("icon_pressed_color", text_color)
		result.add_theme_color_override("icon_disabled_color", MUTED)
		result.add_theme_color_override("icon_focus_color",text_color)
	return result

static func panel(name_value: String, fill: Color, radius: int, pad: int, edge: Color = Color.TRANSPARENT) -> PanelContainer:
	var result := PanelContainer.new()
	result.name = name_value
	result.add_theme_stylebox_override("panel", box(fill, radius, pad,edge))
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

## canvas_items/expand root conversion; desktop/headless padding is deterministic.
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
