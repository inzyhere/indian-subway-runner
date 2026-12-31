class_name RunnerArcadeHUD
extends Control

signal pause_requested

const Style = preload("res://scripts/ui/arcade_shell_theme.gd")

var _safe: MarginContainer
var _score_label: Label
var _mult_label: Label
var _coins_label: Label
var _magnet_panel: PanelContainer
var _magnet_bar: ProgressBar
var _magnet_label: Label
var _gap_label: Label
var _gap_bar: ProgressBar
var _distance_label: Label
var _bonus_label: Label
var _bonus_panel: PanelContainer
var _cached_gap := ""
var _cached_distance := -1
var _cached_bonus := ""
var _coin_tween: Tween
var _cached_score := -1
var _cached_multiplier := -1
var _cached_coins := -1
var _cached_seconds := -1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_safe = MarginContainer.new()
	_safe.name = "SafeArea"
	_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe)
	_safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var top := HBoxContainer.new()
	top.name = "TopRow"
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	top.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_theme_constant_override("separation", Style.u(8))
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe.add_child(top)

	var left := VBoxContainer.new()
	left.name = "LeftStack"
	left.add_theme_constant_override("separation", Style.u(6))
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(left)
	var pause := Style.button("",false,"pause")
	pause.name = "Pause"
	pause.custom_minimum_size = Style.v(52, 52)
	pause.add_theme_font_size_override("font_size", Style.u(24))
	pause.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pause.tooltip_text = "Pause"
	pause.pressed.connect(func(): pause_requested.emit())
	left.add_child(pause)
	var tc_panel := Style.panel("CompactTC",Style.PAPER,13,7)
	tc_panel.custom_minimum_size.x = Style.u(112)
	tc_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(tc_panel)
	var tc_col := VBoxContainer.new()
	tc_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tc_col.add_theme_constant_override("separation",Style.u(2))
	tc_panel.add_child(tc_col)
	_gap_label = Style.label("TC 8.0 m",14)
	_gap_label.name = "GapValue"
	tc_col.add_child(_gap_label)
	_gap_bar = ProgressBar.new()
	_gap_bar.name = "GapBar"
	_gap_bar.custom_minimum_size = Style.v(100,6)
	_gap_bar.max_value = 12.0
	_gap_bar.step = 0.0
	_gap_bar.show_percentage = false
	_gap_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gap_bar.add_theme_stylebox_override("background",Style.box(Color("#D8E4EC"),3,0))
	_gap_bar.add_theme_stylebox_override("fill",Style.box(Style.GOLD,3,0))
	tc_col.add_child(_gap_bar)
	_magnet_panel = Style.panel("MagnetChip", Style.PAPER, 15, 8)
	_magnet_panel.custom_minimum_size = Style.v(136, 0)
	left.add_child(_magnet_panel)
	var magnet_col := VBoxContainer.new()
	magnet_col.name = "MagnetStack"
	magnet_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_magnet_panel.add_child(magnet_col)
	_magnet_label = Style.label("MAGNET  10s", 14)
	_magnet_label.name = "MagnetLabel"
	magnet_col.add_child(_magnet_label)
	_magnet_bar = ProgressBar.new()
	_magnet_bar.name = "Timer"
	_magnet_bar.custom_minimum_size = Style.v(100, 8)
	_magnet_bar.show_percentage = false
	_magnet_bar.max_value = 10.0
	_magnet_bar.step = 0.0
	_magnet_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_magnet_bar.add_theme_stylebox_override("background", Style.box(Color("#D8E4EC"), 4, 0))
	_magnet_bar.add_theme_stylebox_override("fill", Style.box(Style.SKY, 4, 0))
	magnet_col.add_child(_magnet_bar)
	_magnet_panel.hide()
	_bonus_panel = Style.panel("OtherPowers",Style.PAPER,13,7)
	_bonus_label = Style.label("",13)
	_bonus_panel.add_child(_bonus_label)
	left.add_child(_bonus_panel)
	_bonus_panel.hide()

	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)

	var right := VBoxContainer.new()
	right.name = "RightStack"
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_theme_constant_override("separation", Style.u(6))
	top.add_child(right)
	var score_panel := Style.panel("ScorePill", Style.PAPER, 18, 9)
	right.add_child(score_panel)
	var score_row := HBoxContainer.new()
	score_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_row.add_theme_constant_override("separation", Style.u(6))
	score_panel.add_child(score_row)
	var score_col := VBoxContainer.new()
	score_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_col.add_theme_constant_override("separation", 0)
	score_row.add_child(score_col)
	score_col.add_child(Style.label("SCORE", 11, Style.MUTED))
	_score_label = Style.label("0", 24)
	_score_label.name = "ScoreValue"
	score_col.add_child(_score_label)
	var badge := Style.panel("MultiplierBadge", Style.SKY, 12, 7)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	score_row.add_child(badge)
	_mult_label = Style.label("×1", 18)
	_mult_label.name = "MultiplierValue"
	badge.add_child(_mult_label)

	var coin_panel := Style.panel("CoinPill", Style.GOLD, 18, 9)
	coin_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(coin_panel)
	_coins_label = Style.label("₹ 0", 20, Style.INK, HORIZONTAL_ALIGNMENT_RIGHT)
	_coins_label.name = "CoinValue"
	coin_panel.add_child(_coins_label)
	var distance_panel := Style.panel("DistancePill",Style.PAPER,14,7)
	distance_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	distance_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	_distance_label = Style.label("0 m",15)
	_distance_label.name = "DistanceValue"
	distance_panel.add_child(_distance_label)
	_safe.add_child(distance_panel)
	resized.connect(_layout_safe_area)
	_layout_safe_area()

