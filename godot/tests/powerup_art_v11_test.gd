extends SceneTree
const Art=preload("res://scripts/world/powerup_art.gd")
const Gear=preload("res://scripts/player/skyrail.gd")
const Lighting=preload("res://scripts/world/mobile_lighting.gd")
const StationArt=preload("res://scripts/world/station_art.gd")
var checks:=0
func _initialize()->void:
	call_deferred("_run")

func check(value:bool,label:String)->void:
	assert(value,label)
	checks+=1

func triangles(mesh:Mesh)->int:
	var count:=0
	for i in range(mesh.get_surface_count()):
		var arrays:=mesh.surface_get_arrays(i)
		var indices=arrays[Mesh.ARRAY_INDEX]
		count+=int(indices.size()/3) if indices!=null and not indices.is_empty() else int(arrays[Mesh.ARRAY_VERTEX].size()/3)
		var normal:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		check(not normal.is_empty(),"smooth finite normals")
		for n in normal:
			check(n.is_finite() and n.length()>.90,"valid surface normal")
		var material:=mesh.surface_get_material(i) as StandardMaterial3D
		check(material!=null and material.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED,"bounded opaque PBR")
	return count

func _run()->void:
	var budgets:Dictionary={"magnet":750,"halo":220,"board":750,"jet":950,"exhaust":180}
	for kind in budgets:
		var mesh:=Art.mesh_for(kind)
		var n:=triangles(mesh)
		check(n>0 and n<=budgets[kind],kind+" triangle budget "+str(n))
		check(Art.mesh_for(kind)==mesh,"shared prewarmed geometry")
		check(mesh.get_surface_count()<=5,"bounded draw calls per item")
		print("POWERUP_ART ",kind," triangles=",n," surfaces=",mesh.get_surface_count())
	var magnet:=Art.make("magnet","Magnet")
	check(magnet.mesh.get_aabb().size.x>.8,"readable 3D U silhouette")
	check(magnet.mesh.get_aabb().size.z>.20,"thick metal poles, not flat card")
	check(magnet.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no new shadow-casting props")
	var actor:=Node3D.new()
	root.add_child(actor)
	var gear:=Gear.new()
	gear.mount(actor)
	check(gear.board.get_node("RoundedMonsoonDeck").mesh==Art.mesh_for("board"),"actual gear mount uses cached board")
	check(gear.jet.get_node("PatangTwinCanisters").mesh==Art.mesh_for("jet"),"actual gear mount uses cached jet")
	check(gear.exhaust.get_node("TaperedJetFlames").mesh==Art.mesh_for("exhaust"),"opaque exhaust mesh")
	var sun:=DirectionalLight3D.new()
	var env:=WorldEnvironment.new()
	var probe:=ReflectionProbe.new()
	Lighting.apply(sun,env,probe)
	check(env.environment.adjustment_saturation>=1.1 and env.environment.ambient_light_energy>=.64,"clean daylight, cooler diffuse fill")
	check(env.environment.fog_density<.0008 and env.environment.fog_aerial_perspective<.1,"clear near-field contrast")
	check(sun.directional_shadow_max_distance==40 and sun.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,"unchanged mobile shadow budget")
	var fallback:=Environment.new()
	var sky:=ProceduralSkyMaterial.new()
	StationArt.apply_light(fallback,sky,sun,0)
	check(fallback.ambient_light_energy>=.6 and fallback.adjustment_saturation>=1.1,"Compatibility daylight grade")
	StationArt.apply_light(fallback,sky,sun,3)
	check(sun.light_energy<.5,"night still distinct")
	magnet.free()
	actor.free()
	sun.free()
	probe.free()
	env.free()
	Art.clear_cache()
	print("POWERUP_ART_V11 checks=",checks," failures=0")
	quit()
