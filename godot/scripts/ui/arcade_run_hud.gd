class_name RunnerArcadeHUD
extends Control

signal pause_requested

const Style = preload("res://scripts/ui/arcade_shell_theme.gd")

const GearGauge = preload("res://scripts/ui/gear_gauge.gd")
const Goals = preload("res://scripts/ui/mission_progress.gd")
var _goal_panel: PanelContainer
var _gear_gauge: Control
var _goal_text: Label
var _goal_bar: ProgressBar
var _goal: Dictionary = {}
var _last_progress := -1
var _coin_base := 0
var _safe: MarginContainer
var _score_label: Label
var _mult_label: Label
var _coins_label: Label
var _magnet_panel: PanelContainer
var _magnet_bar: ProgressBar
var _magnet_label: Label
var _distance_label: Label
var _bonus_label: Label
var _bonus_panel: PanelContainer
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
	pause.custom_minimum_size = Style.v(54, 54)
	pause.add_theme_constant_override("icon_max_width", Style.u(26))
	pause.add_theme_font_size_override("font_size", Style.u(24))
	pause.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pause.tooltip_text = "Pause"
	# Do not capture gameplay arrow keys after a touch.
	pause.focus_mode = Control.FOCUS_NONE
	pause.pressed.connect(func(): pause_requested.emit())
	left.add_child(pause)
	_magnet_panel = Style.panel("MagnetChip", Style.PAPER, 15, 8,Style.SKY)
	_magnet_panel.custom_minimum_size = Style.v(136, 0)
	left.add_child(_magnet_panel)
	var magnet_col := VBoxContainer.new()
	magnet_col.name = "MagnetStack"
	magnet_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_magnet_panel.add_child(magnet_col)
	_magnet_label = Style.label("MAGNET  10s", 14,Style.INK)
	_magnet_label.name = "MagnetLabel"
	var magnet_row:=HBoxContainer.new()
	magnet_col.add_child(magnet_row)
	var magnet_icon:=TextureRect.new()
	magnet_icon.texture=preload("res://assets/ui/original_gear/magnet.svg")
	magnet_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	magnet_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	magnet_icon.custom_minimum_size=Style.v(25,25)
	magnet_icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	magnet_row.add_child(magnet_icon)
	magnet_row.add_child(_magnet_label)
	_magnet_bar = ProgressBar.new()
	_magnet_bar.name = "Timer"
	_magnet_bar.custom_minimum_size = Style.v(100, 8)
	_magnet_bar.show_percentage = false
	_magnet_bar.max_value = 10.0
	_magnet_bar.step = 0.0
	_magnet_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_magnet_bar.add_theme_stylebox_override("background", Style.arcade_box("stat-frame",0))
	_magnet_bar.add_theme_stylebox_override("fill", Style.arcade_box("stat-fill",0))
	magnet_col.add_child(_magnet_bar)
	_magnet_panel.hide()
	_bonus_panel = Style.panel("OtherPowers",Style.SKY,13,7)
	_bonus_label = Style.label("",13,Style.INK)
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
	var score_panel := Style.panel("ScorePill", Style.PAPER, 15, 9)
	right.add_child(score_panel)
	var score_row := HBoxContainer.new()
	score_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_row.add_theme_constant_override("separation", Style.u(6))
	score_panel.add_child(score_row)
	var score_col := VBoxContainer.new()
	score_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_col.add_theme_constant_override("separation", 0)
	score_row.add_child(score_col)
	score_col.add_child(Style.label("SCORE", 12, Style.NAVY_LIGHT))
	_score_label = Style.display_label("0", 24,Style.INK)
	_score_label.name = "ScoreValue"
	score_col.add_child(_score_label)
	var badge := Style.panel("MultiplierBadge", Style.SKY, 12, 7)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	score_row.add_child(badge)
	_mult_label = Style.display_label("×1", 18,Style.INK)
	_mult_label.name = "MultiplierValue"
	badge.add_child(_mult_label)

	var coin_panel := Style.panel("CoinPill", Style.GOLD, 18, 9)
	coin_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(coin_panel)
	_coins_label = Style.display_label("₹ 0", 20, Style.INK, HORIZONTAL_ALIGNMENT_RIGHT)
	_coins_label.name = "CoinValue"
	coin_panel.add_child(_coins_label)
	var distance_panel := Style.panel("DistancePill",Style.PAPER,14,7)
	distance_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	distance_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	_distance_label = Style.display_label("0 m",16,Style.INK)
	_distance_label.name = "DistanceValue"
	distance_panel.add_child(_distance_label)
	right.add_child(distance_panel)
	# Keep the route, gestures and subtitle area clear. All widgets are built once.
	var bottom := VBoxContainer.new()
	bottom.name = "BottomHUD"
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bottom.size_flags_vertical = Control.SIZE_SHRINK_END
	bottom.add_theme_constant_override("separation",Style.u(6))
	_safe.add_child(bottom)
	_gear_gauge=GearGauge.new()
	_gear_gauge.name="GearGauge"
	_gear_gauge.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	bottom.add_child(_gear_gauge)
	_gear_gauge.hide()
	_goal_panel = Style.panel("MissionTracker",Style.PAPER,12,8)
	bottom.add_child(_goal_panel)
	var tracker := VBoxContainer.new()
	tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_panel.add_child(tracker)
	_goal_text = Style.display_label("", 15, Style.INK)
	_goal_text.custom_minimum_size.x = Style.u(126)
	tracker.add_child(_goal_text)
	_goal_bar = ProgressBar.new()
	_goal_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_bar.custom_minimum_size.y = Style.u(6)
	_goal_bar.show_percentage = false
	_goal_bar.add_theme_stylebox_override("background", Style.box(Style.VIOLET,3,0))
	_goal_bar.add_theme_stylebox_override("fill", Style.box(Style.GOLD,3,0))
	tracker.add_child(_goal_bar)
	_goal_panel.hide()
	resized.connect(_layout_safe_area)
	_layout_safe_area()

