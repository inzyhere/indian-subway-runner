extends SceneTree
const Cutaway = preload("res://scripts/world/decorative_overpass_visibility.gd")
const Territory = preload("res://scripts/world/indian_territory.gd")
const Detail = preload("res://scripts/world/station_detail.gd")
const RoofCourse = preload("res://scripts/world/roof_course.gd")
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var scene := Node3D.new()
	root.add_child(scene)
	var territory := Territory.new()
	territory.build(scene,0)
	Detail.build(scene,1)
	RoofCourse.build_bridge(scene,0.0)
	var nodes := get_nodes_in_group(Cutaway.GROUP)
	assert(nodes.size()==2)
	var drive := scene.get_node("IndianTerritory/ConcreteRoadOverbridgeDeck")
	var drive_sides := scene.get_node("IndianTerritory/ConcreteRoadOverbridge")
	var station := scene.get_node("RailwayDetail/IndianFootbridgeDeck")
	var station_sides := scene.get_node("RailwayDetail/IndianFootbridge")
	var playable := scene.get_node("ArcadeBridge")
	assert(not playable.is_in_group(Cutaway.GROUP))
	# Ground camera cannot intersect either overpass.
	assert(Cutaway.update(nodes, Vector3(0,4.8,6.8),Vector3.ZERO)==0)
	assert(drive.visible and station.visible)
	# Elevated player remains visible, but the nearest overpass blocks the
	# useful route ahead. Hide the render-only center, not the playable deck.
	assert(Cutaway.update(nodes,Vector3(0,9.05,6.8),Vector3(0,4.26,0))>0)
	assert(not drive.visible and drive_sides.visible and playable.visible)
	# Roof/bridge camera sampled above span and looking through its deck.
	assert(Cutaway.update(nodes,Vector3(0,10,2),Vector3(0,3.2,-6))>0)
	assert(not drive.visible)
	assert(drive_sides.visible and station_sides.visible and playable.visible)
	# Cruise above the highest authored span; no center blackout needed.
	assert(Cutaway.update(nodes,Vector3(0,17.2,6.8),Vector3(0,12.4,0),true)==0)
	assert(drive.visible and station.visible and playable.visible)
	# Takeoff camera-to-runner ray can miss a vertically intersecting roof.
	assert(Cutaway.update(nodes,Vector3(0,11.8,6.8),Vector3(0,8.6,0),true)>0)
	assert(not drive.visible and drive_sides.visible and playable.visible)
	# As it clears, restore visibility; repeat under recycled and shifted origins.
	scene.position.z = -120
	assert(Cutaway.update(nodes,Vector3(0,10,2),Vector3(0,3.2,-6))==0)
	assert(drive.visible and station.visible)
	assert(Cutaway.update(nodes, Vector3(2.6,10,-118),Vector3(2.6,3.2,-126))>0)
	assert(not drive.visible and drive_sides.visible and playable.visible)
	assert(Cutaway.update(nodes,Vector3(0,4.8,6.8),Vector3.ZERO)==0)
	assert(drive.visible and station.visible)
	assert(scene.find_children("*","CollisionObject3D",true,false).is_empty())
	print("decorative_overpass_visibility_test failures=0 tagged=",nodes.size())
	scene.queue_free()
	await process_frame
	quit()
