extends Node3D

const EventArt=preload("res://scripts/world/event_hazards.gd")
const RunRules=preload("res://scripts/player/run_rules.gd")
const RailPass=preload("res://scripts/save/rail_pass.gd")
const Rhythm=preload("res://scripts/world/route_rhythm.gd")
var _rules := RunRules.new()
var _tour_stop := -1
var _booster_ticks := 0
var _start_day := 0
var _challenge_hub:Control
var _track_camera:Control


const LoadingOverlay = preload("res://scripts/startup/loading_overlay.gd")
const ModularArt = preload("res://scripts/world/modular_art_chunks.gd")
const GameplayPool = preload("res://scripts/world/gameplay_pool.gd")
const MobileQuality = preload("res://scripts/world/mobile_quality.gd")
const FrameBudget = preload("res://scripts/world/frame_budget.gd")
const MobileLighting = preload("res://scripts/world/mobile_lighting.gd")
const GearCatalog=preload("res://scripts/world/gear_catalog.gd")
const PowerupArt = preload("res://scripts/world/powerup_art.gd")
const Skyrail = preload("res://scripts/player/skyrail.gd")
const RunnerJuice = preload("res://scripts/player/runner_juice.gd")
const FieldAudio = preload("res://scripts/audio/field_audio.gd")
const AudioManager = preload("res://scripts/audio/audio_manager.gd")
const ArcadeMenu = preload("res://scripts/ui/arcade_menu.gd")
const ArcadeStyle = preload("res://scripts/ui/arcade_theme.gd")
const ArcadeGameBridge = preload("res://scripts/ui/arcade_game_bridge.gd")
const SkinCatalog = preload("res://scripts/world/skin_catalog.gd")
const SkinManager = preload("res://scripts/world/skin_manager.gd")
const RosterV19 = preload("res://scripts/world/character_roster_v19.gd")
const StoryVoice = preload("res://scripts/audio/story_voice.gd")
const OpeningMotion = preload("res://scripts/player/chase_opening.gd")
const StoryTimeline = preload("res://scripts/player/story_timeline.gd")
const HomeStage = preload("res://scripts/player/home_stage.gd")
const StoryOverlay = preload("res://scripts/ui/story_cinematic_overlay.gd")
const PhoneStory = preload("res://scripts/player/phone_story.gd")
const Cutaway = preload("res://scripts/world/decorative_overpass_visibility.gd")
var _overhead_occluders:Array[Node]=[]
const Pursuit = preload("res://scripts/player/chase_presentation.gd")
const IntroCourse = preload("res://scripts/world/intro_course.gd")
const RunGeneration = preload("res://scripts/world/run_generation.gd")
const StationVariants = preload("res://scripts/world/station_variants.gd")
const RunnerMotor = preload("res://scripts/player/runner_motor.gd")
const SupportSolver = preload("res://scripts/player/support_solver.gd")
const RoofTransferSolver = preload("res://scripts/player/roof_transfer_solver.gd")
const Contacts = preload("res://scripts/player/swept_contacts.gd")
const GestureRouter = preload("res://scripts/input/gesture_router.gd")
const HazardProfiles = preload("res://scripts/world/hazard_profiles.gd")
const RailFinish = preload("res://scripts/world/rail_finish.gd")
const TrainGrounding = preload("res://scripts/world/train_grounding.gd")
const RailConsist = preload("res://scripts/world/rail_consist.gd")
const RoofCourse = preload("res://scripts/world/roof_course.gd")
const ArcadeCoach = preload("res://scripts/world/arcade_coach.gd")
const RoutePlanner = preload("res://scripts/world/route_planner.gd")
const AlignedTrack = preload("res://scripts/world/aligned_track.gd")
const CharacterFinish = preload("res://scripts/world/character_finish.gd")
const ContactShadow = preload("res://scripts/world/contact_shadow.gd")
const SignalArt = preload("res://scripts/world/railway_signal_art.gd")
const StationDetail = preload("res://scripts/world/station_detail.gd")
const Surfaces = preload("res://scripts/world/railway_surfaces.gd")
const StationArt = preload("res://scripts/world/station_art.gd")
const Neighbourhood = preload("res://scripts/world/neighbourhood.gd")
const Territory = preload("res://scripts/world/indian_territory.gd")
const Chapters=preload("res://scripts/world/rail_chapter_catalog.gd")
const ChapterRuntime=preload("res://scripts/world/rail_chapter_runtime.gd")
const RailExtras=preload("res://scripts/world/rail_route_extras.gd")
const ProgressStore = preload("res://scripts/save/progress_store.gd")
const PlatformCrowd = preload("res://scripts/world/platform_crowd.gd")

const LANES = RunnerMotor.LANES
const TRACK_LENGTH := Territory.CHUNK_LENGTH
const TRACK_COUNT := 13
const START_SPEED := 18.0
const MAX_SPEED := 36.0
const PLAYER_Y := 0.11
const CHARACTER_SCALE := 0.93
const CHARACTER_HEIGHT := 1.85
const SLIDE_HEIGHT := 1.10
const CHAPTER_SCORE_STEP := 450.0
const CHAPTERS = [
	{"title": "PLATFORM 7", "line": "A phone goes missing. Its owner gives chase!", "hint": "Dodge obstacles during the chase."},
	{"title": "EXPRESS COACH", "line": "The phone owner is still behind you!", "hint": "Trains are coming. Keep one lane open."},
	{"title": "CHAI CHOWK", "line": "Announcer: Agla station Chai Chowk. Mind the gap.", "hint": "Coin trails mark the safe path."},
	{"title": "NIGHT YARD", "line": "PA: Railway yard ahead.", "hint": "Keep moving as the yard tightens."},
	{"title": "BRIDGE JUNCTION", "line": "PA: Caution. Bridge ahead.", "hint": "Stay sharp. Bridges ahead."}
]
const POWERUP_TYPES = ["shield", "magnet", "boost", "gift"]
const MODEL_TRAIN := HazardProfiles.TRAIN_MODEL
const MODEL_LOW_BARRIER := "res://assets/models/SM_Obstacle_PlatformBarrier_Low.glb"
const MODEL_HIGH_BARRIER := "res://assets/models/SM_Obstacle_LuggageStack_High.glb"
const MODEL_COIN := "res://assets/models/SM_Collectible_Coin_Polished.glb"
const RupeeCoin = preload("res://scripts/world/rupee_coin.gd")
const MODEL_TRACK_KIT := "res://assets/models/modular20/SM_Track_Kit.glb"
const MODEL_PLATFORM_KIT := "res://assets/models/modular20/SM_Platform_Kit.glb"
const MODEL_STATION_KIT := "res://assets/models/modular20/SM_Station_Kit.glb"
const MODEL_PROPS_KIT := "res://assets/models/SM_Props_RailwayKit.glb"
const POWERUP_MODELS = {
	"shield": "res://assets/models/SM_Powerup_Shield.glb",
	"magnet": "res://assets/models/SM_Powerup_Magnet.glb",
	"boost": "res://assets/models/SM_Powerup_Boost.glb",
	"gift": "res://assets/models/SM_Powerup_MysteryGift.glb"
}
const FALLBACK_MODELS = {
	"player": "res://assets/models/SM_Characters_Runner_001.obj",
	"pursuer": "res://assets/models/SM_Characters_Pursuer_001.obj",
	"train": "res://assets/models/SM_Trains_Express_001.obj",
	"low": "res://assets/models/SM_Obstacles_LowBarrier_001.obj",
	"high": "res://assets/models/SM_Obstacles_HighBarrier_001.obj",
	"coin": "res://assets/models/SM_Collectibles_Coin_001.obj",
	"shield": "res://assets/models/SM_PowerUps_Shield_001.obj",
	"magnet": "res://assets/models/SM_PowerUps_Magnet_001.obj",
	"boost": "res://assets/models/SM_PowerUps_Multiplier_001.obj"
}

var _player_shadow: MeshInstance3D
var _pursuer_shadow: MeshInstance3D
var _player: Node3D
var _player_body: Node3D
var _skin_manager := SkinManager.new()
var _skin_bindings: Dictionary = {}
var _ui_flow := ArcadeGameBridge.new()
var _run_new_best := false
var _headstart_timer := 0.0
var _stumble_timer := 0.0
const STUMBLE_RECOVERY_SECONDS:=7.0
const WARMUP_SECONDS:=25.0
var _stumble_recovery:=0.0
var _run_elapsed:=0.0
var _stumble_vignette:ColorRect
var _player_anim: AnimationPlayer
var _runner_skeleton: Skeleton3D
var _runner_foot_left := -1
var _runner_foot_right := -1
var _juice: Node3D
var _stance_modifier
var _pending_visual_foot := -2
var _inzy_expression
var _pursuer: Node3D
var _owner_manager := SkinManager.new()
var _owner_parent:Node3D
var _selected_owner:="rohan"
var _pursuer_anim: AnimationPlayer
var _camera: Camera3D
var _camera_base := Vector3(0.0, 4.8, 6.8)
var _dynamic: Node3D
var _gameplay_pool := GameplayPool.new()
var _art_chunks: Node3D
var _environment: Environment
var _sky_material: Material
var _mobile_probe: ReflectionProbe
var _mobile_rendering := false
var _warming_visuals := false
var _startup_overlay: LoadingOverlay
var _startup_ready := false
var _frame_budget := FrameBudget.new()
var _mobile_quality := MobileQuality.new()
var _perf_next_report := 10.0
var _sun: DirectionalLight3D
var _music: AudioStreamPlayer
var _sfx: AudioStreamPlayer
var _night_ambience: AudioStreamPlayer
const TRAIN_WHEELS = preload("res://assets/audio/environment/real/train_wheels.ogg")
const TRAIN_HORN = preload("res://assets/audio/environment/generic_train_horn.ogg")
const NIGHT_LOOP = preload("res://assets/audio/environment/kolkata_night_loop.ogg")
var _story_voice: Node
var _field_audio: Node
var _audio:Node3D
var _opening_reaction_played := false
var _capture_wheel_audio := 0
var _voice_caption: Label
var presentation_audio_enabled := true
var progress_persistence_enabled := true
var _progress = ProgressStore.new()
var _progress_data: Dictionary = _progress.data
var _progress_run_id := 0
var _pending_run_save: Dictionary = {}
var _use_headstart_next_run := false
var _gift_count := 0
var _gear := Skyrail.new()
var _magnet_duration := 10.0
var _magnet_visual: Node3D
var _coin_pitch_streak := 0
var _coin_pitch_left := 0.0
var _pause_button: Button
var _pause_panel: PanelContainer
var _pause_music: CheckButton
var _pause_effects: CheckButton
var _best_label: Label
var _progress_status: Label
var _hud_stack: VBoxContainer
var _top_hud: HBoxContainer
var _gap_hud: VBoxContainer
var _bottom_hud: VBoxContainer
var _button_hud: CenterContainer
var _hud: CanvasLayer
var _chapter_label: Label
var _score_label: Label
var _gap_label: Label
var _coin_label: Label
var _distance_label: Label
var _power_label: Label
var _status_label: Label
var _gap_bar: ProgressBar
var _start_button: Button
var _story_panel: PanelContainer
var _story_title: Label
var _story_line: Label
var _story_hint: Label
var _story_button: Button
var _track_segments: Array[Node3D] = []
# Paired startup references; no recursive scene-tree discovery in a chase.
var _track_wire_nodes: Array[Node3D] = []
var _crowd = PlatformCrowd.new()
var _territory = Territory.new()
var _chapter_world=ChapterRuntime.new()
var _chapter_extras=RailExtras.new()
var _chapter_weather="dry"
var _obstacles: Array[Dictionary] = []
var _coins: Array[Dictionary] = []
var _powerups: Array[Dictionary] = []
var _lane: int = 1
var _chapter: int = 1
var _jump_y: float = 0.0
var _jump_velocity: float = 0.0
var _slide_timer: float = 0.0
var _invulnerability: float = 0.0
var _shield_charges: int = 0
var _magnet_timer: float = 0.0
var _boost_timer: float = 0.0
var _camera_shake: float = 0.0
var _status_timer: float = 0.0
var _speed: float = START_SPEED
var _score: float = 0.0
var _distance: float = 0.0
var _coin_count: int = 0
var _gap: float = 8.0
var _next_chapter_score: float = CHAPTER_SCORE_STEP
var _route = RoutePlanner.new()
var _run_seed: int = 0
var _generation: Dictionary = {}
var _station_variants = StationVariants.new()
var _pa_pending := false
var _running: bool = false
var _rng := RandomNumberGenerator.new()
var _view_rng := RandomNumberGenerator.new()
var _motor = RunnerMotor.new()
var _pursuit = Pursuit.new()
var _tutorial_spawned := false
var _capture_low_cleared := false
var _capture_high_cleared := false
var _capture_pursuer_action := false
var _capture_roll_seen := false
var _capture_jump_frame := false
var _capture_roll_frame := false
var _gesture = GestureRouter.new()
var _previous_feet := Vector3.ZERO
var _previous_gear_lift := 0.0
var _previous_slide_ticks := 0
var _tick_displacement := 0.0
var _physics_contact_tick := false
var _tick_score_delta := 0.0
var _last_contact:Dictionary={}
var _last_contact_metal:=false
var _entity_id := 0
var _paused := false
var _opening_active := false
var _caught_active := false
var _caught_elapsed := 0.0
var _caught_owner_start := Vector3.ZERO
var _caught_runner_start := Vector3.ZERO
var _caught_camera_start := Vector3.ZERO
var _caught_camera_target := Vector3.ZERO
var _phone_recovered := false
var _phone: Node3D
var _owner_rig: Skeleton3D
enum RunPhase { HOME, OPENING, RUNNING, PAUSED, CAUGHT_ANIMATION, RESULTS }

func run_phase() -> RunPhase:
	if _paused: return RunPhase.PAUSED
	if _caught_active: return RunPhase.CAUGHT_ANIMATION
	if _opening_active: return RunPhase.OPENING
	if _running: return RunPhase.RUNNING
	if _gap <= 0.0: return RunPhase.RESULTS
	return RunPhase.HOME
var _opening_elapsed := 0.0
var _opening_full := false
var _opening_total := OpeningMotion.DURATION
var _opening_phase := StoryTimeline.Phase.HANDOFF
var _opening_chase_started := false
var _story_seen_for_session := false
var _story_timeline := StoryTimeline.new()
var _home_stage_elapsed := 0.0
var _cinema_overlay: Control
var _intro_hud_fade := 0.0
const INTRO_HUD_FADE_SECONDS := 0.25
var _opening_seed := -1
var _capture_started := false
var _capture_shutdown := false
var _home_settings := false
var _arcade_menu: Control
var _wallet_label: Label
var _pause_home_button: Button
var _home_title: VBoxContainer
var _pause_title: Label
var _pause_resume: Button
const OPENING_SECONDS := OpeningMotion.DURATION
var _capture_requested := false
var _capture_dir := ""
var _capture_elapsed := 0.0
var _capture_index := 0
var _capture_times: Array[float] = [0.85, 1.25, 1.65, 2.1, 2.6, 3.35, 3.55, 4.0, 5.0, 6.0, 7.0, 10.0, 17.0, 20.0, 30.0, 39.0]
var _capture_witness_enabled := false
var _capture_waves: Array[Dictionary] = []
var _capture_parkour_phase:=0
var _capture_parkour_from:int=-1
var _capture_parkour_to:int=-1
var _capture_roof_transfer:=false
var _capture_demo_jump := false
var _capture_demo_slide := false
var _capture_seen_metro := false
var _capture_seen_moving_train := false
var _capture_seen_roof := false
var _capture_roof_ticks := 0
var _roof_kind := ""
var _bridge_phase := 0
var _bridge_ticks := 0
var _bridge_coins := 0
var _roof_coins := 0
var _support_solver = SupportSolver.new()
var _roof_transfer = RoofTransferSolver.new()
var _support_distance := 0.0
var _roof_floor := 0.0
var _roof_center := -10000.0
var _roof_courses: Array[Dictionary] = []
var _camera_lift := 0.0
var _bridge_camera_fraction := 1.0
var _camera_desired := Vector3.ZERO
var _capture_original_audio := false
var _smoke_frames := 0
var _smoke_shutdown := false
var _app_backgrounded := false
var _capture_voice_events: Array[String] = []

func _ready() -> void:
	_startup_overlay=get_tree().get_first_node_in_group("RunnerStartupOverlay") as LoadingOverlay
	_warming_visuals=is_instance_valid(_startup_overlay)
	if _warming_visuals and bool(_startup_overlay.get_meta("qa_memory_only",false)):
		progress_persistence_enabled=false
	if OS.has_feature("android"):
		Engine.max_fps=60
	_frame_budget.enabled = "--perf-log" in OS.get_cmdline_user_args() or (OS.has_feature("android") and OS.is_debug_build())
	_smoke_shutdown = "--smoke-shutdown" in OS.get_cmdline_user_args()
	if _smoke_shutdown:
		progress_persistence_enabled = false
	# Capture/test sessions must never affect real progress.
	if "--capture-gameplay" in OS.get_cmdline_user_args():
		progress_persistence_enabled = false
		_capture_original_audio = "--capture-original-audio" in OS.get_cmdline_user_args()
	_progress.memory_only = not progress_persistence_enabled
	_progress.load_progress()
	_progress.abandon_run()
	_progress_data = _progress.data
	randomize()
	_rng.seed = randi()
	_view_rng.seed = 8219
	await _build_world()
	_apply_graphics_preferences()
	if not is_instance_valid(_player_body) or not is_instance_valid(_pursuer) or not is_instance_valid(_camera):
		# Diagnosable title instead of running with invalid rig or null camera.
		var layer:=CanvasLayer.new()
		add_child(layer)
		var notice:=Label.new()
		notice.text="Character assets unavailable. Install a complete game build."
		notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		layer.add_child(notice)
		notice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		notice.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		if is_instance_valid(_startup_overlay): _startup_overlay.fail("Character assets unavailable. Install a complete game build.")
		push_error("Cannot initialize arcade actor catalogue.")
		return
	_overhead_occluders=get_tree().get_nodes_in_group(Cutaway.GROUP)
	_build_hud()
	_reset_run(false,421337 if "--capture-gameplay" in OS.get_cmdline_user_args() else -1)
	_show_story(1)
	_setup_capture()
	get_viewport().size_changed.connect(_configure_gestures)
	_configure_gestures()
	if OS.has_feature("android") and _mobile_rendering:
		await _warm_mobile_visuals()
	if is_instance_valid(_startup_overlay):
		_startup_overlay.report(1.0,"Ready to run")
		print("RUNNER_STARTUP ready_ms=",Time.get_ticks_msec()-int(_startup_overlay.get_meta("boot_started_at",Time.get_ticks_msec())))
		_startup_overlay.queue_free()
	_startup_overlay=null
	_warming_visuals=false
	_startup_ready=true

func _process(delta: float) -> void:
	if not _startup_ready: return
	_ui_flow.sync()
	if OS.has_feature("android") and _mobile_rendering and _running and not _paused and _mobile_quality.observe(delta):
		get_viewport().scaling_3d_scale=_mobile_quality.scale
		_sun.directional_shadow_max_distance=_mobile_quality.shadow_distance
		print("MOBILE_QUALITY scale=",_mobile_quality.scale," shadow=",_mobile_quality.shadow_distance)
	if _running and not _paused and _frame_budget.enabled:
		_frame_budget.observe(delta)
		if _frame_budget.elapsed >= _perf_next_report:
			print(_frame_budget.report())
			_perf_next_report+=10.0
	if _smoke_shutdown:
		_smoke_frames += 1
		if _smoke_frames == 75:
			# CI exits at frame 120. Drain the actual playing home audio
			# while the engine is still mixing, not during server teardown.
			_prepare_capture_shutdown()
			print("SMOKE_AUDIO_DRAINED")
		if _smoke_frames >= 75:
			return
	if is_instance_valid(_audio):
		var pursuit_music:=(_running or _opening_music_active()) and not _paused
		var music_phase:="pause" if _paused else ("caught" if _caught_active else ("run" if pursuit_music else ("cinema" if _opening_active else ("results" if _gap<=0.0 else "home"))))
		_audio.advance(delta,pursuit_music,_magnet_timer>0.0,_territory.traffic,_crowd.actors,music_phase,_speed)
		if not _paused and not _app_backgrounded:
			_update_night_ambience(delta)
	if _capture_requested:
		_update_capture(delta)

func _physics_process(delta: float) -> void:
	if not _startup_ready: return
	if _paused:
		return
	var dt: float = RunnerMotor.STEP
	if _caught_active:
		_update_caught(dt)
		return
	if _opening_active:
		_update_opening(dt)
		return
	if not _running:
		if run_phase()==RunPhase.HOME and not _home_settings and not _app_backgrounded and not _warming_visuals and _story_panel.visible and not _arcade_menu.visible:
			_update_home_stage(dt)
		return
	_tick_intro_hud_fade(dt)
	if absf(delta - dt) > 0.0001:
		push_warning("Unexpected physics timestep; check project physics configuration.")
	if _capture_witness_enabled:
		if not _capture_demo_jump and _distance + _speed*0.28 >= IntroCourse.LOW_CENTER:
			_capture_demo_jump = true
			_jump()
		if not _capture_demo_slide and _distance + _speed*0.23 >= IntroCourse.HIGH_CENTER:
			_capture_demo_slide = true
			_slide()
		_capture_bridge_drive()
		_capture_route_drive()
	var to_lane:float = float(LANES[_motor.lane]) - _motor.x
	var blocked := int(signf(to_lane)) if absf(to_lane)>0.3 else 0
	for action in _gesture.drain(dt,blocked):
		match action:
			"left": _move_lane(-1)
			"right": _move_lane(1)
			"jump": _jump()
			"slide": _slide()
	_previous_feet = Vector3(_motor.x, _motor.y + _roof_floor, 0.0)
	_previous_gear_lift = _gear.lift
	_previous_slide_ticks = _motor.slide_ticks
	_invulnerability = max(0.0, _invulnerability - dt)
	var magnet_was_active:=_magnet_timer>0.0
	var boost_was_active:=_boost_timer>0.0
	_magnet_timer = max(0.0, _magnet_timer - dt)
	_coin_pitch_left = maxf(0.0, _coin_pitch_left - dt)
	if _coin_pitch_left <= 0.0:
		_coin_pitch_streak = 0
	_boost_timer = max(0.0, _boost_timer - dt)
	if (magnet_was_active and _magnet_timer<=0.0) or (boost_was_active and _boost_timer<=0.0):
		_field_audio.feedback("powerup_expire")
	_camera_shake = max(0.0, _camera_shake - dt)
	if _status_timer > 0.0:
		_status_timer -= dt
		if _status_timer <= 0.0:
			_status_label.text = ""
	_run_elapsed+=dt
	_stumble_recovery=maxf(0.0,_stumble_recovery-dt)
	if is_instance_valid(_stumble_vignette):
		_stumble_vignette.modulate.a=clampf(_stumble_timer/.35,0.0,1.0)
	if _headstart_timer > 0.0:
		_speed=move_toward(_speed,30.0,dt*9.0)
	elif _boost_timer > 0.0:
		_speed = min(MAX_SPEED, _speed + dt * 1.4)
	else:
		if _speed > MAX_SPEED:
			_speed = max(MAX_SPEED, _speed - dt * 1.2)
		elif _speed < START_SPEED:
			# The story hands off at 3.8 m/s. Reaching the arcade cruise
			# now takes the entire 25s warm-up, not a 6s acceleration spike.
			_speed = minf(START_SPEED,_speed+dt*(START_SPEED-OpeningMotion.ENTRY_SPEED)/WARMUP_SECONDS)
		else:
			var target:=score_speed_target(_score) if _run_elapsed>=WARMUP_SECONDS else START_SPEED
			_speed = Rhythm.pace(_speed,target,_run_elapsed,dt)
	_tick_score_delta = dt * _speed * float(_score_multiplier())
	_score += _tick_score_delta
	_headstart_timer=maxf(0.0,_headstart_timer-dt)
	_stumble_timer=maxf(0.0,_stumble_timer-dt)
	_distance += dt * _speed
	if _pa_pending and _distance >= 60.0:
		# A higher priority approaching-train warning may reject the PA.
		# Retry after it clears rather than silently dropping the real announcement.
		if _story_voice.play_event("platform_seven"):
			_pa_pending = false
	_gap = min(12.0, _gap + dt * 0.18)
	_gear.tick(dt,_juice.bank,_jet_transition_clear())
	_update_player(dt)
	_sync_magnet_visual()
	_tick_displacement = _speed * dt
	_update_world(dt)
	_update_bridge_camera_clearance(dt)
	_update_camera_cutaway()
	_physics_contact_tick=true
	_check_collisions()
	_physics_contact_tick=false
	if _running:
		_booster_ticks=maxi(0,_booster_ticks-1)
		_rules.advance(floori(_distance),_coin_count,_roof_coins+_bridge_coins,int(_score))
		if not _rules.result.is_empty():
			_end_run()
			return
	if _running and _distance>=_next_chapter_score:
		_advance_chapter()
	_update_hud()
	_update_story_phone()

