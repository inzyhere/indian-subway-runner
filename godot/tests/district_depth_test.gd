extends SceneTree
const Art = preload("res://scripts/world/modular_art_chunks.gd")
const Territory = preload("res://scripts/world/indian_territory.gd")
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var art:=Art.new()
	root.add_child(art)
	var territory:=Territory.new()
	art.configure(territory)
	assert(art.capacity()==21)
	var station_labels:Array[String]=[]
	var road_labels:Array[String]=[]
	for n in art._all:
		var kind:String=n.get_meta("kind")
		var static_geo:=n.get_node("StaticGeometry") as Node3D
		var clutter:=n.get_node("Clutter_MultiMesh") as Node3D
		assert(n.find_children("*","CollisionObject3D",true,false).is_empty())
		assert(n.get_node("ExitAnchor").position.z==-20.0)
		if kind in ["station","road_overpass"]:
			var label:=static_geo.get_node("BilingualSign") as Label3D
			if kind=="station":
				station_labels.append(label.text)
				assert(is_equal_approx(static_geo.position.y,Art.PLATFORM_Y) and is_equal_approx(clutter.position.y,Art.PLATFORM_Y))
			else:
				road_labels.append(label.text)
				assert(static_geo.position.y==0 and clutter.position.y==0)
			var display:=clutter.get_node("DistrictDisplay") as MultiMeshInstance3D
			assert(display.multimesh.instance_count in [2,3])
			var flowers:=clutter.get_node("ImportedMarigold") as MultiMeshInstance3D
			assert(flowers.multimesh.mesh!=null and flowers.multimesh.instance_count==(5 if label.text.contains("FLOWERS") else 2))
			assert((clutter.get_node("ImportedChairs") as MultiMeshInstance3D).multimesh.mesh!=null)
		if kind=="jungle":
			assert(clutter.has_node("ForestRockShoulder"))
			assert(not clutter.has_node("RuralFlowers"))
		if kind=="farmland":
			assert(clutter.has_node("RuralFlowers"))
		if kind=="connector":
			assert(clutter.has_node("WeatheredSeamVerge"))
	assert(station_labels.size()==3 and road_labels.size()==3)
	assert(station_labels.has("चाय • CHAI") and station_labels.has("नाश्ता • SNACKS") and station_labels.has("फूल • FLOWERS"))
	assert(road_labels==station_labels)
	art.queue_free()
	await process_frame
	print("DISTRICT_DEPTH_TEST_PASS 21 prewarmed modules, grounded station platform art, 3 district storefronts")
	quit()