func _layout_safe_area() -> void:
	if is_instance_valid(_safe):
		Style.apply_safe_area(self, _safe)

func update_run(score: int, mult: int, coins: int) -> void:
	if _cached_score != score:
		_cached_score = score
		_score_label.text = str(maxi(0,score))
		_score_label.add_theme_font_size_override("font_size",Style.u(21 if _score_label.text.length()>7 else 24))
	if _cached_multiplier != mult:
		_cached_multiplier = mult
		_mult_label.text = "×%d" % maxi(1, mult)
	if _cached_coins != coins:
		_cached_coins = coins
		_coins_label.text = "₹ %d" % maxi(0,coins)
		_coins_label.add_theme_font_size_override("font_size",Style.u(18 if _coins_label.text.length()>9 else 20))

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

## The gap and shield arguments are retained only for saved clients/tests.
## Story outcomes no longer depend on a pursuit meter or immunity charge.
func update_context(distance: float, _gap: float, _shield: int = 0, boost_remaining: float = 0.0, gear: String = "") -> void:
	var whole_distance := floori(maxf(0.0,distance))
	if whole_distance != _cached_distance:
		_cached_distance = whole_distance
		_distance_label.text = "%d m" % whole_distance
	_update_mission()
	var bonus := "BOOST %ds" % ceili(boost_remaining) if boost_remaining>0.0 else ""
	if not gear.is_empty():
		bonus=gear if bonus.is_empty() else gear+"\n"+bonus
	if bonus != _cached_bonus:
		_cached_bonus = bonus
		_bonus_label.text = bonus
		_bonus_panel.visible = not bonus.is_empty()

func update_gear(mode:int,next_mode:int,charge:int,target:int,remaining:float,grace:float) -> void:
	_gear_gauge.show()
	_gear_gauge.update_gear(mode,next_mode,charge,target,remaining,grace)

func set_mission(data: Dictionary) -> void:
	_goal = Goals.next_live_goal(data)
	_coin_base = int(data.get("coins_total", 0))
	_last_progress = -1
	_goal_panel.visible = not _goal.is_empty()
	if _goal_panel.visible:
		_goal_bar.max_value = _goal.target
		_update_mission()

func _update_mission() -> void:
	if _goal.is_empty():
		return
	var progress := _cached_distance
	match _goal.key:
		"best_score": progress = _cached_score
		"coins_total": progress = _coin_base + maxi(0, _cached_coins)
	progress = clampi(progress, 0, _goal.target)
	if progress == _last_progress:
		return
	_last_progress = progress
	_goal_bar.value = progress
	_goal_text.text = "GOAL REACHED" if progress == _goal.target else "%s  %d / %d" % [_goal.short, progress, _goal.target]

func update_challenge(rules:RefCounted,booster:int,gear:RefCounted)->void:
	var line:String=rules.line()
	if not line.is_empty():
		_goal_panel.show()
		_goal_bar.max_value=rules.target
		_goal_bar.value=rules.progress
		_goal_text.text=line
		_last_progress=-1
	elif gear.manual and gear.charge>=gear.target():
		_goal_panel.show()
		_goal_text.text="DOUBLE TAP FOR GEAR"
		_last_progress=-1
	elif booster>0:
		_goal_panel.show()
		_goal_text.text="DOUBLE SCORE   %ds" % ceili(booster/60.0)
		_last_progress=-1
	elif rules.streak>=5 and rules.ticks-rules.last_coin<=48:
		_goal_panel.show()
		_goal_text.text="COIN CHAIN   ×%d" % rules.streak
		_last_progress=-1
	elif _goal.is_empty():
		_goal_panel.hide()