func _trigger_gear()->void:
	if not _running or _paused or not _gear.manual: return
	if _gear.activate()!=0:
		_field_audio.feedback("powerup_activate")
		_haptic_feedback(25)

func _configure_gestures() -> void:
	_gesture.cancel_all()
	_motor.cancel_pending_input()
	var size := DisplayServer.window_get_size()
	var short_edge := float(mini(size.x, size.y))
	if short_edge <= 0.0:
		short_edge = 720.0
	_gesture.configure(short_edge, float(DisplayServer.screen_get_dpi()))
	_apply_safe_area()
	_ui_flow.refresh_safe_area()
	if is_instance_valid(_cinema_overlay): _cinema_overlay._layout_safe_area()

func _apply_safe_area() -> void:
	if not is_instance_valid(_top_hud):
		return
	var insets := Vector4.ZERO
	if DisplayServer.get_name() != "headless":
		var window_size := Vector2(DisplayServer.window_get_size())
		var viewport_size := get_viewport().get_visible_rect().size
		if window_size.x > 0.0 and window_size.y > 0.0:
			var safe := DisplayServer.get_display_safe_area()
			# Get the display safe rect in window coordinates; ignore invalid
			# rectangles rather than shifting the HUD outside a desktop window.
			var window_rect := Rect2i(DisplayServer.window_get_position(), Vector2i(window_size))
			var clipped := safe.intersection(window_rect)
			if clipped.has_area():
				var relative := Vector2(clipped.position - window_rect.position)
				var last := Vector2(clipped.end - window_rect.position)
				var factor := viewport_size / window_size
				insets = Vector4(relative.x*factor.x, relative.y*factor.y,
					(window_size.x-last.x)*factor.x, (window_size.y-last.y)*factor.y)
	_hud_stack.offset_left = 18.0 + insets.x
	_hud_stack.offset_right = -18.0 - insets.z
	_hud_stack.offset_top = 12.0 + insets.y
	_hud_stack.offset_bottom = 12.0 + insets.y
	_bottom_hud.offset_left = 18.0 + insets.x
	_bottom_hud.offset_right = -18.0 - insets.z
	_bottom_hud.offset_top = -204.0 - insets.w
	_bottom_hud.offset_bottom = -86.0 - insets.w
	_button_hud.offset_top = -84.0 - insets.w
	_button_hud.offset_bottom = -14.0 - insets.w

func _input(event: InputEvent) -> void:
	if not _startup_ready:
		get_viewport().set_input_as_handled()
		return
	# GUI owns the initial press unless it falls through to gameplay.
	# Finish any gameplay-owned drag/release even when it crosses a HUD button.
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.canceled:
			_gesture.cancel_all()
			_motor.cancel_pending_input()
		elif not e.pressed:
			var owned: bool = e.index == _gesture.active or _gesture.ignored.has(e.index)
			_gesture.release(e.index)
			if owned:
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _running and not _paused:
		var e := event as InputEventScreenDrag
		if e.index == _gesture.active or _gesture.ignored.has(e.index):
			_gesture.drag(e.index,e.screen_relative)
			get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_game_back()
		return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_app_backgrounded = true
		_sync_music()
		if is_instance_valid(_field_audio):
			_field_audio.set_paused(true)
		if _gesture != null:
			_gesture.cancel_all()
		_motor.cancel_pending_input()
		if (_running or _opening_active or _caught_active) and is_instance_valid(_pause_panel):
			_set_paused(true)
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		_app_backgrounded = false
		_sync_music()
		if is_instance_valid(_field_audio) and not _paused:
			_field_audio.set_paused(false)

func _handle_game_back()->bool:
	if not _startup_ready: return true
	if is_instance_valid(_track_camera) and _track_camera.visible:
		_track_camera.back()
		return true
	if is_instance_valid(_challenge_hub) and _challenge_hub.visible:
		_challenge_hub.back()
		return true
	if _ui_flow.shell!=null and _ui_flow.shell.visible and _ui_flow.shell.handle_back():
		return true
	if is_instance_valid(_arcade_menu) and _arcade_menu.visible:
		return _arcade_menu.handle_back()
	if _running or _opening_active or _caught_active:
		_set_paused(not _paused)
		return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if not _startup_ready: return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if key==KEY_ESCAPE and _handle_game_back():
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(_challenge_hub) and _challenge_hub.visible: return
		if _ui_flow.shell!=null and _ui_flow.shell.visible and not _ui_flow.can_leave():
			return
		if _ui_flow._mode=="gifts":
			if key==KEY_ESCAPE: _go_home()
			return
		if is_instance_valid(_arcade_menu) and _arcade_menu.visible:
			if key==KEY_ESCAPE: _close_arcade()
			return
		if _home_settings:
			if key==KEY_ESCAPE: _close_menu()
			return
		if (_running or _opening_active or _caught_active) and key == KEY_ESCAPE:
			_set_paused(not _paused)
			return
		if _paused or _caught_active:
			return
		if _opening_active:
			if key in [KEY_ENTER,KEY_SPACE,KEY_S]:
				_skip_story_intro()
				get_viewport().set_input_as_handled()
			return # no gameplay input leaks into cinematic or its handoff
		if not _running:
			if key in [KEY_ENTER, KEY_R, KEY_SPACE]:
				_on_start_pressed()
			return
		match key:
			KEY_B: _trigger_gear()
			KEY_LEFT, KEY_A: _gesture.enqueue("left")
			KEY_RIGHT, KEY_D: _gesture.enqueue("right")
			KEY_SPACE, KEY_UP, KEY_W: _gesture.enqueue("jump")
			KEY_SHIFT, KEY_DOWN, KEY_S: _gesture.enqueue("slide")
		return
	if not _running or _paused:
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.canceled:
			_gesture.cancel_all()
		elif e.pressed:
			if e.double_tap and _gear.manual: _trigger_gear()
			_gesture.press(e.index)
			get_viewport().set_input_as_handled()

func _warm_mobile_visuals() -> void:
	# Reuse the startup overlay; direct editor entry can create it once.
	_warming_visuals=true
	if not is_instance_valid(_startup_overlay):
		_startup_overlay=LoadingOverlay.new()
		get_tree().root.add_child(_startup_overlay)
	var representatives:=_gameplay_pool.representatives()
	var skins:=SkinCatalog.ids()
	var owners:=SkinCatalog.ids("owner")
	var total:=float(1+representatives.size()+skins.size()+owners.size())
	var completed:=0.0
	_startup_overlay.report(.78,"Preparing materials…")
	var trim:=preload("res://scripts/world/trim_atlas.gd")
	var samples:=Node3D.new()
	add_child(samples)
	for i in range(3):
		trim.place(samples,"WarmMaterial%d"%i,Vector3((i-1)*.7,1.2,-3),Vector3(.65,.65,.65),["trim_arch","trim_stalls","prop_atlas"][i],0)
	await RenderingServer.frame_post_draw
	completed+=1
	samples.hide()
	for sample in representatives:
		var old:=sample.position
		sample.position=Vector3(0,0,-6)
		sample.show()
		await RenderingServer.frame_post_draw
		sample.hide()
		sample.position=old
		completed+=1
		_startup_overlay.report(.78+.21*completed/total,"Preparing railway materials…")
	var selected:=_progress.selected_runner()
	var old_owner:=_selected_owner
	for id in skins:
		if _activate_game_skin(id):
			await RenderingServer.frame_post_draw
		completed+=1
		_startup_overlay.report(.78+.21*completed/total,"Preparing characters…")
	_activate_game_skin(selected)
	for id in owners:
		if _activate_owner(id):
			await RenderingServer.frame_post_draw
		completed+=1
		_startup_overlay.report(.78+.21*completed/total,"Preparing characters…")
	_activate_owner(old_owner)
	_show_story(1)
	samples.queue_free()
	print("MOBILE_VISUAL_WARMUP complete rendered_groups=",int(completed))


func _build_reflection_proxies(world:Node3D)->void:
	var proxy:=Node3D.new()
	proxy.name="FixedReflectionProxies"
	world.add_child(proxy)
	for side in [-1.0,1.0]:
		var block:=_make_box(Vector3(4,4,18),_make_material(Color(.42,.36,.28)))
		block.position=Vector3(side*8,2,-12)
		block.layers=4
		block.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		proxy.add_child(block)
	var ground:=_make_box(Vector3(22,.15,36),_make_material(Color(.27,.23,.20)))
	ground.position=Vector3(0,-.20,-12)
	ground.layers=4
	ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	proxy.add_child(ground)

func _build_world() -> void:
	var world := Node3D.new()
	world.name = "World"
	add_child(world)


	var environment := WorldEnvironment.new()
	environment.name = "WorldEnvironment"
	world.add_child(environment)
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	world.add_child(_sun)
	var method := RenderingServer.get_current_rendering_method()
	var driver := RenderingServer.get_current_rendering_driver_name()
	print("MOBILE_RENDERER method=",method," driver=",driver)
	_mobile_rendering = method == "mobile"
	if _mobile_rendering and _frame_budget.enabled and DisplayServer.get_name()!="headless":
		_frame_budget.measured_viewport=get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(_frame_budget.measured_viewport,true)
	if _mobile_rendering:
		_mobile_probe=ReflectionProbe.new()
		_mobile_probe.name="FixedStationReflection"
		_mobile_probe.position=Vector3(0,3,-12)
		# The probe is parented to fixed world, never moving railway chunks.
		world.add_child(_mobile_probe)
		MobileLighting.apply(_sun,environment,_mobile_probe)
		_build_reflection_proxies(world)
		_environment=environment.environment
		_sky_material=_environment.sky.sky_material
	else:
		# Explicit Compatibility fallback, not advertised as Vulkan.
		_environment = Environment.new()
		_environment.background_mode=Environment.BG_SKY
		_sky_material=ProceduralSkyMaterial.new()
		var sky := Sky.new()
		sky.sky_material=_sky_material
		sky.radiance_size=Sky.RADIANCE_SIZE_128
		_environment.sky=sky
		_environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		_environment.fog_enabled=true
		environment.environment=_environment
		_sun.rotation_degrees=Vector3(-42,-51,0)
		_sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_sun.directional_shadow_max_distance=40.0
		_sun.directional_shadow_split_1=0.22
		_sun.directional_shadow_blend_splits=false
		_sun.shadow_bias=0.03
		_sun.shadow_normal_bias=1.0
		_sun.shadow_enabled=true
		StationArt.apply_light(_environment,_sky_material as ProceduralSkyMaterial,_sun,0)

	var track_material := _make_material(Color(0.22, 0.25, 0.30, 1.0))
	var rail_material := _make_material(Color(0.95, 0.62, 0.12, 1.0))
	var station_material := _make_material(Color(0.12, 0.38, 0.55, 1.0))
	var lamp_material := _make_material(Color(1.0, 0.90, 0.55, 1.0))

	assert(TRACK_COUNT==Territory.KINDS.size())
	for i in range(TRACK_COUNT):
		var segment := Node3D.new()
		segment.name = "TrackSegment%d" % i
		segment.position.z = TRACK_LENGTH - float(TRACK_COUNT-1-i) * TRACK_LENGTH
		world.add_child(segment)
		# The authored front-centre coordinate is explicit; legacy art is
		# authored around the centre with a fixed -10-unit grid offset.
		var front:=Marker3D.new()
		front.name="GridOrigin"
		front.position.z=TRACK_LENGTH*.5
		segment.add_child(front)
		var exit_anchor:=Marker3D.new()
		exit_anchor.name="ExitAnchor"
		exit_anchor.position.z=-TRACK_LENGTH
		front.add_child(exit_anchor)
		_track_segments.append(segment)
		_territory.build(segment, i)
		if Territory.is_station(i):
			Neighbourhood.build(segment, i)

		var track_kit := _instance_model(MODEL_TRACK_KIT)
		if track_kit != null:
			AlignedTrack.rebuild(track_kit,i)
			SignalArt.replace(track_kit,i)
			segment.add_child(track_kit)
		else:
			var floor_mesh := _make_box(Vector3(8.4, 0.3, TRACK_LENGTH), track_material)
			floor_mesh.position.y = -0.15
			segment.add_child(floor_mesh)
			for side in [-1.0, 1.0]:
				var rail := _make_box(Vector3(0.24, 0.55, TRACK_LENGTH), rail_material)
				rail.position = Vector3(side * 4.05, 0.28, 0.0)
				segment.add_child(rail)

		if Territory.is_station(i):
			var station_kit:Node3D=null
			var platform_kit := _instance_model(MODEL_PLATFORM_KIT)
			if platform_kit != null:
				StationArt.label_platform(platform_kit)
				Surfaces.decorate_platform(platform_kit)
				segment.add_child(platform_kit)
			else:
				for offset in [-6.35, 6.35]:
					var station := _make_box(Vector3(2.6, 2.4, TRACK_LENGTH), station_material)
					station.position = Vector3(offset, 1.2, 0.0)
					segment.add_child(station)
					var lamp := _make_box(Vector3(0.25, 0.25, 1.2), lamp_material)
					lamp.position = Vector3(offset * 0.72, 3.1, -7.0)
					segment.add_child(lamp)

			if i % 2 == 0:
				station_kit = _instance_model(MODEL_STATION_KIT)
				if station_kit != null:
					Surfaces.decorate_station(station_kit)
					segment.add_child(station_kit)
				var props_kit := _instance_model(MODEL_PROPS_KIT)
				if props_kit != null:
					StationArt.replace_tea_counter(props_kit)
					segment.add_child(props_kit)
			StationDetail.build(segment, i)
			_crowd.build(segment, i)
			_station_variants.register(segment,platform_kit,station_kit)
		_territory.cap_visibility(segment)
		_track_wire_nodes.append(segment.find_child("AlignedContactWires",true,false) as Node3D)
		if is_instance_valid(_startup_overlay) and (i%3==2 or i==TRACK_COUNT-1):
			_startup_overlay.report(.42+.15*float(i+1)/TRACK_COUNT,"Building railway scenery…")
			await get_tree().process_frame
	_art_chunks=ModularArt.new()
	_art_chunks.name="ForegroundArtChunks20m"
	world.add_child(_art_chunks)
	_art_chunks.configure(_territory)
	_chapter_world.configure(_track_segments)
	_chapter_extras.configure(world,_track_segments)
	if Chapters.enabled():
		var id:=Chapters.selected(_progress_data,Chapters.available_ids())
		if not _chapter_world.prepare(id):push_error("Initial route assets unavailable")
		_crowd.prepare_route(id,_track_segments)
		_chapter_extras.prepare(id)

	_player = Node3D.new()
	_player.name = "Player"
	_player.position = Vector3(0.0, PLAYER_Y, 0.0)
	add_child(_player)
	var initial_ids:Array[String]=[]
	if RosterV19.verified_ready():initial_ids.append(_progress.selected_runner())
	if not _skin_manager.prewarm(_player,CHARACTER_SCALE,"runner",{},initial_ids):
		push_error("Skin catalogue failed to prewarm")
		return
	for id in (initial_ids if RosterV19.verified_ready() else SkinCatalog.ids()):
		if not _bind_runner(id):return
	if not _activate_game_skin(_progress.selected_runner()):
		push_error("Invalid saved skin selection")
		return
	_gear.mount(_player)
	_gear.select_board(String(_progress_data.get("selected_board",GearCatalog.DEFAULT_BOARD)))
	_magnet_visual = _create_powerup("magnet", true)
	_magnet_visual.name = "CarriedCoinMagnet"
	_magnet_visual.scale = Vector3.ONE * 0.62
	_magnet_visual.rotation_degrees = Vector3(8.0,15.0,-20.0)
	_player.add_child(_magnet_visual)
	_magnet_visual.hide()

	_owner_parent=Node3D.new()
	_owner_parent.name="OwnerRoster"
	add_child(_owner_parent)
	var first_owners:Array[String]=[]
	if RosterV19.verified_ready():first_owners.append(SkinCatalog.story_owner(_progress.selected_runner()))
	if not _owner_manager.prewarm(_owner_parent,CHARACTER_SCALE,"owner",{},first_owners):
		push_error("Owner roster failed to prewarm")
		return
	if not _restore_story_owner():
		push_error("Owner roster has no default character")
		return
	_phone=PhoneStory.new()
	add_child(_phone)
	_phone.configure()
	for runner_id in _skin_bindings:
		_phone.prewarm_rig(_skin_bindings[runner_id]["rig"] as Skeleton3D)
	for owner_id in SkinCatalog.ids("owner"):
		var owner_actor:Node3D=_owner_manager.actor(owner_id)
		if not is_instance_valid(owner_actor):continue
		var rigs:=owner_actor.find_children("*","Skeleton3D",true,false)
		if not rigs.is_empty():_phone.prewarm_rig(rigs[0] as Skeleton3D)
	_player_shadow = ContactShadow.create("RunnerContactShadow")
	_pursuer_shadow = ContactShadow.create("OwnerContactShadow")
	add_child(_player_shadow)
	add_child(_pursuer_shadow)

	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.position = _camera_base
	_camera.fov = 60.0
	_camera.near = 0.25
	_camera.cull_mask = _camera.cull_mask & ~4
	add_child(_camera)
	_camera.rotation_degrees = Vector3(-18.0,0.0,0.0)
	_juice=RunnerJuice.new()
	_juice.name="VisualJuice"
	add_child(_juice)
	_juice.configure(_mobile_rendering)

	_dynamic = Node3D.new()
	_dynamic.name = "Dynamic"
	add_child(_dynamic)
	if is_instance_valid(_startup_overlay):
		_startup_overlay.report(.60,"Preparing characters and trains…")
		await get_tree().process_frame
	await _warm_gameplay_pool()

	_music = AudioStreamPlayer.new()
	_music.name = "Music"
	_music.volume_db = -26.0
	var music_stream := (load("res://assets/audio/music/chase_real.ogg") as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	music_stream.loop = true
	_music.stream = music_stream
	add_child(_music)

	_sfx = AudioStreamPlayer.new()
	_sfx.name = "Sfx"
	_sfx.volume_db = -8.0
	add_child(_sfx)
	_night_ambience = AudioStreamPlayer.new()
	_night_ambience.name = "KolkataNightAmbience"
	var night_stream := NIGHT_LOOP.duplicate() as AudioStreamOggVorbis
	night_stream.loop = true
	_night_ambience.stream = night_stream
	_night_ambience.volume_db = -50.0
	add_child(_night_ambience)

	_story_voice = StoryVoice.new()
	_story_voice.name = "StoryVoiceDirector"
	add_child(_story_voice)
	_story_voice.configure(_music)
	_field_audio = FieldAudio.new()
	add_child(_field_audio)
	_field_audio.configure()
	_field_audio.foot_contact.connect(_on_foot_plant)
	_field_audio.set_enabled(_effects_enabled())
	_story_voice.caption_requested.connect(_show_voice_caption)
	_story_voice.cue_started.connect(_on_story_cue_started)
	_story_voice.set_audio_enabled(_voices_enabled())
	_audio=AudioManager.new()
	_audio.name="AudioManager"
	add_child(_audio)
	_audio.configure(_music,_field_audio,_story_voice,_night_ambience,_player,_sfx)
	_apply_audio_preferences()

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.name = "Hud"
	add_child(_hud)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(root)
	# Allocate this once during UI construction; never compile/allocate
	# a shader in a collision tick or add nodes to a running scene.
	_stumble_vignette=ColorRect.new()
	_stumble_vignette.name="StumbleWarning"
	_stumble_vignette.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_stumble_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader:=Shader.new()
	shader.code="shader_type canvas_item; render_mode unshaded; void fragment(){ float rim=smoothstep(0.42,0.70,length(UV-vec2(0.5))); COLOR=vec4(0.94,0.12,0.15,rim*0.55*COLOR.a); }"
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	_stumble_vignette.material=mat
	_stumble_vignette.modulate.a=0.0
	root.add_child(_stumble_vignette)

	_hud_stack=VBoxContainer.new()
	_hud_stack.name="SafeTopTelemetry"
	_hud_stack.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hud_stack.offset_left=18.0
	_hud_stack.offset_right=-18.0
	_hud_stack.offset_top=12.0
	_hud_stack.offset_bottom=12.0
	_hud_stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_hud_stack.add_theme_constant_override("separation",3)
	root.add_child(_hud_stack)
	var top := HBoxContainer.new()
	_top_hud = top
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation",8)
	_hud_stack.add_child(top)

	var score_panel := PanelContainer.new()
	score_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025,0.045,0.065,0.68), Color.TRANSPARENT,0,13,8))
	top.add_child(score_panel)
	var score_stack := VBoxContainer.new()
	score_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_stack.add_theme_constant_override("separation", 2)
	score_panel.add_child(score_stack)
	_chapter_label = _make_label("CHAPTER 01 • THE CHASE", 14, Color(0.95,0.77,0.30))
	_chapter_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	_score_label = _make_label("SCORE 0", 24, Color.WHITE)
	score_stack.add_child(_chapter_label)
	score_stack.add_child(_score_label)
	_coin_label = _make_chip(top, "0", 118.0, 22, "coin")
	_coin_label.add_theme_color_override("font_color", Color(1.0,0.82,0.34))
	_coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_button = Button.new()
	_pause_button.text = ""
	_pause_button.icon = ArcadeStyle.icon("pause")
	_pause_button.expand_icon = true
	_pause_button.add_theme_constant_override("icon_max_width",32)
	_pause_button.tooltip_text = "Pause"
	_pause_button.custom_minimum_size = Vector2(60, 54)
	ArcadeStyle.style_button(_pause_button, ArcadeStyle.TEAL, ArcadeStyle.PAPER, "pause")
	_pause_button.pressed.connect(func(): _set_paused(true))
	top.add_child(_pause_button)
	_pause_button.visible = false

	var gap_row := VBoxContainer.new()
	_gap_hud = gap_row
	gap_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap_row.add_theme_constant_override("separation",0)
	_hud_stack.add_child(gap_row)

	var gap_head := HBoxContainer.new()
	gap_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap_head.add_theme_constant_override("separation",8)
	var tc_panel:=PanelContainer.new()
	tc_panel.name="CompactTCMeter"
	tc_panel.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	tc_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tc_panel.add_theme_stylebox_override("panel",_panel_style(Color(.025,.045,.065,.68),Color.TRANSPARENT,0,7,4))
	gap_row.add_child(tc_panel)
	tc_panel.add_child(gap_head)
	_gap_label = _make_label("CHASE", 19, Color.WHITE)
	_gap_label.custom_minimum_size.x=116
	_gap_label.add_theme_color_override("font_outline_color", Color(0.02,0.03,0.05))
	_gap_label.add_theme_constant_override("outline_size", 4)
	gap_head.add_child(_gap_label)

	_gap_bar = ProgressBar.new()
	_gap_bar.min_value = 0.0
	_gap_bar.max_value = 12.0
	_gap_bar.step = 0.1
	_gap_bar.value = 8.0
	_gap_bar.show_percentage = false
	_gap_bar.custom_minimum_size = Vector2(168.0, 5.0)
	_gap_bar.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	_gap_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gap_bar.add_theme_stylebox_override("background", _panel_style(Color(0.03, 0.06, 0.11, 0.75), Color.TRANSPARENT, 0, 7, 2))
	var fill_style := _panel_style(Color(0.98, 0.69, 0.20, 0.98), Color.TRANSPARENT, 0, 7, 2)
	_gap_bar.add_theme_stylebox_override("fill", fill_style)
	gap_head.add_child(_gap_bar)

	var bottom := VBoxContainer.new()
	_bottom_hud = bottom
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 18.0
	bottom.offset_right = -18.0
	bottom.offset_top = -92.0
	bottom.offset_bottom = -32.0
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("separation", 8)
	root.add_child(bottom)

	var stats := HBoxContainer.new()
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.add_theme_constant_override("separation", 10)
	bottom.add_child(stats)
	_distance_label = _make_chip(stats, "DISTANCE 0 m", 184.0, 17, "flag")
	_power_label = _make_chip(stats, "POWER NONE", 190.0, 17)

	_status_label = _make_label("Swipe, use arrows, or press Enter to start.", 16, Color(1.0, 0.90, 0.62, 1.0))
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_color_override("font_outline_color", Color(0.03,0.02,0.01))
	_status_label.add_theme_constant_override("outline_size", 4)
	bottom.add_child(_status_label)
	# Keep internal story/control routing, but never overlay running text on play.
	_status_label.hide()
	_voice_caption = _make_label("", 22, Color(1.0, 1.0, 1.0))
	_voice_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_voice_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_voice_caption.add_theme_font_override("font", StationArt.HINDI_FONT)
	_voice_caption.add_theme_color_override("font_outline_color", Color.BLACK)
	_voice_caption.add_theme_constant_override("outline_size", 6)
	_voice_caption.custom_minimum_size.y = 46.0
	bottom.add_child(_voice_caption)
	_voice_caption.hide()

	var button_row := CenterContainer.new()
	_button_hud = button_row
	button_row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	button_row.offset_top = -84.0
	button_row.offset_bottom = -14.0
	button_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(button_row)

	_start_button = Button.new()
	_start_button.text = "PLAY"
	_start_button.custom_minimum_size = Vector2(270.0, 58.0)
	_start_button.pressed.connect(_on_start_pressed)
	ArcadeStyle.style_button(_start_button, ArcadeStyle.GOLD, ArcadeStyle.INK, "reload")
	button_row.add_child(_start_button)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	center.offset_top = -410
	center.offset_bottom = -30
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	_story_panel = PanelContainer.new()
	_story_panel.custom_minimum_size = Vector2(652.0, 344.0)
	_story_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_story_panel.add_theme_stylebox_override("panel", ArcadeStyle.panel(Color("#143d45"),ArcadeStyle.GOLD,25,14,6))
	center.add_child(_story_panel)

	var story_margin := MarginContainer.new()
	story_margin.add_theme_constant_override("margin_left", 12)
	story_margin.add_theme_constant_override("margin_right", 12)
	story_margin.add_theme_constant_override("margin_top", 22)
	story_margin.add_theme_constant_override("margin_bottom", 22)
	_story_panel.add_child(story_margin)

	var story_box := VBoxContainer.new()
	story_box.add_theme_constant_override("separation", 10)
	story_margin.add_child(story_box)

	var kicker := _make_label("A DELHI RAILWAY ADVENTURE", 14, Color(0.42, 0.82, 0.96, 1.0))
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story_box.add_child(kicker)

	_story_title = _make_label("CHAPTER 01 — THE CHASE", 27, Color(1.0, 0.84, 0.28, 1.0))
	_story_line = _make_label("A phone goes missing. Its owner gives chase!", 20, Color(0.96, 0.97, 1.0, 1.0))
	_story_hint = _make_label("Dodge obstacles during the chase.", 17, Color(0.72, 0.82, 0.92, 1.0))
	_story_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_story_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_story_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story_box.add_child(_story_title)
	story_box.add_child(_story_line)
	story_box.add_child(_story_hint)
	_story_hint.hide()

	_story_button = Button.new()
	_story_button.text = "PLAY"
	_story_button.custom_minimum_size = Vector2(260.0, 78.0)
	_story_button.pressed.connect(func(): _field_audio.action("ui");_start_story_intro())
	ArcadeStyle.style_button(_story_button, ArcadeStyle.GOLD, ArcadeStyle.INK, "next")
	_story_button.add_theme_font_size_override("font_size", 32)
	story_box.add_child(_story_button)
	_story_panel.visible = false
	_best_label = _make_label("", 19, ArcadeStyle.PAPER)
	_best_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation",10)
	story_box.add_child(stats_row)
	stats_row.add_child(_best_label)
	_wallet_label = _make_chip(stats_row,"0",126,23,"coin")
	_wallet_label.add_theme_color_override("font_color",ArcadeStyle.GOLD)
	var menu_row := HBoxContainer.new()
	menu_row.add_theme_constant_override("separation",8)
	story_box.add_child(menu_row)
	for entry in [["Characters","users","characters",ArcadeStyle.TEAL],["Store","shopping-cart","store",ArcadeStyle.CORAL],["Records","podium","records",ArcadeStyle.BLUE],["Settings","cog","settings",ArcadeStyle.TEAL]]:
		var nav := ArcadeStyle.button(String(entry[0]),String(entry[1]),entry[3],Vector2(0,72))
		nav.add_theme_font_size_override("font_size",17)
		nav.add_theme_constant_override("icon_max_width",23)
		var dest := String(entry[2])
		nav.pressed.connect(func():
			_field_audio.action("ui")
			if dest=="settings":
				_open_home_settings()
			else:
				_open_arcade(dest))
		menu_row.add_child(nav)
	_home_title = VBoxContainer.new()
	_home_title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_home_title.offset_top = 34
	_home_title.offset_left = 24
	_home_title.offset_right = -24
	_home_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_home_title)
	for row in [["INDIAN", 55], ["SUBWAY RUNNER", 63]]:
		var header := _make_label(String(row[0]), int(row[1]), Color(1.0, 0.83, 0.34))
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header.add_theme_color_override("font_outline_color", Color(0.03,0.09,0.10))
		header.add_theme_constant_override("outline_size", 8)
		_home_title.add_child(header)

	# Overlay consumes touch input so swipes cannot move the runner behind a menu.
	var pause_center := CenterContainer.new()
	pause_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pause_center)
	_pause_panel = PanelContainer.new()
	_pause_panel.custom_minimum_size = Vector2(500, 0)
	_pause_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_panel.add_theme_stylebox_override("panel", ArcadeStyle.panel(Color("#143d45"),ArcadeStyle.GOLD,24,22,6))
	pause_center.add_child(_pause_panel)
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 16)
	_pause_panel.add_child(menu)
	var title := _make_label("CHASE PAUSED", 30, Color.WHITE)
	_pause_title = title
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(title)
	_pause_music = CheckButton.new()
	_pause_music.text = "  Music"
	_pause_music.icon = ArcadeStyle.icon("music-on")
	_pause_music.expand_icon = true
	_pause_music.add_theme_constant_override("icon_max_width",32)
	_pause_music.custom_minimum_size.y = 54
	_pause_music.add_theme_font_size_override("font_size",23)
	_pause_music.button_pressed = bool(_progress_data["music"])
	_pause_music.toggled.connect(func(enabled): _set_audio_setting("music", enabled))
	menu.add_child(_pause_music)
	_pause_effects = CheckButton.new()
	_pause_effects.text = "  Sound effects & ambience"
	_pause_effects.icon = ArcadeStyle.icon("sound-on")
	_pause_effects.expand_icon = true
	_pause_effects.add_theme_constant_override("icon_max_width",32)
	_pause_effects.custom_minimum_size.y = 54
	_pause_effects.add_theme_font_size_override("font_size",23)
	_pause_effects.button_pressed = bool(_progress_data["effects"])
	_pause_effects.toggled.connect(func(enabled): _set_audio_setting("effects", enabled))
	menu.add_child(_pause_effects)
	var credits := _make_label("Railway PA: chhavi (CC BY 4.0) • Music: BaDoink (CC0) • Icons: Kenney (CC0).", 13, Color(0.72,0.82,0.92))
	credits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu.add_child(credits)
	_progress_status = _make_label("", 16, Color(1.0,0.8,0.55))
	_progress_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu.add_child(_progress_status)
	var resume := Button.new()
	resume.text = "RESUME"
	_pause_resume = resume
	resume.custom_minimum_size.y = 64
	ArcadeStyle.style_button(resume, ArcadeStyle.GOLD, ArcadeStyle.INK, "next")
	resume.pressed.connect(func(): _field_audio.action("ui");_close_menu())
	menu.add_child(resume)
	_pause_home_button = ArcadeStyle.button("END RUN & HOME","home",ArcadeStyle.CORAL,Vector2(0,64))
	_pause_home_button.pressed.connect(_go_home)
	menu.add_child(_pause_home_button)
	_pause_panel.visible = false
	_arcade_menu = ArcadeMenu.new()
	root.add_child(_arcade_menu)
	_arcade_menu.configure()
	_arcade_menu.close_requested.connect(_close_arcade)
	_arcade_menu.screen_requested.connect(_open_arcade)
	_arcade_menu.home_requested.connect(_go_home)
	_arcade_menu.retry_requested.connect(func(): _start_story_intro())
	_arcade_menu.purchase_requested.connect(_buy_outfit)
	_arcade_menu.selection_requested.connect(_select_outfit)
	_arcade_menu.chapter_requested.connect(_select_chapter)
	_arcade_menu.board_requested.connect(_equip_board)
	_arcade_menu.clicked.connect(func(): _field_audio.action("ui"))
	_ui_flow.configure(self,_hud,root,_arcade_menu)
	_challenge_hub=preload("res://scripts/ui/rail_hub.gd").new()
	_hud.add_child(_challenge_hub)
	_challenge_hub.configure(self)
	_track_camera=preload("res://scripts/ui/track_camera.gd").new()
	_hud.add_child(_track_camera)
	_track_camera.configure(self)
	_cinema_overlay=StoryOverlay.new()
	_hud.add_child(_cinema_overlay)
	_cinema_overlay.skip_requested.connect(_skip_story_intro)
	_cinema_overlay.pause_requested.connect(func(): _set_paused(true))

	_refresh_progress_status()

