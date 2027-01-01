extends RefCounted
## Call in the loading scene once. Pass the existing scene nodes.
static func apply(sun: DirectionalLight3D, world: WorldEnvironment, probe: ReflectionProbe) -> void:
	sun.rotation_degrees = Vector3(-39, -48, 0)
	sun.light_energy = 1.35
	sun.light_color = Color(1.0, 0.90, 0.78)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 40.0
	sun.directional_shadow_split_1 = 0.22
	sun.directional_shadow_blend_splits = false
	sun.directional_shadow_fade_start = 0.82
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.0
	sun.shadow_blur = 1.0
	sun.light_angular_distance = 0.0
	var sky_mat := PhysicalSkyMaterial.new()
	sky_mat.rayleigh_coefficient = 2.0
	sky_mat.mie_coefficient = 0.006
	sky_mat.turbidity = 2.25
	sky_mat.energy_multiplier = 1.0
	sky_mat.ground_color = Color(0.26, 0.21, 0.16)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# Explicit diffuse sky fill: the software Vulkan witness showed the
	# near coach faces collapsing to black with sky-only ambient irradiance.
	# Retain per-pixel sun/contact shadows and separate sky reflections.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution = 0.29
	env.ambient_light_color = Color(0.78,0.82,0.89)
	env.ambient_light_energy = 0.52
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.94
	env.tonemap_white = 1.8
	env.fog_enabled = true
	env.fog_density = 0.00075
	env.fog_light_color = Color(0.58,0.63,0.68)
	env.fog_sun_scatter = 0.02
	env.fog_aerial_perspective = 0.06
	env.fog_sky_affect = 0.0
	env.volumetric_fog_enabled = false
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.09
	env.adjustment_saturation = 1.04
	world.environment = env
	if probe != null:
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.size = Vector3(18, 10, 35)
		probe.max_distance = 35.0
		probe.box_projection = false
		probe.enable_shadows = false
		probe.intensity = 0.75
		probe.blend_distance = 3.0
		probe.cull_mask = 4 # layer 3: fixed low-cost reflection proxies only
		probe.reflection_mask = 2 # layer 2: reflective trains and rail surfaces
