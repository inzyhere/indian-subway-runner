extends RefCounted
## Mobile projection on real ground/roofs eliminates translucent plane spill
## over coach edges. Compatibility keeps the original one-plane fallback.
const Projected = preload("res://scripts/world/projected_contact.gd")

static func create(label: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if Projected.supported():
		# Keep the MeshInstance root for existing runner/pursuer bindings.
		# No mesh is rendered: only the projected child reaches the receiver.
		node.add_child(Projected.make("ProjectedSupport",Projected.PLAYER_SIZE,true,.64))
		return node
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.48,1.22)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float strength : hint_range(0.0, 1.0) = 0.62;
void fragment() {
	vec2 d = (UV - vec2(0.5))*2.0;
	float radial = length(d);
	ALBEDO = vec3(0.035,0.039,0.052);
	ALPHA = (1.0-smoothstep(0.12,1.0,radial))*strength;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	node.mesh = plane
	node.material_override = material
	return node

static func update(node: MeshInstance3D, feet: Vector3, support_y: float, airborne_height: float) -> void:
	var elevation := maxf(0.0,airborne_height)
	var spread := 1.0+minf(elevation,2.5)*0.19
	var strength := 0.64/(1.0+0.75*elevation)
	node.position = Vector3(feet.x,support_y+0.014,feet.z)
	var decal:=node.get_node_or_null("ProjectedSupport") as Decal
	if decal!=null:
		decal.size=Vector3(Projected.PLAYER_SIZE.x*spread,Projected.PLAYER_SIZE.y,Projected.PLAYER_SIZE.z*spread)
		decal.modulate=Color(1,1,1,strength)
	else:
		node.scale = Vector3(spread,1.0,spread)
		(node.material_override as ShaderMaterial).set_shader_parameter("strength",strength)