func _current_preferences()->Dictionary:
	var result:Dictionary={}
	for key:String in ["music","effects"]+ProgressStore.PREFERENCE_DEFAULTS.keys():
		if _progress_data.has(key): result[key]=_progress_data[key]
	return result

func _begin_progress_run() -> bool:
	if not _retry_pending_save():
		_status_label.text = "Previous run still saving. Try again."
		return false
	var selected:=_progress.selected_runner()
	if _player_body!=_skin_manager.actor(selected) and not _activate_game_skin(selected):
		_status_label.text = "Cannot start: selected runner unavailable."
		return false
	var use_headstart := _use_headstart_next_run
	_progress_run_id = _progress.begin_run(use_headstart,_current_preferences(),_generation,_rules.fixed_course() or _rules.mode=="practice")
	if _progress_run_id <= 0:
		_status_label.text = "Cannot start: progress save unavailable."
		return false
	_use_headstart_next_run=false
	_gear.configure(_progress.data.get("passport",{}),_rules.fixed_course() or _rules.mode=="practice")
	_booster_ticks=60*20 if _progress.data.get("active_booster",false) else 0
	_progress_data=_progress.data
	_refresh_progress_status()
	return true

func _save_finished_run() -> bool:
	if _pending_run_save.is_empty():
		if _progress_run_id <= 0:
			return false
		_pending_run_save={"score":int(_score),"distance":_distance,"coins":_coin_count,"gifts":_gift_count,"id":_progress_run_id,"settings":_current_preferences(),
			"stats":_rules.stats(_roof_coins+_bridge_coins,_run_seed)}
	return _retry_pending_save()

func _retry_pending_save() -> bool:
	if _pending_run_save.is_empty():
		return true
	var run := _pending_run_save
	if not _progress.finish_run(int(run["score"]),float(run["distance"]),int(run["coins"]),int(run["gifts"]),int(run["id"]),run["settings"],run.get("stats",{})):
		return false
	_pending_run_save.clear()
	_progress_run_id=0
	_progress_data=_progress.data
	return true

func _open_mystery_box() -> Dictionary:
	if not _retry_pending_save():
		return {}
	var had_reveal:bool=not _progress_data["last_reveal"].is_empty()
	var reveal: Dictionary = _progress.open_box()
	if not had_reveal and not reveal.is_empty(): _field_audio.feedback("box_open")
	_progress_data=_progress.data
	_refresh_progress_status()
	return reveal

func _acknowledge_mystery_box() -> bool:
	if not _progress.acknowledge_box():
		return false
	_progress_data=_progress.data
	_refresh_progress_status()
	return true

func _refresh_progress_status() -> void:
	if is_instance_valid(_wallet_label):
		_wallet_label.text = str(int(_progress_data.get("coins_wallet",0)))
	if is_instance_valid(_best_label):
		_best_label.text = "BEST %d  •  %d m" % [int(_progress_data["best_score"]), int(_progress_data["best_distance_m"])]
	if is_instance_valid(_progress_status):
		if not _pending_run_save.is_empty():
			_progress_status.text="Run save pending. Retry before the next run."
			return
		match _progress.recovery:
			"newer_save": _progress_status.text = "Progress uses a newer game version. Existing save protected."
			"both_unreadable": _progress_status.text = "Save could not be read. Existing files protected."
			"backup_recovered": _progress_status.text = "Recovered progress from backup."
			_: _progress_status.text = ""

func _apply_audio_preferences()->void:
	if is_instance_valid(_audio):
		_audio.apply_settings(presentation_audio_enabled and bool(_progress_data["music"]),_effects_enabled(),_voices_enabled(),int(_progress_data.get("music_volume",100)),int(_progress_data.get("effects_volume",100)),int(_progress_data.get("voice_volume",100)))

func _apply_graphics_preferences()->void:
	var preset:=String(_progress_data.get("graphics_quality","medium"))
	_mobile_quality.set_preset(preset)
	_crowd.visual_limit=4 if preset=="low" else (8 if preset=="high" else 6)
	_crowd.update(0.0)
	if is_instance_valid(_juice): _juice.set_quality(preset)
	if _mobile_rendering and is_instance_valid(_sun):
		get_viewport().scaling_3d_scale=_mobile_quality.scale
		_sun.directional_shadow_max_distance=_mobile_quality.shadow_distance
		if DisplayServer.get_name()!="headless": RenderingServer.directional_shadow_atlas_set_size(1024 if preset=="low" else 2048,true)

func _set_preference(key:String,value:Variant)->void:
	if not ProgressStore.valid_preference(key,value): return
	var updated:=_progress_data.duplicate(true)
	updated[key]=value
	if _progress.commit(updated): _progress_data=_progress.data
	else:
		_progress_data=updated
		_progress_status.text="Setting applied for this session; save unavailable."
	_apply_audio_preferences()
	if key=="effects_volume" and not _effects_enabled():
		_stop_train_horns()
	if key=="graphics_quality": _apply_graphics_preferences()
	if key=="subtitles": _ui_flow.set_caption("")

func _set_audio_setting(key: String, enabled: bool) -> void:
	var updated := _progress_data.duplicate(true)
	updated[key] = enabled
	if not _progress.commit(updated):
		_progress_status.text = "Setting applied for this session; save unavailable."
		_progress_data = updated
	else:
		_progress_data = _progress.data
	if is_instance_valid(_audio):
		_apply_audio_preferences()
	if key == "music":
		_sync_music()
	if key == "effects":
		_story_voice.set_audio_enabled(_voices_enabled())
		_field_audio.set_enabled(_effects_enabled())
		if not enabled:
			_sfx.stop()
			_night_ambience.stop()
			_stop_train_horns()

func _open_arcade(screen: String) -> void:
	if not _ui_flow.can_leave() or _running or _opening_active or _paused or _home_settings:
		return
	_gesture.cancel_all()
	_story_panel.visible = false
	_home_title.visible = false
	_top_hud.visible = false
	_gap_hud.visible = false
	_bottom_hud.visible = false
	_button_hud.visible = false
	_arcade_menu.show_screen(screen,_progress_data)
	_ui_flow.sync()

func _select_chapter(id:String)->void:
	if not Chapters.enabled() or _running or _opening_active or _paused or not _retry_pending_save():return
	var next=Chapters.select_candidate(_progress_data,id,Chapters.available_ids())
	if next.is_empty():
		_arcade_menu.refresh(_progress_data,"Chapter is locked or unavailable.")
		return
	var prior:=Chapters.selected(_progress_data,Chapters.available_ids())
	if not _chapter_world.prepare(id) or not _crowd.prepare_route(id,_track_segments) or not _chapter_extras.prepare(id):
		_chapter_world.prepare(prior)
		_crowd.prepare_route(prior,_track_segments)
		_chapter_extras.prepare(prior)
		_arcade_menu.refresh(_progress_data,"Chapter scenery could not be loaded.")
		return
	if not _progress.commit(next):
		_chapter_world.prepare(prior)
		_crowd.prepare_route(prior,_track_segments)
		_chapter_extras.prepare(prior)
		_arcade_menu.refresh(_progress_data,"Could not save your route selection.")
		return
	_progress_data=_progress.data
	_arcade_menu.refresh(_progress_data,"Route selected: "+String(Chapters.row(id).landmark))
	_ui_flow.reset_projection()

func _close_arcade() -> void:
	_go_home()

func _restart_paused_run()->void:
	if not _paused or _home_settings or not _ui_flow.can_leave(): return
	# Bank the one active receipt before abandoning a paused opening. No
	# new headstart or reward is granted until the prior save succeeds.
	if _opening_active and not _running and _progress_run_id>0:
		if not _save_finished_run():
			_opening_active=false
			_paused=false
			_gap=0.0
			_ui_flow.reset_projection()
			_ui_flow.sync()
			return
	_go_home(true)
	if not _pending_run_save.is_empty(): return
	_start_story_intro(-1,"short")
	if _opening_active:
		_skip_story_intro()

func _go_home(keep_mode:bool=false) -> void:
	if is_instance_valid(_challenge_hub) and _challenge_hub.club._in_run:_challenge_hub.club.leave()
	if _rules.mode=="live":_rules.mode="duel"
	if _caught_active:
		_end_run()
	if not _ui_flow.can_leave():
		return
	_gesture.cancel_all()
	_motor.cancel_pending_input()
	_gear.reset()
	_skin_manager.set_running(false)
	_owner_manager.set_running(false)
	if _running:
		# Intentional end-run is not a collision or caught dialogue.
		_running = false
		_run_new_best=int(_score)>int(_progress_data["best_score"])
		if not _save_finished_run():
			_paused=false
			_gap=0.0
			_refresh_progress_status()
			_ui_flow.reset_projection()
			_ui_flow.sync()
			return
	if _opening_active and _progress_run_id>0:
		if not _progress.abandon_run(): return
		_progress_data=_progress.data
		_progress_run_id=0
	if not keep_mode:
		_rules.mode="classic"
		_tour_stop=-1
	var needs_reset := _score>0.0 or _gap<=0.0 or _opening_active or _paused
	if needs_reset:
		_reset_run(false)
	_home_settings = false
	_pause_panel.visible = false
	if is_instance_valid(_arcade_menu) and _arcade_menu.visible:
		_arcade_menu.hide_screen(true)
	_ui_flow.reset_projection()
	_top_hud.visible = false
	_gap_hud.visible = false
	_bottom_hud.visible = false
	_button_hud.visible = true
	_show_story(1)

func _bind_runner(id:String)->bool:
	if _skin_bindings.has(id):return true
	var actor:Node3D=_skin_manager.actor(id)
	if actor==null:return false
	var animator:=_find_animation_player(actor)
	if not is_instance_valid(animator):return false
	_configure_character_clips(animator)
	var rigs:=actor.find_children("*","Skeleton3D",true,false)
	if rigs.is_empty():return false
	var rig:=rigs[0] as Skeleton3D
	var expression=preload("res://scripts/player/inzy_expression.gd").new()
	rig.add_child(expression)
	var modifier=preload("res://scripts/player/stance_modifier.gd").new()
	rig.add_child(modifier)
	modifier.configure()
	rig.skeleton_updated.connect(_flush_visual_foot)
	_skin_bindings[id]={"actor":actor,"anim":animator,"rig":rig,"expression":expression,"stance":modifier,"left":rig.find_bone("Sole.L"),"right":rig.find_bone("Sole.R")}
	if is_instance_valid(_phone):_phone.prewarm_rig(rig)
	return true

func _prepare_character_pair(id:String)->bool:
	if not RosterV19.verified_ready():return _skin_bindings.has(id)
	if _running or _opening_active or _caught_active:return false
	if not _skin_manager.ensure_actor(id) or not _bind_runner(id):return false
	var owner_id:=SkinCatalog.story_owner(id)
	if owner_id.is_empty() or not _owner_manager.ensure_actor(owner_id):return false
	var owner_actor:=_owner_manager.actor(owner_id)
	var rigs:=owner_actor.find_children("*","Skeleton3D",true,false)
	if rigs.is_empty():return false
	if is_instance_valid(_phone):_phone.prewarm_rig(rigs[0] as Skeleton3D)
	return true

# After selection, retain only the actual selected runner and current chaser.
# Never destroy the phone's attached mesh along with a previous skeleton.
func _trim_character_cache(id:String)->void:
	if not RosterV19.verified_ready():return
	for other in _skin_bindings.keys():
		if other==id:continue
		if is_instance_valid(_phone):_phone.release_rig(_skin_bindings[other]["rig"] as Skeleton3D)
		if _skin_manager.discard(other):_skin_bindings.erase(other)
	for other in SkinCatalog.ids("owner"):
		if other==_selected_owner:continue
		var actor:=_owner_manager.actor(other)
		if not is_instance_valid(actor):continue
		var rigs:=actor.find_children("*","Skeleton3D",true,false)
		if not rigs.is_empty() and is_instance_valid(_phone):_phone.release_rig(rigs[0] as Skeleton3D)
		_owner_manager.discard(other)

func _buy_outfit(id: String) -> void:
	if _running or _opening_active:
		return
	if not _retry_pending_save():
		_arcade_menu.refresh(_progress_data,"Finish saving your previous run first.")
		return
	var next := ProgressStore.purchase_candidate(_progress_data,id)
	if next.is_empty():
		_arcade_menu.refresh(_progress_data,"Already owned or not enough earned coins.")
		return
	if not _prepare_character_pair(id):
		_trim_character_cache(_progress.selected_runner())
		_arcade_menu.refresh(_progress_data,"Character unavailable. No coins deducted.")
		return
	if not _progress.commit(next):
		_trim_character_cache(_progress.selected_runner())
		_arcade_menu.refresh(_progress_data,"Could not save purchase. No coins deducted.")
		return
	_progress_data = _progress.data
	if not _activate_game_skin(id):
		push_error("Selected skin not prewarmed")
		return
	_refresh_progress_status()
	_field_audio.feedback("skin_unlock")
	_arcade_menu.refresh(_progress_data,"Unlocked and equipped!")

func _select_outfit(id: String) -> void:
	if _running or _opening_active:
		return
	var next := ProgressStore.select_candidate(_progress_data,id)
	if next.is_empty():
		_arcade_menu.refresh(_progress_data,"Unlock this look in the Store first.")
		return
	if not _prepare_character_pair(id):
		_trim_character_cache(_progress.selected_runner())
		_arcade_menu.refresh(_progress_data,"Character unavailable. Selection unchanged.")
		return
	if not _progress.commit(next):
		_trim_character_cache(_progress.selected_runner())
		_arcade_menu.refresh(_progress_data,"Could not save selection.")
		return
	_progress_data = _progress.data
	if not _activate_game_skin(id):
		push_error("Selected skin not prewarmed")
		return
	_refresh_progress_status()
	_arcade_menu.refresh(_progress_data,"Equipped!")

func _equip_board(id:String,buy:bool)->void:
	if _running or _opening_active or _caught_active or _gear.mode!=0 or not _retry_pending_save():return
	if not _progress.equip_board(id,buy):
		_arcade_menu.refresh(_progress_data,"Deck unavailable or insufficient earned coins.")
		return
	_progress_data=_progress.data
	if not _gear.select_board(id):
		push_error("Unable to mount saved deck")
		return
	_refresh_progress_status()
	_arcade_menu.refresh(_progress_data,"Deck equipped!")

func _open_home_settings() -> void:
	if (_running or _opening_active or _caught_active) and not _paused:
		return
	_home_settings = true
	_story_panel.visible = false
	_pause_title.text = "SETTINGS"
	_pause_resume.text = "BACK"
	_pause_home_button.visible = false
	_pause_panel.visible = true
	_ui_flow.sync()

func _close_menu() -> void:
	if _home_settings:
		_home_settings = false
		_pause_panel.visible = false
		_story_panel.visible = not _paused
		_ui_flow.sync()
		return
	_set_paused(false)

func _set_paused(value: bool) -> void:
	if (not _running and not _opening_active and not _caught_active) or _paused == value:
		return
	_paused = value
	if value and _rules.mode=="live":_challenge_hub.club.leave()
	_gesture.cancel_all()
	_motor.cancel_pending_input()
	_pause_panel.visible = value
	_pause_title.text = "CHASE PAUSED"
	_pause_resume.text = "RESUME"
	_pause_home_button.visible = true
	_pause_button.visible = not value
	if value:
		_player_anim.pause()
		_pursuer_anim.pause()
	else:
		# Locomotion will be restored by the next physics tick; action clips
		# remain sampled by the motor, with no forward playback while paused.
		if _running:
			if _motor.slide_ticks <= 0 and _motor.y <= 0.0 and _motor.vy <= 0.0:
				_play_animation(_player_anim, "run", _game_run_rate(_speed))
			_play_animation(_pursuer_anim, "run", _game_run_rate(_speed))
	_music.stream_paused = _app_backgrounded
	_sfx.stream_paused = value
	_story_voice.set_audio_paused(value)
	_field_audio.set_paused(value)
	_night_ambience.stream_paused = value
	for entry in _obstacles:
		for key in ["horn_node","wheel_node"]:
			var sound = entry.get(key)
			if is_instance_valid(sound):
				sound.stream_paused = value
	_sync_music()
	_ui_flow.sync()

