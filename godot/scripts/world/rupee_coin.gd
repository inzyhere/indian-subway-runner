extends RefCounted
## Fictional collectible token inspired by Indian rupees. Not money,
## not a replica of any minted coin; no denomination or national emblem.
const FONT = preload("res://assets/fonts/NotoSansDevanagari-Bold.ttf")
static var _silver: StandardMaterial3D
static var _gold: StandardMaterial3D
static var _ink: StandardMaterial3D
static var _disc: CylinderMesh
static var _symbol: TextMesh

static func _prepare() -> void:
	if _symbol != null:
		return
	_gold = StandardMaterial3D.new()
	_gold.albedo_color = Color(1.0,0.68,0.13)
	_gold.metallic=0.25
	_gold.roughness=0.42
	_gold.emission_enabled=true
	_gold.emission=Color(0.55,0.28,0.025)
	_gold.emission_energy_multiplier=0.06
	_silver = StandardMaterial3D.new()
	_silver.albedo_color=Color(0.91,0.94,0.88)
	_silver.metallic=0.15
	_silver.roughness=0.43
	_ink = StandardMaterial3D.new()
	_ink.albedo_color=Color(0.25,0.14,0.055)
	_ink.roughness=0.64
	_disc=CylinderMesh.new()
	_disc.top_radius=0.31
	_disc.bottom_radius=0.31
	_disc.height=0.024
	_disc.radial_segments=40
	_symbol=TextMesh.new()
	_symbol.font=FONT
	_symbol.text="₹"
	_symbol.font_size=48
	_symbol.pixel_size=0.014
	_symbol.depth=0.012
	_symbol.curve_step=0.5

static func apply(model: Node3D) -> void:
	_prepare()
	for child in model.find_children("*","MeshInstance3D",true,false):
		var m:=child as MeshInstance3D
		if String(m.name).begins_with("Rupee"):
			m.hide()
		else:
			m.material_override=_gold
	for side in [-1.0,1.0]:
		var face:=MeshInstance3D.new()
		face.name="INR_SilverFaceBack" if side<0.0 else "INR_SilverFaceFront"
		face.mesh=_disc
		face.rotation.x=PI/2.0
		face.position.z=side*0.061
		face.material_override=_silver
		face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(face)
		var glyph:=MeshInstance3D.new()
		glyph.name="RupeeGlyphBack" if side<0.0 else "RupeeGlyphFront"
		glyph.mesh=_symbol
		var aabb:=_symbol.get_aabb()
		var size:=0.50/maxf(aabb.size.x,aabb.size.y)
		glyph.scale=Vector3(size,size,1.0)
		glyph.rotation.y=PI if side<0.0 else 0.0
		var center:=aabb.get_center()
		glyph.position=Vector3(-center.x*size*(1.0 if side>0.0 else -1.0),-center.y*size,side*0.084)
		glyph.material_override=_ink
		glyph.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(glyph)


# Release script-owned references when the scene exits; scene meshes keep their own references.
static func clear_cache()->void:
	_silver=null
	_gold=null
	_ink=null
	_disc=null
	_symbol=null