func _layout_safe_area() -> void:
	if is_instance_valid(_safe):
		Style.apply_safe_area(self, _safe)

func update_run(score: int, mult: int, coins: int) -> void:
	if _cached_score != score:
		_cached_score = score
		_score_label.text = str(maxi(0, score))
	if _cached_multiplier != mult:
		_cached_multiplier = mult
		_mult_label.text = "×%d" % maxi(1, mult)
	if _cached_coins != coins:
		_cached_coins = coins
		_coins_label.text = "₹ %d" % maxi(0, coins)

func update_magnet(remaining: float, duration: float) -> void:
	var active := remaining > 0.0 and duration > 0.0
	_magnet_panel.visible = active
	if not active:
		_cached_seconds = -1
		return
	_magnet_bar.max_value = maxf(duration, 0.001)
	_magnet_bar.value = clampf(remaining, 0.0, duration)
	var seconds := ceili(remaining)
	if seconds != _cached_seconds:
		_cached_seconds = seconds
		_magnet_label.text = "MAGNET  %ds" % seconds

func pulse_coins() -> void:
	if _coin_tween != null and _coin_tween.is_valid():
		_coin_tween.kill()
	_coins_label.pivot_offset = _coins_label.size * 0.5
	_coins_label.scale = Vector2.ONE
	_coin_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_coin_tween.tween_property(_coins_label, "scale", Vector2(1.13, 1.13), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_coin_tween.tween_property(_coins_label, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Legacy game context remains visible without stacked full-width bars.
func update_context(distance: float, gap: float, shield: int = 0, boost_remaining: float = 0.0) -> void:
	var whole_distance := floori(maxf(0.0,distance))
	if whole_distance != _cached_distance:
		_cached_distance = whole_distance
		_distance_label.text = "%d m" % whole_distance
	var gap_text := "TC %.1f m" % maxf(0.0,gap)
	if gap_text != _cached_gap:
		_cached_gap = gap_text
		_gap_label.text = gap_text
	_gap_bar.value = clampf(gap,0.0,12.0)
	var bonus := ""
	if shield > 0:
		bonus = "SHIELD ×%d" % shield
	if boost_remaining > 0.0:
		if not bonus.is_empty():
			bonus += "\n"
		bonus += "BOOST %ds" % ceili(boost_remaining)
	if bonus != _cached_bonus:
		_cached_bonus = bonus
		_bonus_label.text = bonus
		_bonus_panel.visible = not bonus.is_empty()
