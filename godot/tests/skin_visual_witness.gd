extends SceneTree
## Real imported catalogue render, not mockups. Use a displayed renderer.
const Catalog=preload("res://scripts/world/skin_catalog.gd")
const Finish=preload("res://scripts/world/character_finish.gd")
const Skins=preload("res://scripts/world/skin_manager.gd")
var characters:Array[Node3D]=[]
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	if DisplayServer.get_name()=="headless":
		printerr("A visible renderer is required")
		quit(1)
		return
	var destination:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-skins="):
			destination=arg.trim_prefix("--capture-skins=")
	if destination.is_empty():
		quit(1)
		return
	root.content_scale_size=Vector2i(1200,650)
	root.size=Vector2i(1200,650)
	var world:=Node3D.new()
	root.add_child(world)
	var environment:=WorldEnvironment.new()
	environment.environment=Environment.new()
	environment.environment.background_mode=Environment.BG_COLOR
	environment.environment.background_color=Color("#314756")
	environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color=Color("#d7e8ec")
	environment.environment.ambient_light_energy=.8
	world.add_child(environment)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-43,-20,0)
	sun.light_energy=1.1
	world.add_child(sun)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(16,148,0)
	fill.light_energy=.45
	world.add_child(fill)
	var plane:=MeshInstance3D.new()
	var floor_mesh:=PlaneMesh.new()
	floor_mesh.size=Vector2(32,32)
	plane.mesh=floor_mesh
	var floor_mat:=StandardMaterial3D.new()
	floor_mat.albedo_color=Color("#213049")
	floor_mat.roughness=.9
	plane.material_override=floor_mat
	world.add_child(plane)
	var camera:=Camera3D.new()
	camera.position=Vector3(0,1.3,6)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.85
	world.add_child(camera)
	camera.look_at(Vector3(0,.90,0))
	camera.current=true
	var index:=0
	for id in Catalog.LEGACY_IDS:
		var model:=Catalog.model(id).instantiate() as Node3D
		world.add_child(model)
		model.position.x=(-1.9+1.27*index)
		Finish.apply_outfit(model,id)
		characters.append(model)
		var anim:=Skins.animator(model)
		anim.play(&"idle");anim.pause();anim.seek(.05,true)
		index+=1
	var layer:=CanvasLayer.new();root.add_child(layer)
	for i in range(4):
		var label:=Label.new()
		label.position=Vector2(12+300*i,592)
		label.size=Vector2(270,48)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.text=String(Catalog.rows()[i]["name"])
		label.add_theme_font_size_override("font_size",25)
		layer.add_child(label)
	for frame in range(9):
		await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	var code:=img.save_png(destination.path_join("skins-front.png"))
	if code!=OK:
		quit(1)
		return
	for actor in characters:
		actor.rotation.y=PI
		var anim:=Skins.animator(actor)
		anim.play(&"run");anim.pause();anim.seek(.15,true)
	for frame in range(9):
		await RenderingServer.frame_post_draw
	code=root.get_texture().get_image().save_png(destination.path_join("skins-running-back.png"))
	print("SKIN_VISUAL_WITNESS code=",code," renderer=",RenderingServer.get_current_rendering_method())
	world.queue_free();layer.queue_free()
	await process_frame
	await RenderingServer.frame_post_draw
	quit(0 if code==OK else 1)
