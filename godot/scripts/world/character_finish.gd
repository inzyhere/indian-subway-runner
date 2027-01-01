extends RefCounted
## Actual authored skin, cloth and alpha-scissored hair from shared role PBR atlas.
## Preserve distinct skin and jacket shading; outfit changes use cached tints.
const PBR=preload("res://scripts/world/pbr_material.gd")
const ROOT="res://assets/textures/characters/"
static var _cache:Dictionary={}
static func apply(actor:Node3D,role:String="tc")->void:
	apply_outfit(actor,"classic",role)
static func _material(role:String,slot:String,outfit:String,garment:String="")->StandardMaterial3D:
	var key:=role+":"+slot+":"+(garment if not garment.is_empty() else (outfit if slot=="cloth" else "base"))
	if _cache.has(key):
		return _cache[key]
	var texture_role:=("skin_"+garment) if not garment.is_empty() else role
	var normal_strength:=0.50
	match slot:
		"eye": normal_strength=0.16
		"cloth": normal_strength=0.72
		"skin": normal_strength=0.46
		"shoe": normal_strength=0.65
		"hair": normal_strength=0.50
	var m:=PBR.create(load(ROOT+texture_role+"_base.webp") as Texture2D,load(ROOT+texture_role+"_orm.webp") as Texture2D,load(ROOT+texture_role+"_normal.webp") as Texture2D,Vector3.ONE,normal_strength)
	m.resource_name="ActorPBR_"+role+"_"+slot
	m.vertex_color_use_as_albedo=true
	m.texture_repeat=false
	# Avoid a polished wax appearance without costly subsurface scattering.
	# Dielectrics stay nonmetallic; ORM blue remains 0. A wet eye
	# needs a controlled highlight, unlike diffuse skin, fabric, rubber.
	match slot:
		"eye": m.metallic_specular=0.48
		"skin": m.metallic_specular=0.25
		"cloth": m.metallic_specular=0.16
		"shoe": m.metallic_specular=0.21
		"hair": m.metallic_specular=0.31
	if slot=="hair":
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold=0.44
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if role=="hero" and slot=="cloth" and garment.is_empty():
		var shades:Dictionary={"metro":Color(.60,.83,1.0),"monsoon":Color(.65,1.0,.67),"sunset":Color(1.0,.88,.47)}
		m.albedo_color=shades.get(outfit,Color.WHITE)
	_cache[key]=m
	return m
static func apply_outfit(actor:Node3D,outfit:String,role:String="hero")->void:
	if role=="hero" and outfit in ["aarav","meera","anaya","kabir","kavya"]:
		role=outfit
	elif outfit=="rohan":
		role="tc"
	for item in actor.find_children("*","MeshInstance3D",true,false):
		var mesh:=item as MeshInstance3D
		if mesh.mesh==null:
			continue
		for surface in range(mesh.mesh.get_surface_count()):
			var original:=mesh.mesh.surface_get_material(surface)
			if original==null:
				continue
			var label:=original.resource_name.to_lower()
			var slot:=""
			if "actoreye" in label: slot="eye"
			elif "actorshoe" in label: slot="shoe"
			elif "actorskin" in label: slot="skin"
			elif "actorcloth" in label: slot="cloth"
			elif "actorhair" in label: slot="hair"
			if slot=="":
				push_warning("Missing authored actor material slot: "+label)
				continue
			var garment:=""
			if role=="hero" and slot=="cloth":
				for id in ["metro","monsoon","sunset"]:
					if ("actorcloth_"+id) in label:
						garment=id
			mesh.set_surface_override_material(surface,_material(role,slot,outfit,garment))
			if slot=="hair":
				mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func clear_cache()->void:
	_cache.clear()