func _panel_style(bg: Color, border: Color, border_width: int = 2, radius: int = 10, margin: int = 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = float(margin)
	style.content_margin_right = float(margin)
	style.content_margin_top = float(margin)
	style.content_margin_bottom = float(margin)
	return style

func _style_button(button: Button, bg: Color, text_color: Color) -> void:
	var normal := _panel_style(bg, Color(1.0, 0.88, 0.46, 1.0), 2, 12, 12)
	var hover := _panel_style(bg.lightened(0.12), Color(1.0, 0.96, 0.72, 1.0), 2, 12, 12)
	var pressed := _panel_style(bg.darkened(0.12), Color(0.95, 0.70, 0.22, 1.0), 2, 12, 12)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_font_size_override("font_size", 20)

func _make_chip(parent: Node, text: String, min_width: float, font_size: int, glyph: String = "") -> Label:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(min_width, 44.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.045, 0.065, 0.84), Color.TRANSPARENT, 0, 18, 12))
	parent.add_child(panel)
	var label := _make_label(text, font_size, Color(0.92, 0.96, 1.0, 1.0))
	if glyph.is_empty():
		panel.add_child(label)
	else:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(row)
		var icon := TextureRect.new()
		icon.texture = ArcadeStyle.icon(glyph)
		icon.custom_minimum_size = Vector2(27,27)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.modulate = ArcadeStyle.GOLD
		row.add_child(icon)
		row.add_child(label)
	return label

func _make_label(text: String, font_size: int = 18, color: Color = Color(1.0, 1.0, 1.0, 1.0)) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.72
	material.metallic = 0.05
	return material

