extends SceneTree
var failures:=0
func _initialize()->void:
	call_deferred("run")
func require(ok: bool,detail: String)->void:
	if not ok:
		failures+=1
		printerr("FAIL: ",detail)
func run()->void:
	var game: Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game._begin_chase(42)
	game._spawn_coin(1,-1.0)
	game._spawn_coin(1,-2.0,3.36)
	var a:=game._coins[-2]["node"] as Node3D
	var b:=game._coins[-1]["node"] as Node3D
	var front:=a.find_child("RupeeGlyphFront",true,false) as MeshInstance3D
	var back:=a.find_child("RupeeGlyphBack",true,false) as MeshInstance3D
	var other:=b.find_child("RupeeGlyphFront",true,false) as MeshInstance3D
	require(front!=null and back!=null and other!=null,"real pickup has both visible INR glyph faces")
	if front!=null and back!=null and other!=null:
		var text_mesh:=front.mesh as TextMesh
		require(text_mesh!=null and text_mesh.text=="₹" and text_mesh.get_aabb().size.y>0.01,"actual rupee glyph geometry")
		require(front.mesh==back.mesh and front.mesh==other.mesh,"shared efficient text mesh")
		require(absf(back.rotation.y-PI)<0.01,"reverse face correctly oriented")
	require(absf(float(b.get_meta("pickup_elevation"))-3.36)<0.001,"existing elevated coin pickup unchanged")
	game.queue_free()
	await process_frame
	print("rupee_coin_test failures=",failures)
	quit(0 if failures==0 else 1)
