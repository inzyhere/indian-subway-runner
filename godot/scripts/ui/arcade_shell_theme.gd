extends RefCounted
## Shared UI primitives; no asset dependency or runtime shader effects.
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

static func u(value: float) -> int:
	return roundi(value * SCALE)

static func v(x: float, y: float) -> Vector2:
	return Vector2(u(x),u(y))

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

static func button(value: String, primary: bool = false, symbol: String = "", accent: Color = Color.TRANSPARENT) -> Button:
	var result := Button.new()
	result.text = value
	result.custom_minimum_size = v(48, 48)
	result.focus_mode = Control.FOCUS_ALL
	result.add_theme_font_size_override("font_size", u(17))
	var fill := accent if accent.a>0.0 else (GOLD if primary else INK)
	var text_color := INK if fill.get_luminance()>0.32 else PAPER
	result.add_theme_color_override("font_color", text_color)
	result.add_theme_color_override("font_hover_color", text_color)
	result.add_theme_color_override("font_pressed_color", text_color)
	result.add_theme_color_override("font_focus_color", text_color)
	result.add_theme_color_override("font_disabled_color", MUTED)
	result.add_theme_stylebox_override("normal", box(fill, 15, 8))
	result.add_theme_stylebox_override("hover", box(fill.lightened(0.10), 15, 8))
	result.add_theme_stylebox_override("pressed", box(fill.darkened(0.12), 15, 8))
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

## Convert screen safe rectangle into canvas logical coordinates under root-window
## canvas_items stretching; on desktop/headless use outer padding only.
static func apply_safe_area(root: Control, safe: MarginContainer) -> void:
	var padding := u(14)
	var left := padding
	var right := padding
	var top := padding
	var bottom := padding
	if OS.has_feature("mobile"):
		var area := DisplayServer.get_display_safe_area()
		var window_size := Vector2(DisplayServer.window_get_size())
		var window_origin := Vector2(DisplayServer.window_get_position())
		if area.size.x > 0 and area.size.y > 0 and window_size.x > 0.0 and window_size.y > 0.0:
			var clipped := area.intersection(Rect2i(Vector2i(window_origin),Vector2i(window_size)))
			if not clipped.has_area():
				clipped = Rect2i(Vector2i(window_origin), Vector2i(window_size))
			var ratio := root.size / window_size
			var area_start := Vector2(clipped.position) - window_origin
			var area_end := Vector2(clipped.end) - window_origin
			left += ceili(clampf(area_start.x, 0.0, window_size.x) * ratio.x)
			right += ceili(clampf(window_size.x - area_end.x, 0.0, window_size.x) * ratio.x)
			top += ceili(clampf(area_start.y, 0.0, window_size.y) * ratio.y)
			bottom += ceili(clampf(window_size.y - area_end.y, 0.0, window_size.y) * ratio.y)
	safe.add_theme_constant_override("margin_left", left)
	safe.add_theme_constant_override("margin_right", right)
	safe.add_theme_constant_override("margin_top", top)
	safe.add_theme_constant_override("margin_bottom", bottom)