func _make_box(size: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = material
	return mesh_instance

func _build_character(path: String, color: Color) -> Node3D:
	var root := Node3D.new()
	var loaded = load(path)
	var mesh := loaded as Mesh
	if mesh != null:
		var model := MeshInstance3D.new()
		model.mesh = mesh
		model.scale = Vector3(0.75, 0.75, 0.75)
		model.material_override = _make_material(color)
		root.add_child(model)
	else:
		var body := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.42
		capsule.height = 1.5
		body.mesh = capsule
		body.material_override = _make_material(color)
		root.add_child(body)
	return root

func _activate_owner(id:String)->bool:
	if not SkinCatalog.valid_pair(_progress.selected_runner(),id):
		return false
	var next:Node3D=_owner_manager.activate(id)
	if next==null:
		return false
	var old_position:=_pursuer.position if is_instance_valid(_pursuer) else Vector3(0.35,PLAYER_Y,1.2)
	var old_rotation:=_pursuer.rotation if is_instance_valid(_pursuer) else Vector3(0.0,PI,0.0)
	_pursuer=next
	_pursuer.position=old_position
	_pursuer.rotation=old_rotation
	_pursuer_anim=_find_animation_player(_pursuer)
	_configure_character_clips(_pursuer_anim)
	var owner_rigs:=_pursuer.find_children("*","Skeleton3D",true,false)
	_owner_rig=owner_rigs[0] as Skeleton3D if not owner_rigs.is_empty() else null
	_selected_owner=id
	_play_animation(_pursuer_anim,"idle",1.0)
	return is_instance_valid(_pursuer_anim) and is_instance_valid(_owner_rig)

## World randomness must never select the story's recurring chaser. Keep
## the dedicated owner visually distinct from all equipped runner outfits.
func _restore_story_owner()->bool:
	var owner_id:=SkinCatalog.story_owner(_progress.selected_runner())
	if owner_id.is_empty():
		return false
	return _activate_owner(owner_id)

func _activate_game_skin(id:String)->bool:
	if not _skin_bindings.has(id):
		return false
	var actor:Node3D=_skin_manager.activate(id)
	if actor==null:
		return false
	var entry:Dictionary=_skin_bindings[id]
	_player_body=actor
	_player_anim=entry["anim"]
	_runner_skeleton=entry["rig"]
	_runner_foot_left=int(entry["left"])
	_runner_foot_right=int(entry["right"])
	_inzy_expression=entry["expression"]
	_stance_modifier=entry["stance"]
	_player_body.scale=Vector3.ONE*CHARACTER_SCALE
	_player_body.rotation=Vector3(0.0,PI,0.0)
	_play_animation(_player_anim,"idle",1.0)
	_update_story_phone()
	if is_instance_valid(_owner_parent) and (not SkinCatalog.valid_pair(id,_selected_owner) or (RosterV19.verified_ready() and _selected_owner!=SkinCatalog.story_owner(id))):
		if not _restore_story_owner():return false
	if is_instance_valid(_owner_parent):_trim_character_cache(id)
	return true

func _upgrade_magnet_from_store()->void:
	if _running or _opening_active or not _retry_pending_save():
		return
	var level:=int(_progress_data.get("magnet_level",0))
	if level>=5 or not _progress.upgrade_magnet(ArcadeMenu.MAGNET_COSTS[level]):
		_arcade_menu.refresh(_progress_data,"Upgrade unavailable. No coins deducted.")
		return
	_progress_data=_progress.data
	_refresh_progress_status()
	_field_audio.feedback("skin_unlock")
	_arcade_menu.refresh(_progress_data,"Magnet upgraded to %d seconds."%(10+2*(level+1)))

func _redeem_skin_from_store(id:String)->void:
	if _running or _opening_active or not _skin_bindings.has(id) or not _retry_pending_save():
		return
	if not _progress.redeem_skin_token(id):
		_arcade_menu.refresh(_progress_data,"Token redemption unavailable.")
		return
	_progress_data=_progress.data
	if not _activate_game_skin(id):
		push_error("Purchased model not cached")
		return
	_refresh_progress_status()
	_field_audio.feedback("skin_unlock")
	_arcade_menu.refresh(_progress_data,"Unlocked with a skin token!")

func _score_multiplier()->int:
	return 2 if _boost_timer>0.0 or _headstart_timer>0.0 or _booster_ticks>0 else 1

func _start_headstart()->void:
	if _running or _opening_active or _caught_active or not _ui_flow.can_leave() or int(_progress_data.get("headstarts",0))<=0:
		return
	_use_headstart_next_run=true
	_restart_story_intro()
	_use_headstart_next_run=false
	_ui_flow.sync()

func _instance_model(path: String) -> Node3D:
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	return packed.instantiate() as Node3D

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null

func _configure_character_clips(player: AnimationPlayer) -> void:
	if player == null:
		push_error("Missing rig animation player")
		return
	for clip in ["idle", "run", "walk"]:
		if player.has_animation(clip):
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR

# Drive non-looping action clips by physics tick, not render delta or sprint speed.
func _pose_action(clip: String, elapsed: float) -> void:
	_pose_actor_action(_player_anim,clip,elapsed)

func _pose_actor_action(animator: AnimationPlayer,clip: String,elapsed: float) -> void:
	if animator == null or not animator.has_animation(clip):
		return
	if animator.assigned_animation != clip:
		animator.play(clip,0.0)
	animator.pause()
	animator.seek(clampf(elapsed,0.0,animator.get_animation(clip).length),true)

func _play_animation(player: AnimationPlayer, anim_name: String, speed: float) -> void:
	if player == null or not player.has_animation(anim_name):
		return
	player.speed_scale = maxf(0.1, speed)
	if player.current_animation != anim_name or not player.is_playing():
		player.play(anim_name, 0.12)

func _setup_capture() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--capture-gameplay":
			_capture_requested = true
			_capture_witness_enabled = true
		elif arg.begins_with("--capture-dir="):
			_capture_dir = arg.substr("--capture-dir=".length())
	if not _capture_requested:
		return
	_observe_capture_opening_stock()
	if _capture_dir == "":
		_capture_dir = ProjectSettings.globalize_path("res://builds/captures")
	elif not _capture_dir.is_absolute_path():
		_capture_dir = ProjectSettings.globalize_path(_capture_dir)
	DirAccess.make_dir_recursive_absolute(_capture_dir)
	_capture_elapsed = 0.0
	_capture_index = 0
	_capture_started = false
	_status_label.text = "Swipe left/right, swipe up to jump, swipe down to slide."

# The home scene prewarms the authored opening before CLI capture is set up.
# Observe the actual committed, visible stock already in that scene.
func _observe_capture_opening_stock() -> void:
	if not _capture_witness_enabled:
		return
	for obstacle in _obstacles:
		var node: Node3D = obstacle["node"]
		if not is_instance_valid(node) or not node.is_visible_in_tree():
			continue
		var kind := String(obstacle["kind"])
		if kind == "metro":
			_capture_seen_metro = true
		if HazardProfiles.is_train(kind) and float(obstacle.get("approach_ratio", 1.0)) > 1.0:
			_capture_seen_moving_train = true

func _update_capture(delta: float) -> void:
	_capture_elapsed += delta
	if not _capture_started and _capture_elapsed >= 1.0:
		_capture_started = true
		_start_story_intro(421337,"short")
	if _capture_index >= _capture_times.size():
		if _capture_elapsed >= 39.55 and not _capture_shutdown:
			_capture_shutdown = true
			_prepare_capture_shutdown()
		return
	if _capture_elapsed >= _capture_times[_capture_index]:
		_capture_frame(_capture_index)
		_capture_index += 1
		if _capture_index >= _capture_times.size():
			print("CAPTURE_TERRITORY animals=",_territory.seen.has("animal")," traffic=",_territory.traffic_updates," living_animals=",_territory.animals.size()," road=",_territory.seen.has("road_overpass")," farmland=",_territory.seen.has("farmland")," jungle=",_territory.seen.has("jungle")," ghat=",_territory.seen.has("ghat_bridge")," randomized=",_territory.recycle_shuffles," mandir=",_territory.seen.has("mandir")," masjid=",_territory.seen.has("masjid"))
			print("CAPTURE_FIELD gravel=", _field_audio.gravel_contacts, " metal=", _field_audio.metal_contacts, " landings=", _field_audio.landings, " moving_train_audio=", _capture_wheel_audio, " coin_audio=", _field_audio.coin_events, " jump_audio=", _field_audio.jump_events, " roll_audio=", _field_audio.roll_events, " breath_audio=", _field_audio.breath_events, " cloth_audio=", _field_audio.cloth_events, " real_music=", _music.playing)
			print("CAPTURE_POOLS gameplay=",_gameplay_pool.capacity()," peak=",_gameplay_pool.peak_active," exhausted=",_gameplay_pool.exhausted," art=",_art_chunks.capacity()," recycled=",_art_chunks.recycled," dust=",_juice.dust_events," rejected=",_gameplay_pool.rejected_waves)
			print("CAPTURE_TRAVERSAL bridge_phase=",_bridge_phase," bridge_ticks=",_bridge_ticks," roof_coins=",_roof_coins," bridge_coins=",_bridge_coins)
			print("CAPTURE_WITNESS running=", _running, " distance=", _distance, " gap=", _gap, " seed=", _run_seed, " jump=", _capture_demo_jump, " slide=", _capture_demo_slide, " metro=", _capture_seen_metro, " moving=", _capture_seen_moving_train, " roof=", _capture_seen_roof, " roof_ticks=", _capture_roof_ticks, " low_clear=", _capture_low_cleared, " high_clear=", _capture_high_cleared, " pursuer_action=", _capture_pursuer_action, " roll=", _capture_roll_seen)

func _prepare_capture_shutdown() -> void:
	# Movie Maker terminates at a fixed frame count. Drain active audio
	# resources before its exit rather than leaving an in-flight cue/horn.
	if is_instance_valid(_audio): _audio.shutdown()
	_story_voice.reset()
	_field_audio.reset()
	_field_audio.shutdown()
	_music.stop()
	_sfx.stop()
	_night_ambience.stop()
	_music.stream = null
	_sfx.stream = null
	_night_ambience.stream = null
	_stop_train_horns()
	for entry in _obstacles:
		for key in ["horn_node","wheel_node"]:
			var sound = entry.get(key)
			if is_instance_valid(sound):
				sound.stream = null
	_story_voice.set_audio_enabled(false)
	_running = false
	print("CAPTURE_SHUTDOWN drained")

func _capture_frame(index: int) -> void:
	await RenderingServer.frame_post_draw
	var viewport_texture := get_viewport().get_texture()
	if viewport_texture == null:
		return
	var image := viewport_texture.get_image()
	if image == null:
		return
	var path := _capture_dir.path_join("gameplay_%02d.png" % (index + 1))
	image.save_png(path)
	print("captured gameplay frame: ", path)

func _reset_run(auto_start: bool, seed_override: int = -1, preserve_intro_audio: bool = false) -> void:
	var previous_generation:=_generation
	_start_day=RailPass.today()
	if seed_override<0: seed_override=_rules.seed_for(_start_day)
	if seed_override<0 and _tour_stop>=0:
		for attempt in range(512):
			var candidate:=_tour_stop*5701+attempt
			if int(RunGeneration.describe(candidate).station)==_tour_stop:
				seed_override=candidate
				break
	var showcase:=_capture_witness_enabled or "--capture-gameplay" in OS.get_cmdline_user_args()
	if seed_override>=0:
		_generation=RunGeneration.describe(seed_override,showcase)
	else:
		_generation=RunGeneration.next_seed(int(randi()),_progress_data.get("recent_generations",[]))
	if auto_start and not _begin_progress_run():
		_generation=previous_generation
		return
	_frame_budget.reset()
	_mobile_quality.reset()
	_juice.reset()
	_perf_next_report=10.0
	if auto_start and is_instance_valid(_arcade_menu):
		_arcade_menu.hide_screen(true)
	_opening_active = false
	_opening_elapsed=0.0
	_opening_full=false
	_opening_total=OPENING_SECONDS
	_opening_phase=StoryTimeline.Phase.HANDOFF
	_opening_chase_started=false
	_intro_hud_fade=0.0
	if is_instance_valid(_ui_flow.hud): _ui_flow.hud.modulate.a=1.0
	_sync_cinematic_overlay()
	_caught_active = false
	_caught_elapsed = 0.0
	_phone_recovered = false
	if is_instance_valid(_phone):
		_phone.reset()
		if auto_start: _phone.transfer()
	if is_instance_valid(_inzy_expression):
		_inzy_expression.set_glance(0.0)
	_field_audio.reset()
	_field_audio.set_paused(false)
	_field_audio.set_enabled(_effects_enabled())
	_field_audio.set_active(auto_start)
	_field_audio.set_menu_ambience(not auto_start)
	_opening_reaction_played = false
	_capture_wheel_audio = 0
	_home_settings = false
	if is_instance_valid(_audio): _audio.reset_sources()
	if not preserve_intro_audio:
		_story_voice.reset()
	_stop_train_horns()
	_sfx.stop()
	_motor.reset()
	_support_solver.reset()
	_roof_transfer.reset()
	_last_contact.clear()
	_last_contact_metal=false
	_physics_contact_tick=false
	_tick_score_delta=0.0
	_support_distance=0.0
	_pending_visual_foot=-2
	_pursuit.reset()
	_tutorial_spawned = false
	_capture_low_cleared = false
	_capture_high_cleared = false
	_capture_pursuer_action = false
	_capture_roll_seen = false
	_capture_jump_frame = false
	_capture_roll_frame = false
	_capture_demo_jump = false
	_capture_demo_slide = false
	_gesture.cancel_all()
	_entity_id = 0
	_capture_waves.clear()
	_capture_parkour_phase=0
	_capture_parkour_from=-1
	_capture_parkour_to=-1
	_capture_roof_transfer=false
	_paused = false
	_pause_panel.visible = false
	_music.stream_paused = _app_backgrounded
	_sfx.stream_paused = false
	_story_voice.set_audio_paused(false)
	_story_voice.set_audio_enabled(_voices_enabled())
	_night_ambience.stop()
	_night_ambience.stream_paused = false
	_night_ambience.volume_db = -50.0
	_previous_feet = Vector3.ZERO
	_previous_gear_lift = 0.0
	_previous_slide_ticks = 0
	_pa_pending = auto_start
	_chapter = 1
	if not _mobile_rendering:
		StationArt.apply_light(_environment, _sky_material as ProceduralSkyMaterial, _sun, 0)
	_gameplay_pool.release_all()
	_obstacles.clear()
	_roof_courses.clear()
	_roof_floor = 0.0
	_roof_center = -10000.0
	_roof_kind = ""
	_bridge_phase = 0
	_bridge_ticks = 0
	_bridge_coins = 0
	_roof_coins = 0
	_camera_lift = 0.0
	_bridge_camera_fraction = 1.0
	_camera_desired = _camera_base
	_camera.fov = 60.0
	_capture_seen_roof = false
	_capture_roof_ticks = 0
	_coins.clear()
	_powerups.clear()

	for i in range(_track_segments.size()):
		_track_segments[i].position.z = TRACK_LENGTH - float(TRACK_COUNT-1-i) * TRACK_LENGTH
		var wires := _track_wire_nodes[i]
		if wires != null:
			wires.visible = true
	_run_seed = int(_generation["seed"])
	_gear.reset()
	_rules.reset(int(_generation.station),_start_day)
	_route.fixed_course=_rules.fixed_course()
	_route.event_mode=_rules.mode
	_gear.configure(_progress_data.get("passport",{}),_rules.fixed_course() or _rules.mode=="practice")
	if not auto_start: _booster_ticks=0
	_skin_manager.set_running(false)
	_owner_manager.set_running(false)
	# Reassert the persisted player and dedicated story owner every reset.
	if not _activate_game_skin(_progress.selected_runner()):
		push_error("Selected runner missing from prewarmed roster")
		return
	if not _restore_story_owner():
		push_error("Dedicated story owner missing from prewarmed roster")
		return
	_story_voice.set_rail_context(Chapters.selected(_progress_data,Chapters.available_ids()) if Chapters.enabled() else "",_progress.selected_runner(),_selected_owner)
	_crowd.reset()
	_station_variants.apply(int(_generation["station"]))
	_territory.reset(_run_seed,String(StationVariants.ROWS[int(_generation["station"])]["exit"]))
	_art_chunks.reset(_run_seed)
	_chapter_extras.reset(_run_seed)
	if Chapters.enabled():
		var selected:=Chapters.selected(_progress_data,Chapters.available_ids())
		_chapter_weather=Chapters.weather(selected,_run_seed)
		_chapter_world.apply_weather(_environment,_chapter_weather)

	_lane = 1
	_jump_y = 0.0
	_jump_velocity = 0.0
	_slide_timer = 0.0
	_invulnerability = 0.0
	_shield_charges = 0
	_magnet_timer = 0.0
	_headstart_timer = 0.0
	_stumble_timer = 0.0
	_stumble_recovery=0.0
	_run_elapsed=0.0
	if is_instance_valid(_stumble_vignette): _stumble_vignette.modulate.a=0.0
	_run_new_best = false
	_magnet_duration = 10.0 + 2.0 * float(_progress_data.get("magnet_level",0))
	_gift_count = 0
	_coin_pitch_streak = 0
	_coin_pitch_left = 0.0
	_sync_magnet_visual()
	_boost_timer = 0.0
	_camera_shake = 0.0
	_status_timer = 4.0 if auto_start else 0.0
	_speed = START_SPEED
	_score = 0.0
	_distance = 0.0
	_coin_count = 0
	_gap = 8.0
	_next_chapter_score = CHAPTER_SCORE_STEP
	_route.reset(_run_seed,RoutePlanner.FIRST_CENTER,bool(_generation.get("showcase",false)))
	_player.position = Vector3(LANES[_lane], PLAYER_Y, 0.0)
	_player_body.scale = Vector3.ONE * CHARACTER_SCALE
	_player_body.rotation = Vector3(0.0,PI,0.0)
	_pursuer.rotation = Vector3(0.0,PI,0.0)
	_pursuer.position = Vector3(0.35, PLAYER_Y, 1.2)
	if auto_start:
		_camera.position=_camera_base
		_camera.rotation_degrees=Vector3(-18.0,0.0,0.0)
		_update_camera_cutaway()
		_play_animation(_player_anim, "run", 1.0)
		_play_animation(_pursuer_anim, "run", 1.15)
	else:
		_play_animation(_player_anim, "idle", 1.0)
		_play_animation(_pursuer_anim, "idle", 1.0)
	_update_hud()

	_running = auto_start
	_skin_manager.set_running(auto_start)
	_owner_manager.set_running(auto_start)
	_ui_flow.reset_projection()
	_home_title.visible = not auto_start
	_top_hud.visible = auto_start
	_gap_hud.visible = auto_start
	_bottom_hud.visible = auto_start
	_pause_button.visible = auto_start
	_start_button.text = "PLAY" if _chapter == 1 else "CONTINUE"
	_start_button.visible = not auto_start
	_button_hud.visible = true
	_status_label.text = "Swipe left/right, swipe up to jump, swipe down to slide."
	if auto_start:
		_story_panel.visible = false
	_sync_music()
	_update_story_phone()
	_ui_flow.sync()

func _launch_event(mode:String, ticket:int=1, stop:int=-1)->void:
	if mode not in RunRules.MODES or _running or _opening_active or _paused or _caught_active or not _ui_flow.can_leave(): return
	_rules.mode=mode
	_rules.ticket=clampi(ticket,1,999999)
	_tour_stop=stop if stop in range(8) else -1
	_restart_story_intro("short" if bool(_progress_data.get("story_seen",false)) else "auto")

func _on_start_pressed() -> void:
	if not _ui_flow.can_leave() or _running or _opening_active or _caught_active or _home_settings:
		return
	if _gap <= 0.0:
		_restart_playable_run()
		return
	_field_audio.action("ui")
	if _story_panel.visible:
		_start_story_intro()
		return
	_show_story(_chapter)

func _begin_chase(seed_override: int = -1) -> void:
	if not _ui_flow.can_leave() or _warming_visuals or _caught_active:
		return
	_field_audio.action("ui")
	_reset_run(true, seed_override)
	if _running:
		_story_voice.play_event("case_intro")
	_ui_flow.sync()

func _replay_story() -> void:
	_restart_story_intro("full")

func _restart_playable_run() -> void:
	if _rules.mode=="live":_rules.mode="duel"
	# The full cinematic remains replayable in Settings; repeated arcade
	# runs should have immediate control and retain the same single receipt.
	_restart_story_intro("short")
	if _opening_active:
		_skip_story_intro()

func _restart_story_intro(story_mode:String="auto") -> void:
	if _warming_visuals or not _ui_flow.can_leave() or _running or _opening_active or _caught_active or _home_settings:
		return
	_reset_run(false)
	_show_story(1)
	_start_story_intro(-1,story_mode)

func _start_story_intro(seed_override: int = -1,story_mode:String="auto") -> void:
	if _warming_visuals or not _ui_flow.can_leave() or _running or _opening_active or _caught_active or _home_settings:
		return
	if is_instance_valid(_arcade_menu):
		_arcade_menu.hide_screen(true)
	_button_hud.visible = true
	if not _story_panel.visible:
		_reset_run(false,seed_override)
		_show_story(1)
	elif seed_override >= 0 and seed_override!=_run_seed:
		# The preview is already populated, so changing only the RNG here
		# would mismatch its scene/formation and seed. Rebuild from that seed.
		_reset_run(false,seed_override)
		_show_story(1)
	if not _begin_progress_run():
		_show_story(1)
		return
	_opening_seed = _run_seed
	_story_timeline.home_clock=_home_stage_elapsed
	_opening_full=story_mode=="full" or (story_mode!="short" and not _story_seen_for_session and not bool(_progress_data.get("story_seen",false)))
	_opening_total=StoryTimeline.TOTAL_SECONDS if _opening_full else OPENING_SECONDS
	_phone.begin_timeline(_opening_full)
	_opening_phase=StoryTimeline.Phase.ESTABLISHING if _opening_full else StoryTimeline.Phase.HANDOFF
	_opening_chase_started=false
	# Earned headstart keeps the introductory route free of hazards. Both
	# story lengths use the same one already committed run receipt.
	if bool(_progress_data.get("active_headstart",false)):
		for i in range(_obstacles.size()-1,-1,-1):
			if bool(_obstacles[i].get("tutorial",false)):
				_gameplay_pool.release(_obstacles[i]["node"] as Node3D)
				_obstacles.remove_at(i)
		_tutorial_spawned=true
	_opening_active = true
	_skin_manager.set_running(true)
	_owner_manager.set_running(true)
	_ui_flow.sync()
	_field_audio.set_active(true)
	_field_audio.set_menu_ambience(false)
	_opening_reaction_played = false
	_opening_elapsed = 0.0
	_story_panel.visible = false
	_home_title.visible = false
	_start_button.visible = false
	_bottom_hud.visible = true
	_status_label.text = "CHAPTER 01 • THE CHASE"
	if not _opening_full:
		_story_voice.play_event("case_intro")
	_play_animation(_player_anim, "idle", 1.0)
	_play_animation(_pursuer_anim, "idle", 1.0)
	_update_opening(0.0)
	_sync_cinematic_overlay()
	if _capture_requested:
		print("CAPTURE_INTRO started")

func _opening_music_active()->bool:
	return _opening_active and _opening_elapsed>=(StoryTimeline.CHASE_BEGIN if _opening_full else StoryTimeline.SHORT_TRANSFER_AT)

func _sync_cinematic_overlay()->void:
	if is_instance_valid(_cinema_overlay):
		_cinema_overlay.project(_opening_active and not _paused and not _home_settings and not _app_backgrounded)

func _skip_story_intro()->bool:
	if not _opening_active or _paused or _home_settings or _app_backgrounded:
		return false
	_gesture.cancel_all()
	_motor.cancel_pending_input()
	_story_voice.reset() # discard any in-flight optional story caption/cue
	# Fast forward the same receipt, actors and route. No elapsed-world
	# update, second start, headstart spend, or skipped audio cue playback.
	_update_opening(maxf(0.0,_opening_total-_opening_elapsed),true)
	return _running and not _opening_active

func _tick_intro_hud_fade(dt:float)->void:
	if _intro_hud_fade<=0.0:return
	_intro_hud_fade=maxf(0.0,_intro_hud_fade-dt)
	if is_instance_valid(_ui_flow.hud):
		_ui_flow.hud.modulate.a=1.0-_intro_hud_fade/INTRO_HUD_FADE_SECONDS

func _mark_story_seen()->void:
	_story_seen_for_session=true
	if bool(_progress_data.get("story_seen",false)):return
	# Save the preference only; active_run, wallet and the already consumed
	# headstart are copied from the exact durable receipt, never recomputed.
	var candidate:Dictionary=_progress.data.duplicate(true)
	candidate["story_seen"]=true
	if _progress.commit(candidate):
		_progress_data=_progress.data
	else:
		# Continue the valid active run even if optional preference save fails.
		# Session remembers it; next process safely allows a fresh full story.
		_refresh_progress_status()

func _opening_actor(node: Node3D, visual: Node3D, animator: AnimationPlayer, state: Dictionary) -> void:
	var point: Vector3 = state["position"]
	node.position = point+Vector3(0,PLAYER_Y,0)
	visual.rotation = Vector3(float(state["pitch"]),float(state["yaw"]),0.0)
	_play_animation(animator,String(state["animation"]),float(state["rate"]))

func _pose_cinematic_actor(node:Node3D,visual:Node3D,animator:AnimationPlayer,state:Dictionary)->void:
	var point:Vector3=state["position"]
	node.position=point+Vector3(0,PLAYER_Y,0)
	visual.rotation=Vector3(float(state["pitch"]),float(state["yaw"]),0.0)
	var clip:=String(state["animation"])
	if not animator.has_animation(clip):
		clip="idle_character" if animator.has_animation("idle_character") else "idle"
	if not animator.has_animation(clip):return
	var animation:=animator.get_animation(clip)
	var phase:=float(state.get("pose_time",0.0))
	var position:=clampf(phase,0.0,animation.length) if animation.loop_mode==Animation.LOOP_NONE else fposmod(phase,maxf(animation.length,0.001))
	if animator.assigned_animation!=clip:
		animator.play(clip,0.0)
	animator.pause()
	animator.seek(position,true)

func _resume_cinematic_gait(animator:AnimationPlayer)->void:
	if not is_instance_valid(animator) or animator.assigned_animation!="run":return
	var phase:=animator.current_animation_position
	# Resume the exact fixed-step sampled gait on the first gameplay frame.
	animator.play("run",0.0)
	animator.seek(phase,true)

func _cinematic_crowd_attention()->void:
	if not _opening_full:return
	var amount:=smoothstep(StoryTimeline.REACTION_START,StoryTimeline.REACTION_START+0.7,_opening_elapsed)*(1.0-smoothstep(StoryTimeline.PREP_START-0.7,StoryTimeline.PREP_START+0.4,_opening_elapsed))
	for row in _crowd.actors:
		if String(row["clip"])!="idle":continue
		var actor:=row["actor"] as Node3D
		# Existing stationary commuters and vendors glance toward the fictional
		# scene. No new rig, motion trajectory, sound or crowd spawn.
		var toward:Vector3=HomeStage.OWNER_START-actor.global_position
		var yaw:=atan2(toward.x,toward.z)
		actor.rotation.y=lerp_angle(float(row["yaw"]),yaw,0.32*amount if actor.visible else 0.0)

func _update_opening(delta: float,skipping:bool=false) -> void:
	if not _opening_active:return
	_opening_elapsed=minf(_opening_total,_opening_elapsed+maxf(delta,0.0))
	if _opening_total-_opening_elapsed<0.000001:
		_opening_elapsed=_opening_total
	var game_fov:float=_juice.target_fov(START_SPEED)
	var sample:Dictionary=_story_timeline.full_sample(_opening_elapsed,_camera_base,game_fov) if _opening_full else _story_timeline.short_sample(_opening_elapsed,_camera_base,game_fov)
	_opening_phase=int(sample["phase"])
	var runner_state:Dictionary=sample["player"]
	var detective_state:Dictionary=sample["detective"]
	var launch_elapsed:float=sample["launch_elapsed"]
	if is_instance_valid(_inzy_expression):
		var glance_phase:=clampf((launch_elapsed-.68)/1.54,0.0,1.0)
		var glance:=0.53*sin(PI*glance_phase)
		if _opening_full and _opening_elapsed<StoryTimeline.LAUNCH_START:
			glance=0.22*sin(PI*clampf((_opening_elapsed-StoryTimeline.REACTION_START)/(StoryTimeline.LAUNCH_START-StoryTimeline.REACTION_START),0.0,1.0))
		_inzy_expression.set_glance(glance)
	# The incident is implied through a cutaway; animate no handoff action.
	_pose_cinematic_actor(_player,_player_body,_player_anim,runner_state)
	_pose_cinematic_actor(_pursuer,_pursuer,_pursuer_anim,detective_state)
	ContactShadow.update(_player_shadow,_player.position,float(runner_state.get("support_y",0.128)),0.0)
	ContactShadow.update(_pursuer_shadow,_pursuer.position,float(detective_state.get("support_y",0.128)),0.0)
	if is_instance_valid(_cinema_overlay):
		_cinema_overlay.set_transition_opacity(0.0 if skipping else float(sample.get("fade",0.0)))
	_speed=float(runner_state["speed"])
	if not skipping: _field_audio.sync_anim(_player_anim,false,false)
	var transfer_time:=StoryTimeline.TRANSFER_AT if _opening_full else StoryTimeline.SHORT_TRANSFER_AT
	_phone.advance_timeline(_opening_elapsed)
	if _opening_elapsed>=transfer_time and not _opening_reaction_played:
		_opening_reaction_played=true
		# Idempotent fallback covers exact skip boundaries and paused sampling.
		_phone.transfer()
		if not skipping:
			if _opening_full:
				if not _story_voice.play_event("phone_owner_reacts"): _story_voice.play_event("case_intro")
				if is_instance_valid(_audio): _audio.request_duck(0.7)
				# No dubbed dialogue; original captions and existing nonverbal foley only.
			_field_audio.reaction()
	if _opening_full and _opening_elapsed>=StoryTimeline.CHASE_BEGIN and not _opening_chase_started:
		_opening_chase_started=true
		if not skipping: _story_voice.play_event("chase_start")
	_update_story_phone()
	_camera.position=sample["camera"]
	_camera.fov=float(sample["fov"])
	var target:Vector3=sample["target"]
	# A short chapter-specific establishing panorama before the existing
	# fictional editorial incident, smoothly returning to character blocking.
	if _opening_full and Chapters.enabled() and _opening_elapsed<StoryTimeline.INTRO_START and not skipping:
		var amount:=1.0-smoothstep(.65,StoryTimeline.INTRO_START,_opening_elapsed)
		var landmark:=Vector3(10.5,3.2,-1.0) if _chapter_world.selected_id!="25" else Vector3(0.0,3.5,-10.0)
		_camera.position=_camera.position.lerp(Vector3(0.0,5.0,9.0),amount*.65)
		_camera.fov=lerpf(_camera.fov,66.0,amount*.5)
		target=target.lerp(landmark,amount)
	_camera.look_at(target,Vector3.UP)
	TrainGrounding.update_projected_shadows(_obstacles,_camera.global_position.z)
	# Camera/actors move in stationary prewarmed geometry. Skip doesn't
	# fast-forward environmental motion or trigger out-of-time sound cues.
	var environment_dt:=0.0 if skipping else delta
	_crowd.update(environment_dt,-3.0 if bool(sample.get("stage",false)) else -16.0)
	_crowd.consume_vendor_cue() # never carry an ambient staging cue into gameplay
	_crowd.consume_context_cue()
	_cinematic_crowd_attention()
	_territory.update(environment_dt)
	_chapter_extras.update(environment_dt,0.0)
	if not skipping: _field_audio.mix_territory(_territory.active_kind,environment_dt)
	_update_wire_visibility()
	_update_camera_cutaway()
	if _opening_elapsed>=_opening_total:
		_finish_opening(target)
	else:
		_sync_cinematic_overlay()

func _finish_opening(target: Vector3) -> void:
	if not _opening_active:return
	# Recenter the floating-origin gameplay coordinates without changing
	# any actor-to-camera or scenery-to-camera displacement.
	var player_world := _player.position
	_art_chunks.rebase(player_world)
	for segment in _track_segments:
		segment.position = OpeningMotion.rebase_vector(segment.position,player_world)
	for child in _dynamic.get_children():
		var item := child as Node3D
		if item != null:
			item.position = OpeningMotion.rebase_vector(item.position,player_world)
	_pursuer.position = OpeningMotion.rebase_vector(_pursuer.position,player_world)
	_camera.position = OpeningMotion.rebase_vector(_camera.position,player_world)
	_camera.look_at(OpeningMotion.rebase_vector(target,player_world),Vector3.UP)
	_player.position = OpeningMotion.rebase_vector(player_world,player_world)
	ContactShadow.update(_player_shadow,_player.position,0.128,0.0)
	ContactShadow.update(_pursuer_shadow,_pursuer.position,0.128,0.0)
	# The opening and first gameplay frame retain the same gait,
	# animation phase, orientation, chase distance, and velocity.
	_opening_active = false
	if is_instance_valid(_cinema_overlay): _cinema_overlay.set_transition_opacity(0.0)
	if _opening_full: _mark_story_seen()
	_sync_cinematic_overlay()
	_resume_cinematic_gait(_player_anim)
	_resume_cinematic_gait(_pursuer_anim)
	if is_instance_valid(_inzy_expression):
		_inzy_expression.set_glance(0.0)
	_running = true
	_intro_hud_fade=INTRO_HUD_FADE_SECONDS
	if is_instance_valid(_ui_flow.hud): _ui_flow.hud.modulate.a=0.0
	if _opening_full: _story_voice.play_event("run_start")
	_pa_pending = true
	_speed = OpeningMotion.ENTRY_SPEED
	if bool(_progress_data.get("active_headstart",false)):
		_headstart_timer=2.6
	_pursuit.follow_x = _pursuer.position.x
	_pursuit.follow_z = _pursuer.position.z
	_gesture.cancel_all()
	_motor.cancel_pending_input()
	_top_hud.visible = true
	_gap_hud.visible = true
	_pause_button.visible = true
	_status_timer = 3.0
	_status_label.text = "Swipe left/right, swipe up to jump, swipe down to roll."
	_update_hud()
	_crowd.update(0.0)
	_territory.update(0.0)
	_update_wire_visibility()
	_update_camera_cutaway()
	_sync_music()
	if _capture_requested:
		print("CAPTURE_INTRO completed")
		print("CAPTURE_HANDOFF speed=",_speed," relative_pursuer=",_pursuer.position.z," player_z=",_player.position.z)
		print("CAPTURE_STORY phone_with_runner=",_phone.holder==PhoneStory.Holder.RUNNER," owner=",_selected_owner," valid_pair=",SkinCatalog.valid_pair(String(_progress_data["selected_outfit"]),_selected_owner))

func _show_story(chapter: int) -> void:
	var entry := _chapter_entry(chapter)
	_story_title.text = "CHAPTER %02d  •  %s" % [chapter, String(entry["title"])]
	_story_line.text = "A phone is missing. Its owner gives chase."
	_story_hint.text = "A split-second choice. An endless chase."
	_home_title.visible = true
	_home_stage_elapsed=0.0
	_update_home_stage(0.0)
	# Parked opening cars and hurdles exist in the world before Play.
	# Their route coordinates are based on the end of the launch, so the
	# later origin shift cannot visibly spawn or move them relative to us.
	if not _tutorial_spawned:
		var end_sample := OpeningMotion.sample(OPENING_SECONDS,_camera_base)
		var end_pos: Vector3 = end_sample["player"]["position"]
		_spawn_opening_course(end_pos.z)
	_story_button.text = "PLAY" if _score <= 0.0 else "CONTINUE"
	_story_panel.visible = true
	_start_button.visible = false
	_update_story_phone()
	_ui_flow.sync()

func _update_home_stage(delta:float)->void:
	_home_stage_elapsed+=maxf(delta,0.0)
	var sample:=HomeStage.sample(_home_stage_elapsed)
	_pose_cinematic_actor(_player,_player_body,_player_anim,sample["player"])
	_pose_cinematic_actor(_pursuer,_pursuer,_pursuer_anim,sample["detective"])
	if is_instance_valid(_inzy_expression):
		_inzy_expression.set_glance(0.12*sin(_home_stage_elapsed*0.69))
	ContactShadow.update(_player_shadow,_player.position,HomeStage.PLATFORM_TOP,0.0)
	ContactShadow.update(_pursuer_shadow,_pursuer.position,HomeStage.PLATFORM_TOP,0.0)
	_camera.position=sample["camera"]
	_camera.fov=float(sample["fov"])
	_camera.look_at(sample["target"],Vector3.UP)
	TrainGrounding.update_projected_shadows(_obstacles,_camera.global_position.z)
	# Commuters and existing traffic keep the platform alive, but the
	# gameplay train formation and score never advance on the title.
	_crowd.update(delta,-3.0)
	_chapter_extras.update(delta,0.0)
	_crowd.consume_vendor_cue()
	_territory.update(delta)
	_update_story_phone()
	_update_camera_cutaway()

func _chapter_entry(chapter: int) -> Dictionary:
	var index := (chapter - 1) % CHAPTERS.size()
	return CHAPTERS[index]

func _show_voice_caption(text: String, _duration: float) -> void:
	if is_instance_valid(_voice_caption):
		_voice_caption.text = text
	if is_instance_valid(_story_voice):
		_ui_flow.set_caption(_story_voice.caption_text(String(_progress_data.get("subtitles","off")),text))

func _announce(text: String, duration: float) -> void:
	_status_label.text = text
	_status_timer = duration

func _advance_chapter() -> void:
	_chapter += 1
	_next_chapter_score += CHAPTER_SCORE_STEP
	var index := (_chapter - 1) % CHAPTERS.size()
	if not _mobile_rendering:
		StationArt.apply_light(_environment, _sky_material as ProceduralSkyMaterial, _sun, index)
	_field_audio.action("reward")
	_announce("CHAPTER %d — %s" % [_chapter, String(_chapter_entry(_chapter)["title"])], 2.6)
	var story_cues := ["platform_seven", "express_coach", "next_station", "night_yard", "bridge_ahead"]
	_story_voice.play_event(story_cues[index])

func _update_story_phone() -> void:
	if is_instance_valid(_phone):
		_phone.update_pose(_player_body,_pursuer,_runner_skeleton,_owner_rig)

func _haptic_feedback(milliseconds:int)->void:
	if OS.has_feature("android") and bool(_progress_data.get("haptics",true)):
		Input.vibrate_handheld(milliseconds)

func _begin_caught() -> void:
	if not _running or _caught_active:
		return
	_running=false
	_gear.reset()
	_caught_active=true
	if is_instance_valid(_stumble_vignette): _stumble_vignette.modulate.a=0.0
	_haptic_feedback(70)
	_caught_elapsed=0.0
	_caught_owner_start=_pursuer.position
	_caught_runner_start=_player.position
	_caught_camera_start=_camera.position
	_caught_camera_target=_camera.position-_camera.global_basis.z*7.0
	_phone_recovered=false
	_run_new_best=int(_score)>int(_progress_data["best_score"])
	# Snapshot and persist the first-hit result before any interruption.
	_save_finished_run()
	_gesture.cancel_all()
	_motor.cancel_pending_input()
	_magnet_timer=0.0
	_sync_magnet_visual()
	if is_instance_valid(_audio): _audio.play_caught(_last_contact_metal)
	_stop_train_horns()
	_night_ambience.stop()
	if is_instance_valid(_stance_modifier):
		_stance_modifier.feed(false,0.0,maxf(0.128,_roof_floor),false,0.0,0.0)
	_play_animation(_player_anim,"stumble",1.0)
	_play_animation(_pursuer_anim,"idle",1.0)
	_ui_flow.reset_projection()
	_ui_flow.sync()

func _update_caught(dt:float) -> void:
	_caught_elapsed=minf(PhoneStory.RECOVERY_SECONDS,_caught_elapsed+dt)
	var u:=smoothstep(0.0,PhoneStory.RECOVERY_SECONDS,_caught_elapsed)
	# Only animated fictional catch presentation moves, never world/score.
	# Brief visual recoil moves away from the contact, with no extra
	# gameplay distance. Keep the exact terminal motor/receipt fixed.
	var normal:Vector3=_last_contact.get("normal",Vector3.ZERO)
	var recoil:=Vector3(normal.x,0.0,normal.z)*0.23*smoothstep(0.0,0.10,_caught_elapsed)
	_player.position=_caught_runner_start+_safe_caught_recoil(recoil)
	ContactShadow.update(_player_shadow,_player.position,maxf(0.128,_roof_floor+0.004),_motor.y)
	_pursuer.position=_caught_owner_start.lerp(_player.position+Vector3(0.55,0,0.75),u)
	if _caught_elapsed>=0.14:
		_pose_actor_action(_pursuer_anim,"owner_recover",_caught_elapsed-0.14)
	ContactShadow.update(_pursuer_shadow,_pursuer.position,maxf(0.128,_roof_floor+0.004),0.0)
	# Short live-stage recovery framing, with no new scenery or actor warp.
	var close_camera:=_caught_runner_start+Vector3(2.15,2.30,4.55)
	_camera.position=_safe_caught_camera(_camera.position,_caught_camera_start.lerp(close_camera,u))
	var recovery_target:=(_player.position+_pursuer.position)*0.5+Vector3.UP*1.05
	_camera.look_at(_caught_camera_target.lerp(recovery_target,u),Vector3.UP)
	_update_camera_cutaway()
	if _caught_elapsed>=0.62 and not _phone_recovered:
		_phone.recover()
		_phone_recovered=true
		if is_instance_valid(_audio): _audio.play_recovery(_roof_floor>0.05)
	_update_story_phone()
	if _caught_elapsed>=PhoneStory.RECOVERY_SECONDS-0.00001:
		_end_run()

func _safe_caught_recoil(offset:Vector3)->Vector3:
	if offset.length_squared()<0.000001:
		return Vector3.ZERO
	var start:Vector3=_last_contact.get("feet",Vector3.ZERO)
	var first:=INF
	for entry in _obstacles:
		var node:=entry["node"] as Node3D
		var kind:=String(entry["kind"])
		var a:=start-node.position
		var b:=a+offset
		for shape in HazardProfiles.volumes(kind):
			var shape_offset:=Vector3(float(shape["x"]),0,0)
			var time:=Contacts.solid(a-shape_offset,b-shape_offset,float(shape["width"]),float(shape["depth"]),float(shape["bottom"]),float(shape["top"]),CHARACTER_HEIGHT)
			# Ignore only the struck shape's conservative zero-time result
			# as the recoil direction was chosen from its outward normal.
			if time==0.0 and int(entry["id"])==int(_last_contact.get("id",-1)):
				continue
			first=minf(first,time)
		if bool(entry.get("roof",false)):
			var cross_x:=-node.position.x
			first=minf(first,Contacts.solid(a-Vector3(cross_x,0,0),b-Vector3(cross_x,0,0),RoofCourse.BRIDGE_SPAN_HALF,RoofCourse.BRIDGE_HALF,RoofCourse.BRIDGE_HEIGHT-RoofCourse.BRIDGE_THICKNESS,RoofCourse.BRIDGE_HEIGHT-0.08,CHARACTER_HEIGHT))
	return offset if first==INF else offset*maxf(0.0,first-0.01/maxf(offset.length(),0.01))

## Recovery only: prevent the camera centre from traversing any frozen
## analytic solid. No raycast or additional per-frame physics bodies.
func _safe_caught_camera(from:Vector3,to:Vector3)->Vector3:
	var first:=INF
	var radius:=0.16
	for entry in _obstacles:
		var node:=entry["node"] as Node3D
		if not is_instance_valid(node) or not node.visible:
			continue
		var p0:=from-node.position
		var p1:=to-node.position
		for shape in HazardProfiles.volumes(String(entry["kind"])):
			var x:=float(shape["x"])
			var width:=float(shape["width"])+radius
			var length:=float(shape["depth"])+radius
			var low:=Vector3(x-width,float(shape["bottom"])-radius,-length)
			var high:=Vector3(x+width,float(shape["top"])+radius,length)
			var contact:=Contacts.interval(p0,p1,low,high)
			# If authored camera starts inside a solid, this query should
			# permit exiting it rather than lock that frame indefinitely.
			if contact==0.0 and (from-to).length_squared()>0.000001 and not AABB(low,high-low).has_point(p1):
				continue
			first=minf(first,contact)
		if bool(entry.get("roof",false)):
			var low:=Vector3(-node.position.x-RoofCourse.BRIDGE_SPAN_HALF-radius,RoofCourse.BRIDGE_HEIGHT-RoofCourse.BRIDGE_THICKNESS-radius,-RoofCourse.BRIDGE_HALF-radius)
			var high:=Vector3(-node.position.x+RoofCourse.BRIDGE_SPAN_HALF+radius,RoofCourse.BRIDGE_HEIGHT+radius,RoofCourse.BRIDGE_HALF+radius)
			first=minf(first,Contacts.interval(p0,p1,low,high))
	return to if first==INF else from.lerp(to,maxf(0.0,first-0.01/maxf(from.distance_to(to),0.01)))

# Also used by deterministic test fixtures to finish a run immediately.
func _end_run() -> void:
	if not _running and not _caught_active:
		return
	if is_instance_valid(_challenge_hub):_challenge_hub.club.finish()
	var was_caught:=_caught_active
	_caught_active=false
	_phone_recovered=true
	if is_instance_valid(_phone): _phone.recover()
	_update_story_phone()
	if not was_caught:
		_run_new_best=int(_score)>int(_progress_data["best_score"])
	_running = false
	_gear.reset()
	_skin_manager.set_running(false)
	_owner_manager.set_running(false)
	_headstart_timer=0.0
	_paused = false
	_pause_panel.visible = false
	_pause_button.visible = false
	_gesture.cancel_all()
	# Run receipt is durable. A failed write retains the exact snapshot for retry.
	var saved := _pending_run_save.is_empty() if was_caught else _save_finished_run()
	for i in range(_coins.size()-1,-1,-1):
		if bool(_coins[i].get("collected",false)):
			_gameplay_pool.release(_coins[i]["node"] as Node3D)
			_coins.remove_at(i)
	_magnet_timer = 0.0
	_sync_magnet_visual()
	_refresh_progress_status()
	_play_animation(_player_anim, "idle", 1.0)
	_play_animation(_pursuer_anim, "idle", 1.0)
	_gap = 0.0
	_gap_label.text = "PHONE RECOVERED"
	_status_label.text = "Phone recovered. Tap to run again." if saved else "Phone recovered. Progress could not be saved."
	if _rules.result.is_empty(): _story_voice.play_event("caught")
	_field_audio.set_active(false)
	_field_audio.set_menu_ambience(true)
	# Personal best remains a visual badge. A caught result is not applause.
	if is_instance_valid(_audio): _audio.reset_sources()
	_night_ambience.stop()
	_stop_train_horns()
	_sync_music()
	_start_button.text = "TRY AGAIN"
	_start_button.visible = true
	_button_hud.visible = false
	if is_instance_valid(_arcade_menu):
		_arcade_menu.hide_screen(true)
	_ui_flow.reset_projection()
	_ui_flow.sync()

func _move_lane(direction: int) -> void:
	if _running and _stumble_timer<=0.0:
		if absf(float(LANES[_motor.lane])-_motor.x)>0.3 and direction*(float(LANES[_motor.lane])-_motor.x)>0.0:
			return
		var previous_lane: int = _motor.lane
		_motor.move(direction)
		if previous_lane != _motor.lane:
			_rules.switches+=1
			_field_audio.cloth()

func _jump() -> void:
	if _running and _gear.mode!=Skyrail.JET:
		_motor.request_jump()

func _slide() -> void:
	if _running and _gear.mode!=Skyrail.JET:
		_motor.request_slide()

# Hold the last low roll tick only while the standing volume would hit
# an overhead beam that a crouched runner passes. This is the same
# geometry/motion space used by swept collision admission.
func _roll_clearance_blocked(delta: float) -> bool:
	if _motor.slide_ticks != 1:
		return false
	var feet_y: float = _support_solver.y
	var next_x: float = _motor.predicted_x(delta)
	for entry in _obstacles:
		if String(entry["kind"]) != "high":
			continue
		var node := entry["node"] as Node3D
		var advance := _speed * delta * float(entry.get("approach_ratio", 1.0))
		var p0 := Vector3(_motor.x - node.position.x, feet_y, -node.position.z)
		var p1 := Vector3(next_x - node.position.x, feet_y, -node.position.z - advance)
		for shape in HazardProfiles.volumes("high"):
			var part_offset := Vector3(float(shape["x"]), 0.0, 0.0)
			var a := p0 - part_offset
			var b := p1 - part_offset
			var w := float(shape["width"])
			var d := float(shape["depth"])
			var bottom := float(shape["bottom"])
			var top := float(shape["top"])
			if Contacts.solid(a,b,w,d,bottom,top,CHARACTER_HEIGHT)<INF and Contacts.solid(a,b,w,d,bottom,top,SLIDE_HEIGHT)==INF:
				return true
	return false

static func score_speed_target(score: float) -> float:
	return START_SPEED+minf(MAX_SPEED-START_SPEED,maxf(0.0,score)/1100.0)

func _game_run_rate(speed: float) -> float:
	# The world accelerates far beyond a human speed; gait cadence does not.
	# A 0.8 s cycle now gives roughly 156-192 footfalls/min in arcade play.
	var grounded := clampf(speed/OpeningMotion.RUN_METRES_PER_CYCLE_SECOND,0.55,1.25)
	var arcade := lerpf(1.04,1.28,clampf((speed-START_SPEED)/(MAX_SPEED-START_SPEED),0.0,1.0))
	return lerpf(grounded,arcade,smoothstep(5.0,START_SPEED,speed))

func _update_player(delta: float) -> void:
	# If several fixed ticks precede a render, consume the previous pose's
	# actual plant once instead of losing it to a later physics tick.
	_flush_visual_foot()
	# Process buffered vertical intent only against authoritative support.
	# Previous sweep samples were captured before the new pose.
	var action: String = _motor.consume_pending(_support_solver.grounded,delta,_support_solver.can_jump())
	if action == "jump":
		_rules.jumps+=1
		_field_audio.action("jump",_roof_floor>0.05)
		_field_audio.cloth()
	elif action == "slide":
		_rules.rolls+=1
		_field_audio.action("roll",_roof_floor>0.05)
		_field_audio.cloth()
	var landing_from_fast_fall: bool = _motor.fast_fall_slide
	var jump_requested: bool = _support_solver.can_jump() and (action=="jump" or (_support_solver.grounded and _motor.vy>0.0))
	var previous_x:float=_motor.x
	_motor.step_lateral(delta,_roll_clearance_blocked(delta))
	_update_roof_support(delta,previous_x,jump_requested,landing_from_fast_fall)
	if landing_from_fast_fall and _motor.slide_ticks == RunnerMotor.SLIDE_TICKS:
		_rules.rolls+=1
		_field_audio.action("roll",_roof_floor>0.05)
		_field_audio.cloth()
	_field_audio.exertion(delta,_speed)
	_lane = _motor.lane
	_jump_y = _motor.y
	_jump_velocity = _motor.vy
	_slide_timer = float(_motor.slide_ticks) / 60.0
	var sliding: bool = _motor.slide_ticks > 0
	_gear.apply_support_height(_support_solver.y)
	var contact_lift:=lerpf(PLAYER_Y,0.018,smoothstep(0.0,0.30,_support_solver.floor_y))
	_player.position = Vector3(_motor.x, contact_lift + _support_solver.y + _gear.lift, 0.0)
	_player_body.scale = Vector3.ONE * CHARACTER_SCALE
	var cue: Dictionary = _pursuit.update(_motor.x,_motor.y,_roof_floor,_motor.slide_ticks,_motor.air_ticks,_motor.vx,_gap,_speed,delta)
	_pursuer.position = Vector3(float(cue["x"]),PLAYER_Y+float(cue["y"])+float(cue["floor"]),float(cue["z"]))
	# Velocity drives visual bank and yaw only; collision still uses the motor.
	var impact: float = _support_solver.landing_speed
	_juice.tick(delta,_motor.vx,_speed,_motor.y<=0.0,sliding,impact)
	var jet_in_flight:=_gear.mode==Skyrail.JET and _gear.jet_fraction>0.001
	var regular_feet:=_gear.mode==0 or (_gear.mode==Skyrail.JET and not jet_in_flight)
	var grounded_run: bool = regular_feet and not sliding and _support_solver.grounded and _stumble_timer<=0.0
	var sprint_pitch := lerpf(0.045,0.105,smoothstep(3.8,MAX_SPEED,_speed)) if grounded_run else 0.0
	_player_body.rotation.x = lerpf(_player_body.rotation.x,sprint_pitch,1.0-exp(-delta*12.0))
	_pursuer.rotation.x = lerpf(_pursuer.rotation.x,0.0,1.0-exp(-delta*12.0))
	_player_body.rotation.z = _juice.bank
	_player_body.rotation.y = lerpf(_player_body.rotation.y,PI-clampf(_motor.vx*0.010,-0.16,0.16),1.0-exp(-delta*15.0))
	_pursuer.rotation.z = lerpf(_pursuer.rotation.z,clampf(float(cue["vx"])*0.020,-0.20,0.20),1.0-exp(-delta*17.0))

	if jet_in_flight:
		_pose_action("jump",.32)
	elif sliding:
		_pose_action("roll", RunnerMotor.roll_pose_time(_motor.slide_ticks))
		if _player_anim.assigned_animation == "roll" and _motor.slide_ticks < 24 and _motor.slide_ticks > 10:
			_capture_roll_seen = true
			if _capture_requested and not _capture_roll_frame and _motor.slide_ticks == 19:
				_capture_roll_frame = true
				_capture_frame(97)
	elif _jump_y > 0.0 or _jump_velocity > 0.0:
		_pose_action("jump", float(_motor.air_ticks) * RunnerMotor.STEP)
		if _capture_requested and not _capture_jump_frame and _motor.air_ticks == 18:
			_capture_jump_frame = true
			_capture_frame(98)
	elif _stumble_timer>0.0 and _player_anim.has_animation("stumble"):
		_pose_action("stumble",clampf(0.35-_stumble_timer,0.0,0.35))
	else:
		if _gear.mode==Skyrail.BOARD:
			_pose_action("jump",.14)
		else:
			_play_animation(_player_anim, "run", _game_run_rate(_speed))
	if int(cue["slide"])>0:
		_pose_actor_action(_pursuer_anim,"slide",RunnerMotor.roll_pose_time(int(cue["slide"])))
		_capture_pursuer_action = true
	elif int(cue["air"])>0:
		_pose_actor_action(_pursuer_anim,"jump",float(cue["air"])*RunnerMotor.STEP)
		_capture_pursuer_action = true
	else:
		_play_animation(_pursuer_anim, "run", _game_run_rate(maxf(0.6,_speed-0.25)))

	ContactShadow.update(_player_shadow,_player.position, maxf(0.128,_roof_floor+0.004), _motor.y+_gear.lift)
	ContactShadow.update(_pursuer_shadow,_pursuer.position, maxf(0.128,float(cue["floor"])+0.004), float(cue["y"]))
	var phase:=0.0
	if _player_anim.has_animation(_player_anim.assigned_animation):
		phase=fposmod(_player_anim.current_animation_position/maxf(_player_anim.current_animation_length,.001),1.0)
	if is_instance_valid(_stance_modifier):
		_stance_modifier.feed(_support_solver.grounded and regular_feet,phase,maxf(.128,_roof_floor),grounded_run,_juice.bank,-_juice.bank*.5)
	_field_audio.sync_anim(_player_anim, not regular_feet or not _support_solver.grounded, _roof_floor > 0.05)
	_camera.fov = lerpf(_camera.fov,_juice.target_fov(_speed),1.0-exp(-delta*2.8))
	# Follow the last true support softly across lane gaps and roof jumps;
	# falling away from a high roof must not leave camera stranded at 3.2m.
	var supported_y: float = _support_solver.floor_y
	var air_delta: float = _support_solver.y - supported_y
	var lift_goal := supported_y + (0.20 * minf(air_delta,1.5) if air_delta >= 0.0 else 0.75 * air_delta)
	_camera_lift = lerpf(_camera_lift, maxf(0.0,lift_goal), 1.0-exp(-delta*7.5))
	# During cruise the camera shares the absolute flight plane. The virtual
	# ground/roof solver can change support without jerking the sky camera.
	var follow_lift:=lerpf(_camera_lift,_support_solver.y,_gear.jet_fraction)
	_camera.position = _camera_base + Vector3(float(cue["camera_x"]), follow_lift+_gear.lift, 0.0)
	_camera.position+=_juice.camera_offset(_speed,grounded_run,clampf(_camera_shake/0.35,0.0,1.0))
	_camera_desired=_camera.position
	_camera.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	_update_camera_cutaway()

func _on_foot_plant(half:int,on_roof:bool,_landing:bool)->void:
	if not _running or _paused or on_roof or not _support_solver.grounded:
		return
	# The authored contact identity is independent of which foot is lower.
	_pending_visual_foot=half

func _flush_visual_foot()->void:
	if _pending_visual_foot==-2:
		return
	var half:=_pending_visual_foot
	_pending_visual_foot=-2
	if not _running or _paused or not _support_solver.grounded or _roof_floor>0.05:
		return
	var position:=_player.global_position
	if is_instance_valid(_runner_skeleton) and _runner_foot_left>=0 and _runner_foot_right>=0:
		var left:Vector3=_runner_skeleton.global_transform*_runner_skeleton.get_bone_global_pose(_runner_foot_left).origin
		var right:Vector3=_runner_skeleton.global_transform*_runner_skeleton.get_bone_global_pose(_runner_foot_right).origin
		position=left if half==1 else right
		if half<0:
			position=left if left.y<right.y else right
	position.y=maxf(.128,_roof_floor)
	_juice.foot_plant(position,true,true)

func _capture_bridge_drive() -> void:
	if _bridge_phase >= 4:
		return
	for row in _roof_courses:
		if String(row.get("mode","bridge"))!="bridge":
			continue
		var offset := _distance-float(row["center"])
		if _bridge_phase == 0 and _roof_kind == "roof" and _motor.y < 0.01 and offset >= -RoofCourse.BRIDGE_HALF-_speed*0.50 and offset < -RoofCourse.BRIDGE_HALF:
			_jump()
			_bridge_phase=1
		elif _bridge_phase==1 and _roof_kind=="bridge" and _motor.y<0.01:
			_bridge_phase=2
			if _capture_requested:
				_capture_frame(101)
		elif _bridge_phase==2 and _roof_kind=="bridge" and offset>=minf(1.2,22.0-_speed*0.72) and _motor.y<0.01:
			_jump()
			_bridge_phase=3
		elif _bridge_phase==3 and _roof_kind=="roof" and _motor.y<0.01:
			_bridge_phase=4
			if _capture_requested:
				_capture_frame(102)

# Capture-only scripted inputs, all through the actual runner motor. The
# first coach macro demonstrates the optional adjacent roof path; subsequent
# patterns use their conservative ground witness. No player teleport.
func _capture_route_drive()->void:
	if _capture_parkour_phase==1 and _support_solver.grounded and _roof_kind=="roof" and _support_solver.support_id!=_capture_parkour_from and _motor.lane==_capture_parkour_to and absf(_motor.x-float(LANES[_capture_parkour_to]))<0.2 and absf(_roof_floor-ArcadeCoach.HEIGHT)<0.02:
		_capture_parkour_phase=2
		_capture_roof_transfer=true
		print("COACH_ROOF_TRANSFER lane=",_motor.lane," y=",_roof_floor," distance=",_distance," support=",_support_solver.support_id)
		if _capture_requested:
			_capture_frame(103)
	while not _capture_waves.is_empty():
		var cue:Dictionary=_capture_waves[0]
		var action:=String(cue["action"])
		var at:=float(cue["at"])
		if action=="jump":
			at-=_speed*RoutePlanner.JUMP_VELOCITY/RoutePlanner.GRAVITY
		elif action=="roll":
			at-=_speed*0.28
		if _distance<at:
			break
		_capture_waves.pop_front()
		match action:
			"switch":
				_move_lane(int(cue["lane"])-_motor.lane)
			"jump":
				_jump()
			"roll":
				_slide()
			"roof_jump":
				if _support_solver.grounded and _roof_kind=="roof" and absf(_roof_floor-ArcadeCoach.HEIGHT)<0.02:
					_capture_parkour_from=_support_solver.support_id
					_capture_parkour_to=int(cue["lane"])
					_capture_parkour_phase=1
				_jump()
				_move_lane(int(cue["lane"])-_motor.lane)

# Clip a swept virtual coordinate to a closed interval. x/z share t in [0,1].
static func _support_interval(a:float,b:float,low:float,high:float)->Vector2:
	var d:=b-a
	if absf(d)<0.00001:
		return Vector2(0,1) if a>=low and a<=high else Vector2(1,-1)
	var t0:float=(low-a)/d
	var t1:float=(high-a)/d
	return Vector2(maxf(0,minf(t0,t1)),minf(1,maxf(t0,t1)))

# Each entry gives exact virtual displacement. For old intro fixtures ratio
# remains supported; procedural oncoming coaches use world speed +12..18m/s.
func _entry_motion(entry:Dictionary,old_distance:float,new_distance:float,dt:float)->float:
	var scroll:=maxf(0.0,new_distance-old_distance)
	var movement:=scroll*float(entry.get("approach_ratio",1.0))
	var extra:=float(entry.get("move_speed",0.0))
	if extra>0.0 and scroll>0.000001:
		var activation:=float(entry.get("activation",0.0))
		var active_fraction:=clampf((new_distance-maxf(old_distance,activation))/scroll,0.0,1.0)
		movement+=extra*dt*active_fraction
	return movement

func _coach_sample(row:Dictionary,old_distance:float,dt:float,previous_x:float)->Dictionary:
	var support_node:=row.get("node") as Node3D
	if is_instance_valid(support_node) and (not bool(support_node.get_meta("pool_active",false)) or int(row.get("generation",support_node.get_meta("pool_generation",-1)))!=int(support_node.get_meta("pool_generation",-1))):
		return {}
	var mode:=String(row["mode"])
	var ramp:=mode=="ramp_coach"
	var center:=float(row["center"])
	var old_offset:=old_distance-center
	var offset:=_distance-center
	if mode=="moving_coach":
		var node:=row["node"] as Node3D
		old_offset=node.position.z
		offset=old_offset+_entry_motion(row,old_distance,_distance,dt)
		center=_distance-offset
	var lane_x:=float(LANES[int(row["lane"])])
	var low:float=-ArcadeCoach.HALF-(ArcadeCoach.RAMP_RUN if ramp else 0.0)
	var high:float=ArcadeCoach.HALF+(ArcadeCoach.COUPLER_GAP if bool(row.get("link_next",false)) else 0.0)
	if maxf(old_offset,offset)<low or minf(old_offset,offset)>high:
		return {}
	var z_window:=_support_interval(old_offset,offset,low,high)
	var x_window:=_support_interval(previous_x,_motor.x,lane_x-ArcadeCoach.SUPPORT_HALF_WIDTH,lane_x+ArcadeCoach.SUPPORT_HALF_WIDTH)
	var enter:=maxf(z_window.x,x_window.x)
	var leave:=minf(z_window.y,x_window.y)
	if enter>leave or leave<0.0 or enter>1.0:
		return {}
	var h0:=ArcadeCoach.height_at(lerpf(old_offset,offset,enter),ramp)
	var h1:=ArcadeCoach.height_at(lerpf(old_offset,offset,leave),ramp)
	var sample:Dictionary={"id":int(row["support_id"]),"h0":h0,"h1":h1,"enter":enter,"exit":leave,"kind":"roof","center":center}
	if ramp and old_offset<=low and offset>=low and h0<=0.04 and x_window.x<=z_window.x+0.00001:
		sample["continuous_from"]=0
	elif row.has("link_prev_id") and _support_solver.grounded and int(row["link_prev_id"])==_support_solver.support_id and absf(h0-ArcadeCoach.HEIGHT)<0.0001 and old_offset<=-ArcadeCoach.HALF+0.001:
		sample["continuous_from"]=int(row["link_prev_id"])
	return sample

func _certified_roof_transfer(old_distance:float,dt:float,previous_x:float,jump:bool,fast_fall:bool)->Dictionary:
	# Fast early-out keeps ordinary ground running on the original solver.
	if not _support_solver.grounded or jump or fast_fall or _support_solver.support_id<=0 or absf(_support_solver.y-ArcadeCoach.HEIGHT)>0.04:
		_roof_transfer.reset()
		return {}
	var decks:Array[Dictionary]=[]
	for row in _roof_courses:
		var mode:=String(row.get("mode","bridge"))
		if mode not in ["coach","ramp_coach","moving_coach"]:
			continue
		if int(row["support_id"])!=_support_solver.support_id and int(row["lane"])!=_motor.lane:
			continue
		var node:=row["node"] as Node3D
		if not is_instance_valid(node) or not bool(node.get_meta("pool_active",false)) or int(row.get("generation",node.get_meta("pool_generation",-1)))!=int(node.get_meta("pool_generation",-1)):
			continue
		var moving:=mode=="moving_coach"
		var center:=float(row["center"])
		var old_offset:=node.position.z if moving else old_distance-center
		if absf(old_offset)>ArcadeCoach.HALF+0.0001:
			continue
		var ends:Array[float]=[]
		for i in range(RoofTransferSolver.MAX_TICKS):
			var distance:=_distance+_speed*dt*float(i)
			ends.append(old_offset+_entry_motion(row,old_distance,distance,dt*float(i+1)) if moving else distance-center)
		decks.append({"id":int(row["support_id"]),"lane":int(row["lane"]),"generation":int(node.get_meta("pool_generation",-1)),
			"old_offset":old_offset,"ends":ends,"center":_distance-float(ends[0])})
	return _roof_transfer.resolve(decks,_support_solver.support_id,_support_solver.y,_support_solver.grounded,_motor,previous_x,dt,jump,fast_fall)

func _update_roof_support(dt:float=RunnerMotor.STEP,previous_x:float=0.0,jump_requested:bool=false,fast_fall:bool=false) -> void:
	var old_distance:float=_support_distance
	# Reset or editor/test seek isn't game travel; don't sweep through skipped space.
	if absf(_distance-old_distance)>2.0:
		old_distance=_distance
	_support_distance=_distance
	var samples:Array=[{"id":0,"h0":0.0,"h1":0.0,"enter":0.0,"exit":1.0,"kind":"","center":-10000.0}]
	for row in _roof_courses:
		if String(row.get("mode","bridge"))!="bridge":
			var coach_sample:=_coach_sample(row,old_distance,dt,previous_x)
			if not coach_sample.is_empty():
				samples.append(coach_sample)
			continue
		var center:=float(row["center"])
		var old_offset:=old_distance-center
		var offset:=_distance-center
		if maxf(old_offset,offset)<-RoofCourse.COURSE_HALF or minf(old_offset,offset)>RoofCourse.COURSE_HALF:
			continue
		var lane_x:=float(LANES[int(row["lane"])])
		var id:=int(row["support_id"])
		var z_interval:=_support_interval(old_offset,offset,-RoofCourse.COURSE_HALF,RoofCourse.COURSE_HALF)
		var x_interval:=_support_interval(previous_x,_motor.x,lane_x-RoofCourse.SUPPORT_HALF_WIDTH,lane_x+RoofCourse.SUPPORT_HALF_WIDTH)
		var enter:=maxf(z_interval.x,x_interval.x)
		var leave:=minf(z_interval.y,x_interval.y)
		if enter<=leave and leave>=0.0 and enter<=1.0:
			var h0:=RoofCourse.height_at(lerpf(old_offset,offset,enter))
			var h1:=RoofCourse.height_at(lerpf(old_offset,offset,leave))
			var roof_sample:Dictionary={"id":id,"h0":h0,"h1":h1,"enter":enter,"exit":leave,"kind":"roof","center":center}
			# Only the authored entry seam at zero elevation may link ground
			# to this course. A side-entry into an elevated footprint cannot.
			if old_offset<=-RoofCourse.COURSE_HALF and offset>=-RoofCourse.COURSE_HALF and h0<=0.04:
				roof_sample["continuous_from"]=0
			samples.append(roof_sample)
			if _support_solver.support_id==id and old_offset<RoofCourse.COURSE_HALF and offset>=RoofCourse.COURSE_HALF and x_interval.y>=1.0:
				# Continuous exit seam. Preserve the true previous height.
				samples[0]["continuous_from"]=id
				samples[0]["h0"]=_support_solver.y
		var bz:=_support_interval(old_offset,offset,-RoofCourse.BRIDGE_HALF,RoofCourse.BRIDGE_HALF)
		var bx:=_support_interval(previous_x,_motor.x,-RoofCourse.BRIDGE_SPAN_HALF,RoofCourse.BRIDGE_SPAN_HALF)
		enter=maxf(bz.x,bx.x)
		leave=minf(bz.y,bx.y)
		if enter<=leave and leave>=0.0 and enter<=1.0:
			samples.append({"id":id+1,"h0":RoofCourse.BRIDGE_HEIGHT,"h1":RoofCourse.BRIDGE_HEIGHT,"enter":enter,"exit":leave,"kind":"bridge","center":center})
	# The narrow same-height lateral gap between adjacent coaches is an
	# intentional arcade seam; a swipe alone is valid only when both actual
	# decks stay present through the predicted six-tick crossing.
	var transfer := _certified_roof_transfer(old_distance,dt,previous_x,jump_requested,fast_fall)
	if not transfer.is_empty():
		samples.push_front(transfer)
	_support_solver.step(dt,samples,jump_requested,fast_fall)
	# Compatibility projection for existing animation/audio/collision presentation.
	# Never let an unlanded platform above the feet become the receiver.
	_roof_floor=0.0
	_roof_center=-10000.0
	_roof_kind=""
	for s in samples:
		if float(s["exit"])<0.9999:
			continue
		var h:=float(s["h1"])
		if h>_roof_floor and h<=_support_solver.y+0.0001:
			_roof_floor=h
			_roof_center=float(s["center"])
			_roof_kind=String(s["kind"])
	_motor.y=maxf(0.0,_support_solver.y-_roof_floor)
	_motor.vy=_support_solver.vy
	if _support_solver.grounded:
		_motor.y=0.0
		_motor.air_ticks=0
		if fast_fall:
			_motor.slide_ticks=RunnerMotor.SLIDE_TICKS
			_motor.fast_fall_slide=false
		if _capture_witness_enabled:
			if _roof_kind=="bridge":
				_bridge_ticks+=1
			elif _roof_kind=="roof" and RoofCourse.is_deck(_distance-_roof_center):
				if not _capture_seen_roof and _capture_requested:
					_capture_frame(99)
				_capture_seen_roof=true
				_capture_roof_ticks+=1
	else:
		_motor.air_ticks+=1

func _pursuer_roof_height() -> float:
	if _roof_floor<=0.0:
		return 0.0
	for row in _roof_courses:
		var mode:=String(row.get("mode","bridge"))
		if mode=="bridge":
			if is_equal_approx(float(row["center"]),_roof_center):
				return RoofCourse.height_at(_distance-float(row["center"])-_pursuer.position.z)
			continue
		var offset:=_distance-float(row["center"])-_pursuer.position.z
		if mode=="moving_coach":
			offset=(row["node"] as Node3D).position.z-_pursuer.position.z
		if absf(_pursuer.position.x-float(LANES[int(row["lane"])]))<=ArcadeCoach.SUPPORT_HALF_WIDTH and offset>=-ArcadeCoach.HALF-(ArcadeCoach.RAMP_RUN if mode=="ramp_coach" else 0.0) and offset<=ArcadeCoach.HALF:
			return ArcadeCoach.height_at(offset,mode=="ramp_coach")
	return 0.0

# Only authored playable cross decks carry a physical overhead volume.
# Decorative center spans are cut away separately without touching gameplay.
# Check the whole transition travel window (not just this frame's overlap).
func _jet_transition_clear() -> bool:
	if _gear.mode!=Skyrail.JET:
		return true
	var ahead:=_speed*Skyrail.JET_TRANSITION+1.0
	for entry in _obstacles:
		if not bool(entry.get("roof",false)):
			continue
		var node:=entry["node"] as Node3D
		if not is_instance_valid(node):
			continue
		if node.position.z>=-RoofCourse.BRIDGE_HALF-ahead and node.position.z<=RoofCourse.BRIDGE_HALF+1.0:
			return false
	return true

# A lightweight equivalent to a camera boom shape cast for the actual
# analytic cross deck. Do not hide the playable bridge or remove its solids.
# Shorten promptly on contact and recover smoothly after it clears.
func _update_bridge_camera_clearance(dt:float)->void:
	var pivot:=_player.position+Vector3.UP*1.15
	var first:=1.0
	var radius:=0.38 # includes the existing 0.25 near plane at wide FOV
	for entry in _obstacles:
		if not bool(entry.get("roof",false)): continue
		var node:=entry["node"] as Node3D
		if not is_instance_valid(node): continue
		if absf(node.position.z-pivot.z)>RoofCourse.BRIDGE_HALF+_camera_base.z+1.0: continue
		var center:=Vector3(0.0,0.0,node.position.z)
		var low:=Vector3(-RoofCourse.BRIDGE_SPAN_HALF-radius,RoofCourse.BRIDGE_HEIGHT-RoofCourse.BRIDGE_THICKNESS-radius,-RoofCourse.BRIDGE_HALF-radius)
		var high:=Vector3(RoofCourse.BRIDGE_SPAN_HALF+radius,RoofCourse.BRIDGE_HEIGHT+radius,RoofCourse.BRIDGE_HALF+radius)
		# If the pivot itself is inside the expanded box, let an above-deck
		# camera exit the margin; a real body impact is handled by collision.
		var box:=AABB(low,high-low)
		var a:=pivot-center
		var b:=_camera_desired-center
		if box.has_point(a) and not box.has_point(b): continue
		var t:=Contacts.interval(a,b,low,high)
		if t<INF: first=minf(first,maxf(0.0,t-0.015))
	_bridge_camera_fraction=minf(first,lerpf(_bridge_camera_fraction,first,1.0-exp(-dt*9.0)))
	if _bridge_camera_fraction>0.999: _bridge_camera_fraction=1.0
	_camera.position=pivot.lerp(_camera_desired,_bridge_camera_fraction)
	if _bridge_camera_fraction<1.0:
		var target:=_player.position+Vector3.UP*1.45
		if _camera.position.distance_squared_to(target)>.0001:
			_camera.look_at(target,Vector3.UP)
	else:
		_camera.rotation_degrees=Vector3(-18.0,0.0,0.0)

func _update_camera_cutaway() -> void:
	if is_instance_valid(_camera) and is_instance_valid(_player):
		Cutaway.update(_overhead_occluders,_camera.global_position,_player.global_position,_gear.mode==Skyrail.JET)

func _update_wire_visibility() -> void:
	for i in range(_track_segments.size()):
		var segment:=_track_segments[i]
		var in_arcade:=false
		for row in _roof_courses:
			var mode:=String(row.get("mode","bridge"))
			var center_z:=_distance-float(row["center"])
			var extent:=RoofCourse.COURSE_HALF if mode=="bridge" else ArcadeCoach.HALF+(ArcadeCoach.RAMP_RUN if mode=="ramp_coach" else 0.0)
			if mode=="moving_coach":
				center_z=(row["node"] as Node3D).position.z
			if absf(segment.position.z-center_z)<=TRACK_LENGTH*0.5+extent:
				in_arcade=true
				break
		var wires:=_track_wire_nodes[i]
		if wires!=null:
			var near_view:=absf(segment.position.z-_camera.position.z)<TRACK_LENGTH*0.5+3.0
			wires.visible=not in_arcade and not near_view

func _update_world(delta: float) -> void:
	var recycled: Array[Node3D]=[]
	for segment in _track_segments:
		segment.position.z += _speed * delta
		if segment.position.z > TRACK_LENGTH+5.0:
			segment.position.z -= TRACK_LENGTH * float(_track_segments.size())
			recycled.append(segment)
	_territory.reroll_far(recycled)
	_art_chunks.advance(delta,_speed)
	_update_wire_visibility()
	_crowd.update(delta)
	_territory.update(delta)
	_chapter_extras.update(delta,_speed)
	_field_audio.mix_territory(_territory.active_kind,delta)
	var route_cue:=_crowd.consume_context_cue()
	if not route_cue.is_empty():_story_voice.play_rail_ambient(route_cue)
	elif _crowd.consume_vendor_cue():
		_story_voice.play_event("vendor_chai")

	for i in range(_obstacles.size() - 1, -1, -1):
		var entry:Dictionary=_obstacles[i]
		var node:=entry["node"] as Node3D
		entry["previous_z"]=node.position.z
		node.position.z+=_entry_motion(entry,_distance-_speed*delta,_distance,delta)
		if not bool(entry.get("roof",false)) and not bool(entry.get("parked",false)):
			_check_train_warning(entry)
		if node.position.z>float(entry["half_length"])+16.0:
			# Remove support metadata before the pooled node may be reused.
			for r in range(_roof_courses.size()-1,-1,-1):
				if _roof_courses[r].get("node")==node:
					_roof_courses.remove_at(r)
			_gameplay_pool.release(node)
			_obstacles.remove_at(i)

	for i in range(_roof_courses.size()-1,-1,-1):
		if String(_roof_courses[i].get("mode","bridge"))=="bridge" and _distance-float(_roof_courses[i]["center"])>RoofCourse.COURSE_HALF+20.0:
			_roof_courses.remove_at(i)
	_update_coin_motion(delta)

	for i in range(_powerups.size() - 1, -1, -1):
		var node := _powerups[i]["node"] as Node3D
		node.position.z += _speed * delta
		node.rotation_degrees.y += delta * 120.0
		if node.position.z > 18.0:
			_gameplay_pool.release(node)
			_powerups.remove_at(i)

	if not _tutorial_spawned and _running:
		_spawn_opening_course(_distance)

	# Distance coordinates make route/pickups independent of frame rate or boost.
	while _route.is_ready(_distance):
		var wave:Dictionary=_route.peek()
		if _rules.mode=="quiet":
			# The verified ground corridor stays coin-free. Optional detours
			# carry the only coins. No automatic magnet can end this event.
			var risky := 0
			var occupied := [int(wave.entry_lane)]
			for step in wave.witness: occupied.append(int(step.lane))
			while risky < 3 and risky in occupied: risky+=1
			wave.pickups.clear()
			if risky<3:
				RoutePlanner._coins(wave.pickups,risky,float(wave.start)+4.0)
		_route.commit_ready(_speed,_spawn_wave(wave))
	TrainGrounding.update_projected_shadows(_obstacles,_camera.global_position.z)

func _spawn_opening_course(origin_z: float) -> void:
	_tutorial_spawned = true
	var events:=IntroCourse.events(int(_generation.get("formation",0)))
	var counts:Dictionary={}
	var seq:=_entity_id
	for event in events:
		_count_request(counts,_obstacle_pool_key(String(event["kind"]),false,seq))
		seq+=1
	if not _gameplay_pool.can_reserve(counts):
		push_warning("Opening formation omitted: prewarmed capacity unavailable")
		return
	for event in events:
		var kind := String(event["kind"])
		var ratio := float(event.get("ratio",1.0))
		_spawn_obstacle(int(event["lane"]),kind,origin_z-float(event["center"])*ratio,ratio)
		_obstacles[-1]["tutorial"] = true
		if HazardProfiles.is_train(kind) and ratio <= 1.0:
			_obstacles[-1]["parked"] = true

func _count_request(counts:Dictionary,key:String)->void:
	counts[key]=int(counts.get(key,0))+1
func _obstacle_pool_key(kind:String,roof:bool,seq:int)->String:
	var key: String = "roof_consist" if roof else "obstacle_"+kind
	if kind=="consist":
		key+="_a" if seq%2==0 else "_b"
	return key
func _spawn_wave(wave:Dictionary)->bool:
	if not wave.has("hazards"):
		_spawn_legacy_wave(wave)
		return true
	var counts:Dictionary={}
	var seq:=_entity_id
	for h in wave["hazards"]:
		var kind:=String(h["kind"])
		var bridge:=kind=="bridge_consist"
		_count_request(counts,_obstacle_pool_key("consist" if bridge else kind,bridge,seq))
		seq+=1
	for q in wave["pickups"]:
		var kind:=String(q["kind"])
		_count_request(counts,"coin" if kind=="coin" else "power_"+kind)
	if not _gameplay_pool.can_reserve(counts):
		# Failed macro reservation publishes no nodes. Commit a clear connector
		# and retain its entry lane; the following witness is regenerated from
		# that lane. Never freeze the UI or instantiate more objects mid-run.
		push_warning("Arcade macro omitted; safe connector: "+String(wave["name"]))
		return false
	var new_supports:Array[Dictionary]=[]
	for h in wave["hazards"]:
		var kind:=String(h["kind"])
		var bridge:=kind=="bridge_consist"
		var lane:=int(h["lane"])
		var center:=float(h["at"])
		_spawn_obstacle(lane,"consist" if bridge else kind,_distance-center,1.0,bridge)
		var entry:Dictionary=_obstacles.back()
		entry["move_speed"]=float(h["move_speed"])
		entry["activation"]=float(h["activation"])
		if _capture_witness_enabled and entry["move_speed"]>0.0:
			_capture_seen_moving_train=true
		if bridge:
			_roof_courses.append({"center":center,"lane":lane,"support_id":2*int(entry["id"]),"mode":"bridge","node":entry["node"]})
		elif kind in ["coach","ramp_coach","moving_coach"]:
			entry["parked"]=kind!="moving_coach"
			var row:Dictionary={"center":center,"lane":lane,"support_id":2*int(entry["id"]),"mode":kind,"node":entry["node"],"generation":int((entry["node"] as Node3D).get_meta("pool_generation",-1)),"move_speed":entry["move_speed"],"activation":entry["activation"],"link_next":bool(h.get("link_next",false)),"link_prev_at":float(h.get("link_prev_at",-10000.0))}
			var joint:Node3D=(entry["node"] as Node3D).get_node("CoachArt/CoachJoint")
			joint.visible=bool(row["link_next"])
			_roof_courses.append(row)
			new_supports.append(row)
	for row in new_supports:
		for prev in new_supports:
			if int(prev["lane"])==int(row["lane"]) and bool(prev["link_next"]) and absf(float(prev["center"])-float(row["link_prev_at"]))<0.001:
				row["link_prev_id"]=int(prev["support_id"])
	for q in wave["pickups"]:
		var x:=float(q["x"])
		var lane:=clampi(roundi(x/2.6)+1,0,2)
		var z:=_distance-float(q["at"])
		var kind:=String(q["kind"])
		if kind=="coin":
			_spawn_coin(lane,z,maxf(0.0,float(q["y"])-0.95),String(q["surface"]),x)
		else:
			_spawn_powerup(lane,z,kind,maxf(0.0,float(q["y"])-0.85))
	if _capture_witness_enabled:
		if bool(_generation.get("showcase",false)) and int(wave["index"])==0 and wave.has("parkour"):
			var path:Dictionary=wave["parkour"]
			_capture_waves.append({"action":"roof_jump","lane":int(path["to_lane"]),"at":float(path["launch"])})
			_capture_waves.append({"action":"switch","lane":1,"at":float(path["exit_after"])})
			_capture_waves.append({"action":"switch","lane":int(path["exit_lane"]),"at":float(path["exit_after"])+4.0})
		elif bool(_generation.get("showcase",false)) and int(wave["index"])==1 and wave.has("bridge_demo"):
			var demo:Dictionary=wave["bridge_demo"]
			_capture_waves.append({"action":"switch","lane":int(demo["lane"]),"at":float(demo["enter"])})
			_capture_waves.append({"action":"switch","lane":int(demo["exit_lane"]),"at":float(demo["exit"])})
		else:
			for command in wave["witness"]:
				_capture_waves.append(command)
		print("ARCADE_WAVE name=",wave["name"]," start=",wave["start"]," beat=",wave["beat"]," hazards=",wave["hazards"].size())
	return true

func _spawn_legacy_wave(wave: Dictionary) -> void:
	# Verify the entire wave can be prepared before publishing any node. The
	# synchronous tick has no other pool consumers until all members commit.
	var counts:Dictionary={}
	var seq:=_entity_id
	_count_request(counts,_obstacle_pool_key(String(wave["kind"]),false,seq))
	seq+=1
	if int(wave.get("companion_lane",-1))>=0:
		_count_request(counts,_obstacle_pool_key("train",false,seq))
		seq+=1
	if bool(wave.get("roof",false)):
		_count_request(counts,_obstacle_pool_key("consist",true,seq))
		counts["coin"]=10
	else:
		counts["coin"]=RoutePlanner.TRAIL_OFFSETS.size()
	if not String(wave["reward"]).is_empty():
		_count_request(counts,"power_"+String(wave["reward"]))
	if not _gameplay_pool.can_reserve(counts):
		# Clear fallback: never publish a partial hazard course. The planned
		# safe lane remains clear. Stress tests require zero rejected waves.
		push_warning("Wave omitted: reserved capacity unavailable.")
		return
	var center := float(wave["center"])
	var safe_lane := int(wave["safe_lane"])
	var ratio := float(wave.get("approach_ratio",1.0))
	_spawn_obstacle(int(wave["blocked_lane"]), String(wave["kind"]), (_distance - center)*ratio, ratio)
	var companion := int(wave.get("companion_lane",-1))
	if companion>=0:
		var companion_ratio := float(wave.get("companion_ratio",1.40))
		_spawn_obstacle(companion,"train",(_distance-center)*companion_ratio,companion_ratio)
	var roof := bool(wave.get("roof",false))
	if roof:
		_spawn_obstacle(safe_lane,"consist",_distance-center,1.0,true)
		_roof_courses.append({"center": center, "lane": safe_lane,"support_id":2*_entity_id})
		for offset in [-21,-16,-11,9,14,19,25]:
			_spawn_coin(safe_lane,_distance-center-float(offset),RoofCourse.height_at(float(offset)),"roof")
		for offset in [-3,0,3]:
			_spawn_coin(safe_lane,_distance-center-float(offset),RoofCourse.BRIDGE_HEIGHT,"bridge")
	if not roof:
		for offset in RoutePlanner.TRAIL_OFFSETS:
			_spawn_coin(safe_lane, _distance - (center + float(offset)))
	if not String(wave["reward"]).is_empty():
		_spawn_powerup(safe_lane, _distance - (center + 10.0), String(wave["reward"]),RoofCourse.height_at(10.0) if roof else 0.0)

func _next_entity_id() -> int:
	_entity_id += 1
	return _entity_id

func _create_obstacle(kind: String, coach_path: String, roof: bool) -> Node3D:
	var node := Node3D.new()

	if kind in ["coach","ramp_coach","moving_coach"]:
		var coach:=ArcadeCoach.build(coach_path,kind=="ramp_coach")
		if coach==null:
			node.free()
			push_error("Required arcade coach art missing: "+coach_path)
			return null
		node.add_child(coach)
		RailFinish.apply(coach.get_node("NormalizedImport"))
		for item in coach.find_children("*","GeometryInstance3D",true,false):
			(item as GeometryInstance3D).layers=2
		TrainGrounding.attach(node,coach.get_node("NormalizedImport"),kind)
		_prepare_train_audio(node)
		return node

	var color := Color(0.95, 0.45, 0.10, 1.0)
	var glb_path := MODEL_LOW_BARRIER
	var model_path := String(FALLBACK_MODELS["low"])
	var model_scale := 0.75
	var visual_scale := 1.0
	var visual_y := 0.43
	var half_length := HazardProfiles.half_depth(kind)
	var size := Vector3(1.9, 0.85, 0.7)
	if kind == "high":
		color = Color(0.85, 0.12, 0.45, 1.0)
		glb_path = MODEL_HIGH_BARRIER
		model_path = String(FALLBACK_MODELS["high"])
		visual_y = 1.55
	elif HazardProfiles.is_train(kind):
		color = Color(0.10, 0.48, 0.62, 1.0)
		glb_path = HazardProfiles.rail_vehicle_model(kind)
		model_path = String(FALLBACK_MODELS["train"])
		model_scale = 0.6
		visual_scale = 1.0
		visual_y = HazardProfiles.rail_vehicle_base(kind)
		var shape: Dictionary = HazardProfiles.volumes(kind)[0]
		size = Vector3(float(shape["width"])*2.0, float(shape["top"]), half_length*2.0)

	var visual: Node3D = RailConsist.build(coach_path) if kind=="consist" else _instance_model(ArcadeCoach.model_path(glb_path) if HazardProfiles.is_train(kind) else glb_path)
	if visual != null:
		visual.scale = Vector3(visual_scale, visual_scale, visual_scale)
		if HazardProfiles.is_train(kind):
			visual.position.y = visual_y
			visual.rotation_degrees.y = 180.0
			TrainGrounding.align_vehicle(visual,kind)
	elif HazardProfiles.is_train(kind):
		push_error("Required measured train asset missing: " + glb_path)
		node.free()
		return null
	else:
		var loaded = load(model_path)
		var mesh := loaded as Mesh
		var fallback: MeshInstance3D
		if mesh != null:
			fallback = MeshInstance3D.new()
			fallback.mesh = mesh
			fallback.scale = Vector3(model_scale, model_scale, model_scale)
		else:
			fallback = _make_box(size, _make_material(color))
		fallback.material_override = _make_material(color)
		fallback.position.y = visual_y
		visual = fallback
	node.add_child(visual)
	if not HazardProfiles.is_train(kind):
		EventArt.warm(node,visual,kind)
		_decorate_warning_barrier(visual,kind)
		if kind=="low":
			visual.scale.y*=1.1/0.82
		elif kind=="high":
			visual.scale.y*=1.2/1.145

	if roof:
		RoofCourse.build_deck(node)
		RoofCourse.build_bridge(node,0.0)
	if HazardProfiles.is_train(kind):
		RailFinish.apply(visual)
		for item in visual.find_children("*","GeometryInstance3D",true,false):
			(item as GeometryInstance3D).layers=2
		TrainGrounding.attach(node,visual,kind)
		_prepare_train_audio(node)
	return node

func _warm_gameplay_pool() -> void:
	# Full macros plus lookahead/behind envelopes; all render/audio resources
	# stay allocated through restarts and never instantiate during gameplay.
	for kind in ["low","high","train","metro","engine"]:
		var count:=16 if kind in ["low","high"] else (8 if kind=="train" else 4)
		for i in range(count):
			_register_pooled("obstacle_"+kind,_create_obstacle(kind,HazardProfiles.COACH_MODEL,false))
		if is_instance_valid(_startup_overlay): await get_tree().process_frame
	for i in range(2):
		var suffix:String=["a","b"][i]
		var coach:String=[HazardProfiles.COACH_MODEL,HazardProfiles.LHB_MODEL][i]
		for copy in range(2):
			_register_pooled("obstacle_consist_"+suffix,_create_obstacle("consist",coach,false))
			_register_pooled("roof_consist_"+suffix,_create_obstacle("consist",coach,true))
		if is_instance_valid(_startup_overlay): await get_tree().process_frame
	for kind in ["coach","ramp_coach","moving_coach"]:
		var count:=16 if kind=="coach" else (6 if kind=="ramp_coach" else 4)
		for i in range(count):
			var coach:String=HazardProfiles.COACH_MODEL if i%2==0 else HazardProfiles.LHB_MODEL
			_register_pooled("obstacle_"+kind,_create_obstacle(kind,coach,false))
		if is_instance_valid(_startup_overlay): await get_tree().process_frame
	for i in range(256):
		_register_pooled("coin",_create_coin())
		if is_instance_valid(_startup_overlay) and i%32==31:
			_startup_overlay.report(.65+.09*float(i+1)/256.0,"Preparing collectibles…")
			await get_tree().process_frame
	for kind in POWERUP_TYPES:
		for i in range(12):
			_register_pooled("power_"+kind,_create_powerup(kind))
		if is_instance_valid(_startup_overlay): await get_tree().process_frame
	print("GAMEPLAY_POOL warmed=",_gameplay_pool.capacity())

func _register_pooled(key: String,node: Node3D) -> void:
	assert(node!=null)
	_dynamic.add_child(node)
	_gameplay_pool.register(key,node)

func _prepare_train_audio(train: Node3D) -> void:
	var horn:=AudioStreamPlayer3D.new()
	horn.name="ApproachWarningHorn"
	horn.bus=&"Foley"
	horn.stream=TRAIN_HORN
	horn.unit_size=14.0
	horn.max_distance=46.0
	horn.volume_db=-16.0
	train.add_child(horn)
	var wheels:=AudioStreamPlayer3D.new()
	wheels.name="RecordedRollingTrain"
	wheels.bus=&"Ambient"
	wheels.stream=TRAIN_WHEELS
	wheels.position=Vector3(0,0.4,0)
	wheels.unit_size=18.0
	wheels.max_distance=55.0
	wheels.volume_db=-11.0
	train.add_child(wheels)

func _spawn_obstacle(lane: int, kind: String, z: float, approach_ratio: float = 1.0, roof: bool = false) -> void:
	var key:=_obstacle_pool_key(kind,roof,_entity_id)
	var node:=_gameplay_pool.reserve(key)
	if node==null:
		return
	node.position=Vector3(LANES[lane],0,z)
	if kind in ["high","low"]:EventArt.select(node,kind,_rules.mode)
	node.rotation=Vector3.ZERO
	node.scale=Vector3.ONE
	if kind in ["coach","ramp_coach","moving_coach"]:
		(node.get_node("CoachArt/CoachJoint") as Node3D).hide()
	if roof:
		(node.get_node("ArcadeBridge") as Node3D).position.x=-float(LANES[lane])
	if _capture_witness_enabled and kind=="metro":
		_capture_seen_metro=true
	if _capture_witness_enabled and HazardProfiles.is_train(kind) and approach_ratio>1.0:
		_capture_seen_moving_train=true
	var half_length:=RoofCourse.COURSE_HALF if roof else HazardProfiles.half_depth(kind)
	_gameplay_pool.commit(node)
	_obstacles.append({"id":_next_entity_id(),"node":node,"lane":lane,"kind":kind,"hit":false,"passed":false,"half_length":half_length,"warned":false,"approach_ratio":approach_ratio,"roof":roof})

# Generic high-contrast warning paint, not borrowed reference artwork.
func _decorate_warning_barrier(model: Node3D, kind: String) -> void:
	if kind == "low":
		for child in model.find_children("*","MeshInstance3D",true,false):
			var mesh := child as MeshInstance3D
			if String(mesh.name).begins_with("Hazard"):
				mesh.material_override = _make_material(Color(0.81,0.10,0.09))
	elif kind == "high":
		# Sign fits within the existing high-barrier volume and never creates a collider.
		var width := 1.80
		for i in range(6):
			var panel := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(width/6.0,0.34)
			panel.mesh = quad
			panel.material_override = _make_material(Color(0.84,0.12,0.10) if i%2==0 else Color(0.97,0.91,0.76))
			panel.position = Vector3(-width*0.5+(float(i)+0.5)*width/6.0,1.72,0.299)
			panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			model.add_child(panel)


func _create_coin() -> Node3D:
	var node := Node3D.new()

	var model := _instance_model(MODEL_COIN)
	if model != null:
		model.scale = Vector3(0.85, 0.85, 0.85)
		# Compatibility rendering has no reliable reflected environment for
		# highly metallic coins; use a shared warm shaded material set.
		RupeeCoin.apply(model)
		node.add_child(model)
	else:
		var loaded = load(String(FALLBACK_MODELS["coin"]))
		var mesh := loaded as Mesh
		if mesh != null:
			var fallback := MeshInstance3D.new()
			fallback.mesh = mesh
			fallback.scale = Vector3(0.55, 0.55, 0.55)
			fallback.material_override = _make_material(Color(1.0, 0.82, 0.18, 1.0))
			node.add_child(fallback)
		else:
			var coin := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.38
			cylinder.bottom_radius = 0.38
			cylinder.height = 0.12
			coin.mesh = cylinder
			coin.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			coin.material_override = _make_material(Color(1.0, 0.82, 0.18, 1.0))
			node.add_child(coin)

	return node

func _spawn_coin(lane: int,z: float,elevation: float=0.0,surface: String="ground",x_override: float=NAN)->void:
	var node:=_gameplay_pool.reserve("coin")
	if node==null:
		return
	node.position=Vector3(LANES[lane] if is_nan(x_override) else x_override,0.95+elevation,z)
	node.scale=Vector3.ONE
	node.rotation=Vector3.ZERO
	node.set_meta("pickup_elevation",elevation)
	node.set_meta("pickup_surface",surface)
	node.set_meta("coin_phase",float(_entity_id%7)*.83)
	var visual:=node.get_child(0) as Node3D
	if visual!=null:
		if not visual.has_meta("coin_base_rotation"):
			visual.set_meta("coin_base_rotation",visual.rotation)
			visual.set_meta("coin_base_position",visual.position)
		visual.rotation=visual.get_meta("coin_base_rotation")
		visual.position=visual.get_meta("coin_base_position")
	_gameplay_pool.commit(node)
	_coins.append({"id":_next_entity_id(),"node":node,"lane":lane,"previous_position":node.position-Vector3(0,0,_tick_displacement),"flying":false,"flight_time":0.0,"pop_left":0.0,"collected":false})

func _create_powerup(kind:String, carried:bool=false) -> Node3D:
	var node := Node3D.new()
	if kind=="magnet":
		node.add_child(PowerupArt.make("magnet","PolishedHorseshoeMagnet"))
		if not carried:
			node.add_child(PowerupArt.make("halo","MagnetPickupHalo"))
		return node

	# Same pooled gameplay entities; all visible power-up meshes authored
	# in this project. No new collisions or scoring logic.
	node.add_child(PowerupArt.make(kind,"OriginalPickup_"+kind))
	return node

func _spawn_powerup(lane:int,z:float,kind:String,elevation:float=0.0)->void:
	if kind == "gift":
		# Pending boxes + already collected + objects ahead must remain bounded.
		var projected := _gift_count + int(_progress_data["pending_boxes"].size())
		for item: Dictionary in _powerups:
			if item["kind"] == "gift":
				projected += 1
		if projected >= ProgressStore.MAX_BOXES:
			return
	var node:=_gameplay_pool.reserve("power_"+kind)
	if node==null:
		return
	node.position=Vector3(LANES[lane],1.2+elevation,z)
	node.rotation=Vector3.ZERO
	node.set_meta("pickup_elevation",elevation)
	_gameplay_pool.commit(node)
	_powerups.append({"id":_next_entity_id(),"node":node,"lane":lane,"kind":kind})

func _powerup_color(kind: String) -> Color:
	if kind == "shield":
		return Color(0.20, 0.85, 1.0, 1.0)
	if kind == "magnet":
		return Color(1.0, 0.35, 0.55, 1.0)
	if kind == "gift":
		return Color(0.04,0.75,0.63)
	return Color(0.95, 0.75, 0.15, 1.0)

func _relative_feet(node: Node3D, previous: bool, approach_ratio: float = 1.0) -> Vector3:
	var base: Vector3 = _previous_feet if previous else Vector3(_motor.x, _motor.y + _roof_floor, 0.0)
	return base - Vector3(node.position.x, float(node.get_meta("pickup_elevation",0.0)), node.position.z - (_tick_displacement*approach_ratio if previous else 0.0))

# At ticks 5–32 the measured low pose lies below the 1.145m beam.
# Swept contacts require both endpoints low; transition remains standing height.
static func _low_slide_pose(remaining: int) -> bool:
	return RunnerMotor.is_low_slide(remaining)

func _check_collisions() -> void:
	var events: Array[Dictionary] = []
	var height: float = SLIDE_HEIGHT if _low_slide_pose(_previous_slide_ticks) and _low_slide_pose(_motor.slide_ticks) else CHARACTER_HEIGHT
	for entry in _obstacles:
		var node := entry["node"] as Node3D
		if bool(entry["hit"]) or bool(entry["passed"]):
			continue
		var kind := String(entry["kind"])
		var detail:Dictionary={}
		var previous_z:=float(entry.get("previous_z",node.position.z-_tick_displacement*float(entry.get("approach_ratio",1.0))))
		# Longitudinal broadphase: retain both real sweep endpoints and
		# every support/ramp/bridge extent before invoking shape tests.
		var extent:=float(entry["half_length"])+0.31
		if kind=="ramp_coach":
			extent+=ArcadeCoach.RAMP_RUN
		if maxf(previous_z,node.position.z)<-extent:
			continue
		if minf(previous_z,node.position.z)>extent:
			if node.position.z>float(entry["half_length"])+0.29:
				events.append({"t":1.0,"rank":3,"id":entry["id"],"entry":entry})
			continue
		var p0:=_previous_feet-Vector3(node.position.x,0,previous_z)
		var p1:=_relative_feet(node,false)
		if kind=="ramp_coach" and p1.z>=ArcadeCoach.HALF and p1.z<=ArcadeCoach.HALF+ArcadeCoach.RAMP_RUN:
			var ramp_height:=ArcadeCoach.height_at(-p1.z,true)
			if ramp_height>0.30 and absf(p1.x)<ArcadeCoach.SUPPORT_HALF_WIDTH+0.31 and p1.y<ramp_height-0.10:
				# Existing side-entry guard. Separate laterally from the ramp
				# rather than teleporting the runner onto an elevated surface.
				detail=Contacts.ramp_side_contact(p0,p1,ArcadeCoach.SUPPORT_HALF_WIDTH+0.31,ArcadeCoach.HALF,ArcadeCoach.HALF+ArcadeCoach.RAMP_RUN,ArcadeCoach.height_at(-p0.z,true),ramp_height)
		if bool(entry.get("roof",false)):
			var surface := RoofCourse.height_at(p1.z)
			if surface > 0.30 and absf(p1.x) < 1.2 and p1.y < surface-0.10:
				detail=Contacts.ramp_side_contact(p0,p1,1.2,-RoofCourse.COURSE_HALF,RoofCourse.COURSE_HALF,RoofCourse.height_at(p0.z),surface)
			var cross_x := -node.position.x
			# Arcade deck underside is solid; ground alternate route remains open.
			detail=_earlier_contact(detail,Contacts.interval_contact(p0-Vector3(cross_x,0,0),p1-Vector3(cross_x,0,0),
				Vector3(-RoofCourse.BRIDGE_SPAN_HALF-.31,RoofCourse.BRIDGE_HEIGHT-RoofCourse.BRIDGE_THICKNESS-height,-RoofCourse.BRIDGE_HALF-.29),
				Vector3(RoofCourse.BRIDGE_SPAN_HALF+.31,RoofCourse.BRIDGE_HEIGHT-.08,RoofCourse.BRIDGE_HALF+.29)))
		for shape in HazardProfiles.volumes(kind):
			var offset := Vector3(float(shape["x"]), 0.0, 0.0)
			# The ramp's actual front face is flush with the climbing deck,
			# so that face has no extra capsule depth.
			var far_depth:=float(shape["depth"])+(0.0 if kind=="ramp_coach" else .29)
			var body_contact:=Contacts.interval_contact(p0-offset,p1-offset,
				Vector3(-float(shape["width"])-.31,float(shape["bottom"])-height,-float(shape["depth"])-.29),
				Vector3(float(shape["width"])+.31,float(shape["top"]),far_depth))
			if HazardProfiles.is_train(kind) and Contacts.train_side_entry(body_contact,p0-offset,p1-offset,float(shape["depth"])):
				body_contact["zone"]="train_side"
			detail=_earlier_contact(detail,body_contact)
		if not detail.is_empty():
			events.append({"t":float(detail["time"]),"rank":0,"id":entry["id"],"entry":entry,
				"normal":detail["normal"],"depth":detail["depth"],"zone":detail.get("zone","solid"),"generation":int(node.get_meta("pool_generation",-1))})
		elif node.position.z > float(entry["half_length"]) + 0.29:
			events.append({"t": 1.0, "rank": 3, "id": entry["id"], "entry": entry})
	for entry in _coins:
		if bool(entry.get("collected",false)):
			continue
		var node := entry["node"] as Node3D
		# The coin itself moves during magnetic attraction, so both actual
		# endpoints include its vertical and lateral displacement.
		var previous: Vector3 = entry.get("previous_position",node.position-Vector3(0,0,_tick_displacement))
		if maxf(previous.z,node.position.z)<-0.62 or minf(previous.z,node.position.z)>0.62:
			continue
		var p0 := _previous_feet + Vector3.UP*_previous_gear_lift - (previous-Vector3.UP*0.95)
		var p1 := Vector3(_motor.x,_motor.y+_roof_floor+_gear.lift,0.0) - (node.position-Vector3.UP*0.95)
		var time := Contacts.interval(p0,p1,Vector3(-0.65,-0.9,-0.62),Vector3(.65,1.28,.62))
		if time < INF:
			events.append({"t":time,"rank":1,"id":entry["id"],"entry":entry})
	for entry in _powerups:
		var node := entry["node"] as Node3D
		if maxf(node.position.z-_tick_displacement,node.position.z)<-0.76 or minf(node.position.z-_tick_displacement,node.position.z)>0.76:
			continue
		var previous_pickup_feet:=_relative_feet(node,true)+Vector3.UP*_previous_gear_lift
		var current_pickup_feet:=_relative_feet(node,false)+Vector3.UP*_gear.lift
		var time := Contacts.interval(previous_pickup_feet,current_pickup_feet,Vector3(-.78,-.8,-.76),Vector3(.78,1.55,.76))
		if time < INF:
			events.append({"t":time, "rank":2, "id":entry["id"], "entry":entry})
	if events.size()>1:
		events.sort_custom(func(a:Dictionary,b:Dictionary):
			if float(a["t"])!=float(b["t"]):
				return float(a["t"]) < float(b["t"])
			if int(a["rank"]) != int(b["rank"]):
				return int(a["rank"]) < int(b["rank"])
			return int(a["id"]) < int(b["id"]))
	for event in events:
		if not _running:
			break
		var e: Dictionary = event["entry"]
		match int(event["rank"]):
			0:
				if not bool(e["hit"]):
					var riding := _gear.mode==Skyrail.BOARD
					if _gear.deflect():
						e["hit"]=true
						if riding:
							_announce("HOVER DECK • IMPACT SAVED",1.2)
							_field_audio.feedback("powerup_expire")
							_haptic_feedback(40)
						continue
					if _is_train_side_scrape(event) and _stumble_recovery<=0.0:
						_resolve_side_scrape(event)
						break # remaining pickups/contacts sampled the discarded lateral trajectory
					e["hit"] = true
					_resolve_terminal_contact(event)
					_hit_obstacle()
			1:
				var index := _coins.find(e)
				if index >= 0:
					_collect_coin(index)
			2:
				var index := _powerups.find(e)
				if index >= 0:
					_apply_powerup(String(e["kind"]))
					_gameplay_pool.release(e["node"] as Node3D)
					_powerups.remove_at(index)
			3:
				if not bool(e["passed"]) and not bool(e["hit"]):
					e["passed"] = true
					if bool(e.get("tutorial",false)):
						if String(e["kind"])=="low":
							_capture_low_cleared = true
						elif String(e["kind"])=="high":
							_capture_high_cleared = true
					_score += 25.0
					var cleared:Node3D=e["node"]
					if String(e["kind"]) in ["low","high"] and absf(_motor.x-cleared.position.x)<0.50:
						if _field_audio.feedback("near_miss"): _story_voice.play_event("near_miss")

static func _earlier_contact(a:Dictionary,b:Dictionary)->Dictionary:
	if b.is_empty():
		return a
	if a.is_empty() or float(b["time"])<float(a["time"]):
		return b
	# Coincident front/bridge and side contacts must not receive a
	# side exemption; solids win ties conservatively.
	if is_equal_approx(float(b["time"]),float(a["time"])) and String(a.get("zone","solid"))=="train_side" and String(b.get("zone","solid"))!="train_side":
		return b
	return a

# Only the swept train side face receives the first-stumble exemption.
# The bridge underside, front/rear/corners and ordinary barriers remain solid.
func _is_train_side_scrape(event:Dictionary)->bool:
	return String(event.get("zone","solid"))=="train_side"

func _resolve_side_scrape(event:Dictionary)->void:
	var entry:Dictionary=event["entry"]
	var normal:Vector3=event["normal"]
	var t:=clampf(float(event["t"]),0.0,1.0)
	# Undo lateral overshoot only. Longitudinal world and pickups do not
	# rewind during this nonterminal hit, so the obstacle cannot teleport.
	_motor.x=lerpf(_previous_feet.x,_motor.x,t)+normal.x*0.012
	_motor.lane=clampi(int(entry["lane"])+int(signf(normal.x)),0,2)
	_motor.vx=0.0
	_lane=_motor.lane
	_player.position.x=_motor.x
	_player_body.rotation.z=0.0
	_roof_transfer.reset()
	_stumble_timer=0.35
	_stumble_recovery=STUMBLE_RECOVERY_SECONDS
	_gap=1.0
	_camera_shake=0.35
	_gesture.cancel_all()
	_motor.cancel_pending_input()
	_field_audio.action("impact",true)
	_story_voice.play_event("near_miss")
	_haptic_feedback(40)
	_announce("STUMBLE • KEEP CLEAR",1.0)
	if is_instance_valid(_stumble_vignette):
		_stumble_vignette.modulate.a=1.0

func _resolve_terminal_contact(event:Dictionary)->void:
	var t:=clampf(float(event["t"]),0.0,1.0)
	var entry:Dictionary=event["entry"]
	var hit_node:=entry["node"] as Node3D
	if not is_instance_valid(hit_node) or int(hit_node.get_meta("pool_generation",-1))!=int(event["generation"]):
		return
	var normal:Vector3=event["normal"]
	var depth:=float(event["depth"])
	var end_feet:=Vector3(_motor.x,_motor.y+_roof_floor,0.0)
	var feet:=_previous_feet.lerp(end_feet,t)+normal*(depth+0.01)
	# Terminal pose uses the same swept contact fraction for runner and
	# moving stock. No endpoint overshoot and no pass-through on game over.
	for obstacle in _obstacles:
		var node:=obstacle["node"] as Node3D
		var previous:=float(obstacle.get("previous_z",node.position.z-_tick_displacement*float(obstacle.get("approach_ratio",1.0))))
		node.position.z=lerpf(previous,node.position.z,t)
	for coin in _coins:
		if not bool(coin.get("collected",false)):
			var node:=coin["node"] as Node3D
			var previous:Vector3=coin.get("previous_position",node.position-Vector3(0,0,_tick_displacement))
			node.position=previous.lerp(node.position,t)
	for power in _powerups:
		var node:=power["node"] as Node3D
		node.position.z-=_tick_displacement*(1.0-t)
	if _physics_contact_tick:
		var rollback:=_tick_displacement*(1.0-t)
		_distance=maxf(0.0,_distance-rollback)
		_support_distance=_distance
		_score=maxf(0.0,_score-_tick_score_delta*(1.0-t))
		for segment in _track_segments:
			segment.position.z-=rollback
		_art_chunks.rebase(Vector3(0,0,-rollback))
	_motor.x=feet.x
	_motor.vx=0.0
	_motor.vy=0.0
	_support_solver.y=maxf(0.0,feet.y)
	_support_solver.vy=0.0
	_motor.y=maxf(0.0,_support_solver.y-_roof_floor)
	var lift:=lerpf(PLAYER_Y,0.018,smoothstep(0.0,0.30,_roof_floor))
	_player.position=Vector3(feet.x,_support_solver.y+lift,feet.z)
	# The stumble clip is in-place. Reset bank so the body doesn't lean
	# through the boundary after a sideways impact.
	_player_body.rotation.z=0.0
	_roof_transfer.reset()
	ContactShadow.update(_player_shadow,_player.position,maxf(0.128,_roof_floor+0.004),_motor.y)
	_last_contact_metal=true # current train / metal barriers / bridge stock
	_last_contact={"time":t,"normal":normal,"id":int(event["id"]),"generation":int(event["generation"]),"kind":String(entry["kind"]),"material":"metal","depth":depth,"feet":feet}
func _collect_coin(index: int) -> void:
	var entry: Dictionary = _coins[index]
	if bool(entry.get("collected",false)):
		return
	var node := entry["node"] as Node3D
	if node.get_meta("pickup_surface","ground")=="bridge":
		_bridge_coins+=1
	elif node.get_meta("pickup_surface","ground")=="roof":
		_roof_coins+=1
	_coin_count += 1
	_score+=_rules.coin()
	var unlocked := 0 if _rules.mode in ["endurance","quiet"] else _gear.coin()
	if unlocked!=0:
		_announce("PATANG JET • SWEEP THE TRACK" if unlocked==Skyrail.JET else "HOVER DECK • ONE SAVE",1.7)
		_field_audio.feedback("powerup_activate")
		_haptic_feedback(25)
	_score += 10.0 * float(_score_multiplier())
	_coin_pitch_streak = mini(8,_coin_pitch_streak+1)
	_coin_pitch_left = 0.30
	_field_audio.coin(1.0+float(_coin_pitch_streak-1)*0.035)
	if bool(entry.get("flying",false)):
		# Retain pooled node briefly, but remove it from pickup eligibility.
		entry["collected"]=true
		entry["pop_left"]=0.15
		node.position=Vector3(_motor.x,_motor.y+_roof_floor+0.95+_gear.lift,0)
		node.scale=Vector3.ONE*1.18
	else:
		_gameplay_pool.release(node)
		_coins.remove_at(index)

func _apply_powerup(kind: String) -> void:
	match kind:
		"shield":
			_boost_timer = maxf(_boost_timer,3.0)
			_announce("POWER-UP: SCORE BOOST", 1.6)
		"magnet":
			_magnet_duration = 10.0 + 2.0 * float(0 if _rules.fixed_course() else _progress_data.get("magnet_level",0))
			_magnet_timer = _magnet_duration
			_sync_magnet_visual()
			_announce("POWER-UP: COIN MAGNET", 1.6)
		"boost":
			_boost_timer = maxf(_boost_timer,5.0)
			_announce("POWER-UP: SPRINT BOOST", 1.6)
		"gift":
			if _gift_count + int(_progress_data["pending_boxes"].size()) >= ProgressStore.MAX_BOXES:
				return
			_gift_count += 1
			_announce("MYSTERY GIFT • OPEN AFTER RUN", 1.6)
		_:
			return
	_score += 10.0 * float(_score_multiplier())
	_rules.powers+=1
	_field_audio.feedback("magnet_activate" if kind=="magnet" else "powerup_activate")
	_story_voice.play_event("powerup")
	_haptic_feedback(25)

func _sync_magnet_visual() -> void:
	if not is_instance_valid(_magnet_visual):
		return
	_magnet_visual.visible=_magnet_timer>0.0
	if _magnet_visual.visible and is_instance_valid(_player_body):
		_magnet_visual.position=_player_body.transform*Vector3(0.46,1.10,-0.25)

func _update_coin_motion(delta: float) -> void:
	var target := Vector3(_motor.x,_motor.y+_roof_floor+0.95+_gear.lift,0.0)
	var scroll := _speed*delta
	var attraction := 1.0-exp(-12.0*delta)
	for i in range(_coins.size()-1,-1,-1):
		var entry: Dictionary = _coins[i]
		var node := entry["node"] as Node3D
		entry["previous_position"]=node.position
		if bool(entry.get("collected",false)):
			entry["pop_left"]=float(entry["pop_left"])-delta
			if float(entry["pop_left"])<=0.0:
				_gameplay_pool.release(node)
				_coins.remove_at(i)
			else:
				node.position=target
				node.scale=Vector3.ONE*(1.18*float(entry["pop_left"])/0.15)
			continue
		node.position.z+=scroll
		# The sky route still collects track coin trails from the same horizontal
		# radius; use true 3-D distance for the ordinary magnet power-up.
		var coin_delta:=target-node.position
		var jet_reach:=_gear.mode==Skyrail.JET and Vector2(coin_delta.x,coin_delta.z).length_squared()<=196.0
		if jet_reach or (_magnet_timer>0.0 and coin_delta.length_squared()<=196.0):
			entry["flying"]=true
		if bool(entry.get("flying",false)):
			entry["flight_time"]=float(entry["flight_time"])+delta
			# Cancel the base +Z scrolling bias in this exponential response.
			# Without this compensation the coin asymptotically stalls behind
			# the moving player at top speed, never contacting the pickup.
			var compensated:=target-Vector3(0,0,scroll*(1.0-attraction)/maxf(attraction,0.0001))
			node.position=node.position.lerp(compensated,attraction)
			node.scale=Vector3.ONE*lerpf(1.0,1.18,minf(float(entry["flight_time"])*3.0,1.0))
			if float(entry["flight_time"])>2.0:
				entry["flying"]=false
				entry["flight_time"]=0.0
		var visual:=node.get_child(0) as Node3D
		if visual!=null:
			var base_r:Vector3=visual.get_meta("coin_base_rotation",Vector3.ZERO)
			var base_p:Vector3=visual.get_meta("coin_base_position",Vector3.ZERO)
			var phase:=_distance*.19+float(node.get_meta("coin_phase",0.0))
			visual.rotation=base_r+Vector3(deg_to_rad(8.0)*cos(phase),deg_to_rad(38.0)*sin(phase),0)
			visual.position=base_p+Vector3(0,.035*sin(phase*.7),0)
		if node.position.z>18.0 and not bool(entry.get("flying",false)):
			_gameplay_pool.release(node)
			_coins.remove_at(i)

func _hit_obstacle() -> void:
	# First genuine swept harmful contact wins over pickups. Legacy shield
	# identifiers are retained but cannot absorb an impact.
	_begin_caught()

func _update_hud() -> void:
	_chapter_label.text = "CHAPTER %02d • %s" % [_chapter, String(_chapter_entry(_chapter)["title"])]
	_score_label.text = "SCORE %d" % int(_score)
	_gap_label.text = "CHASE %.1f m" % max(0.0, _gap)
	_gap_bar.value = clampf(_gap, 0.0, _gap_bar.max_value)
	_coin_label.text = str(_coin_count)
	_distance_label.text = "DISTANCE %d m" % int(_distance)

	var parts: Array[String] = []
	if _magnet_timer > 0.0:
		parts.append("MAGNET %.0fs" % _magnet_timer)
	if _boost_timer > 0.0:
		parts.append("BOOST %.0fs" % _boost_timer)
	var power_text := ""
	for part in parts:
		if power_text != "":
			power_text += " + "
		power_text += part
	if power_text == "":
		power_text = "none"
	_power_label.text = power_text.to_upper()
	_power_label.get_parent().visible = not parts.is_empty()
	_ui_flow.sync()

func _voices_enabled()->bool:
	return presentation_audio_enabled and bool(_progress_data.get("voices",_progress_data.get("effects",true))) and int(_progress_data.get("voice_volume",100))>0

func _effects_enabled() -> bool:
	return presentation_audio_enabled and bool(_progress_data["effects"]) and int(_progress_data.get("effects_volume",100))>0

func _on_story_cue_started(id: String, audio_playing: bool) -> void:
	if _capture_original_audio:
		if audio_playing:
			_capture_voice_events.append(id)
		print("CAPTURE_VOICE id=", id, " audio=", audio_playing, " distance=", _distance)

func _check_train_warning(entry: Dictionary) -> void:
	if not HazardProfiles.is_train(String(entry["kind"])) or bool(entry.get("warned",false)):
		return
	var train := entry["node"] as Node3D
	var nose := train.position.z + float(entry["half_length"])
	if nose < -40.0 or nose > 2.0:
		return
	entry["warned"] = true
	_story_voice.play_event("incoming_train")
	# Only oncoming/moving stock has a real horn and wheel sound. Stationary
	# coaches remain quiet, and adjacent trains share a bounded onset budget.
	var moving:=float(entry.get("move_speed",0.0))>0.0 or float(entry.get("approach_ratio",1.0))>1.0
	if not moving or not _effects_enabled() or not is_instance_valid(_audio) or not _audio.admit_train_sound():
		return

	var horn:=train.get_node("ApproachWarningHorn") as AudioStreamPlayer3D
	horn.position=Vector3(0,1.6,float(entry["half_length"]))
	entry["horn_node"]=horn
	horn.play()
	if is_instance_valid(_audio): _audio.request_duck(2.4)
	if float(entry.get("move_speed",0.0))>0.0 or float(entry.get("approach_ratio",1.0))>1.0:
		var wheels:=train.get_node("RecordedRollingTrain") as AudioStreamPlayer3D
		entry["wheel_node"]=wheels
		wheels.play()
		_capture_wheel_audio+=1

func _stop_train_horns() -> void:
	for entry in _obstacles:
		for key in ["horn_node","wheel_node"]:
			var sound = entry.get(key)
			if is_instance_valid(sound):
				sound.stop()

func _update_night_ambience(delta: float) -> void:
	if not is_instance_valid(_night_ambience):
		return
	var active := _running and ((_chapter - 1) % CHAPTERS.size() == 3) and _effects_enabled()
	if active and not _night_ambience.playing:
		_night_ambience.volume_db = -50.0
		_night_ambience.play()
	if _night_ambience.playing:
		_night_ambience.volume_db = move_toward(_night_ambience.volume_db,-18.0 if active else -50.0,delta*20.0)
		if not active and _night_ambience.volume_db <= -49.9:
			_night_ambience.stop()

func _sync_music() -> void:
	if not is_instance_valid(_audio):
		return
	_audio.set_lifecycle(_paused,_app_backgrounded)

func _release_art_caches()->void:
	SkinCatalog.clear_cache()
	CharacterFinish.clear_cache()
	RailFinish.clear_cache()
	Surfaces.clear_cache()
	AlignedTrack.clear_cache()
	SignalArt.clear_cache()
	TrainGrounding.clear_cache()
	StationDetail.clear_cache()
	RupeeCoin.clear_cache()
	PowerupArt.clear_cache()
	preload("res://scripts/world/trim_atlas.gd").clear_cache()

func _exit_tree() -> void:
	_release_art_caches()
	if is_instance_valid(_audio): _audio.shutdown()
	if is_instance_valid(_music):
		_music.stop()
		_music.stream = null
