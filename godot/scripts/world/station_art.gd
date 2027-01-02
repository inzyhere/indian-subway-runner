extends RefCounted

const HINDI_FONT = preload("res://assets/fonts/NotoSansDevanagari-Bold.ttf")
const TEA_MODEL := "res://assets/models/mint/indian-tea-stall-mobile.glb"
const PLATFORM_Y := 0.52
const TEA_SCALE := 1.28
# The game-ready source is centred vertically, with foot plane at -0.9581.
const TEA_FOOT_Y := -0.95810181

static func replace_tea_counter(props: Node3D) -> bool:
	var packed := load(TEA_MODEL) as PackedScene
	if packed == null:
		push_error("Required tea-stall art unavailable")
		return false
	var stall := packed.instantiate() as Node3D
	stall.name = "TexturedChaiStall"
	stall.scale = Vector3.ONE * TEA_SCALE
	stall.rotation_degrees.y = -90.0
	stall.position = Vector3(6.35, PLATFORM_Y - TEA_FOOT_Y * TEA_SCALE, -5.0)
	for item in props.find_children("*", "MeshInstance3D", true, false):
		var n := String(item.name)
		if n.begins_with("Chai") or n.begins_with("StallPost") or n.begins_with("Tea"):
			item.get_parent().remove_child(item)
			item.free()
	props.add_child(stall)
	return true

# Morning station, subdued night-yard, and a warm evening bridge palette.
static func apply_light(env: Environment, sky_mat: ProceduralSkyMaterial, sun: DirectionalLight3D, chapter_index: int) -> void:
	var top := Color(0.12, 0.47, 0.73)
	var horizon := Color(0.70, 0.83, 0.89)
	var ground := Color(0.45, 0.46, 0.38)
	var ambient := Color(0.77, 0.85, 0.98)
	var sun_color := Color(1.0, 0.91, 0.77)
	var energy := 1.16
	var ambient_energy := 0.64
	if chapter_index == 3:
		top = Color(0.09, 0.16, 0.29)
		horizon = Color(0.34, 0.43, 0.56)
		ground = Color(0.22, 0.27, 0.36)
		ambient = Color(0.60, 0.72, 0.95)
		sun_color = Color(0.70, 0.80, 1.0)
		energy = 0.35
		ambient_energy = 0.55
	elif chapter_index == 4:
		top = Color(0.38, 0.47, 0.66)
		horizon = Color(0.98, 0.72, 0.52)
		ground = Color(0.57, 0.48, 0.42)
		ambient = Color(0.84, 0.77, 0.72)
		sun_color = Color(1.0, 0.71, 0.45)
		energy = 0.68
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = horizon
	sky_mat.ground_bottom_color = ground
	sky_mat.ground_horizon_color = horizon
	env.background_color = horizon
	env.fog_light_color = horizon
	env.fog_density = 0.00065 if chapter_index < 3 else 0.0012
	env.fog_sun_scatter = 0.03
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.06
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.16
	env.adjustment_contrast = 1.06
	env.ambient_light_color = ambient
	env.ambient_light_energy = ambient_energy
	sun.light_color = sun_color
	sun.light_energy = energy

# Paint readable bilingual boards onto the existing platform art. The fictional
# station name is authored here rather than exposing a random texture label.
static func label_platform(platform: Node3D) -> void:
	for side in [-1.0, 1.0]:
		var suffix := "-1" if side < 0.0 else "+1"
		var board := platform.find_child("Sign" + suffix,true,false) as MeshInstance3D
		if board == null:
			continue
		var yellow := StandardMaterial3D.new()
		yellow.albedo_color = Color(0.94,0.73,0.13)
		yellow.roughness = 0.87
		board.material_override = yellow
		var face_x: float = float(side) * 4.888
		var rotation: float = -float(side) * PI / 2.0
		_board_label(platform, "चाय चौक", Vector3(face_x,2.42,-2.0), rotation, 82, 0.0024, true)
		_board_label(platform, "CHAI CHOWK", Vector3(face_x,2.14,-2.0), rotation, 68, 0.0024, false)

static func _board_label(parent: Node3D, caption: String, position: Vector3, yaw: float, size: int, pixels: float, hindi: bool) -> void:
	var label := Label3D.new()
	label.name = "StationHindiLabel" if hindi else "StationEnglishLabel"
	label.text = caption
	label.set_meta("station_hindi",hindi)
	if hindi:
		label.font = HINDI_FONT
	label.font_size = size
	label.pixel_size = pixels
	label.modulate = Color(0.055,0.045,0.025)
	label.outline_size = 0
	label.shaded = false
	label.position = position
	label.rotation.y = yaw
	parent.add_child(label)
