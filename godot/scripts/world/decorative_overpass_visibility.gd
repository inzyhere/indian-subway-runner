extends RefCounted
## A local-camera cutaway for decorative overpasses only. Never touch route
## bodies, support data, playable ArcadeBridge, traffic or wire visibility.
const GROUP := "decorative_overhead_occluder"

static func mark(node: GeometryInstance3D, local_bounds: AABB) -> void:
	node.set_meta("camera_cutaway_bounds", local_bounds)
	node.add_to_group(GROUP)

# Cheap finite segment checks rather than a physics query: these render-only
# overpasses have no collision shape. No scene allocations or per-prop search.
static func update(nodes: Array[Node], camera_position: Vector3, runner_feet: Vector3) -> int:
	var hidden := 0
	for raw in nodes:
		if not is_instance_valid(raw) or not raw is GeometryInstance3D:
			continue
		var node := raw as GeometryInstance3D
		var box: AABB = node.get_meta("camera_cutaway_bounds")
		# Wider recovery boundary stops rapid toggles at the edge.
		box = box.grow(0.20 if node.visible else 0.56)
		var local_from := node.to_local(camera_position)
		var local_feet := node.to_local(runner_feet)
		var head := node.to_local(runner_feet + Vector3.UP * 1.65)
		var right := node.to_local(runner_feet + Vector3(0.40,0.9,0))
		var left := node.to_local(runner_feet + Vector3(-0.40,0.9,0))
		var blocked := box.intersects_segment(local_from, local_feet) != null or box.intersects_segment(local_from, head) != null or box.intersects_segment(local_from,right) != null or box.intersects_segment(local_from,left) != null
		node.visible = not blocked
		if blocked:
			hidden += 1
	return hidden

static func split_overhead(rows: Array[Dictionary], transform_key: String, center_half_width: float = 5.30) -> Array[Array]:
	var center: Array[Dictionary] = []
	var sides: Array[Dictionary] = []
	for row in rows:
		var transform: Transform3D = row[transform_key]
		# Unit cube projected onto X. This handles tilted roofs and diagonals.
		var extent_x := 0.5 * (absf(transform.basis.x.x) + absf(transform.basis.y.x) + absf(transform.basis.z.x))
		var lo := transform.origin.x - extent_x
		var hi := transform.origin.x + extent_x
		# Split broad axis-aligned slabs/railings at the cutaway boundary.
		# Off-track road/roof structure remains visible; keep angled struts intact.
		var axis_aligned := absf(transform.basis.x.y)+absf(transform.basis.x.z)+absf(transform.basis.y.x)+absf(transform.basis.z.x)<0.0001
		if axis_aligned and hi-lo>center_half_width*2.0 and lo < -center_half_width and hi > center_half_width:
			for part in [Vector2(lo,-center_half_width),Vector2(-center_half_width,center_half_width),Vector2(center_half_width,hi)]:
				var piece: Dictionary = row.duplicate()
				var t := transform
				t.origin.x=(part.x+part.y)*0.5
				t.basis.x*=((part.y-part.x)/(hi-lo))
				piece[transform_key]=t
				if part.x==-center_half_width:
					center.append(piece)
				else:
					sides.append(piece)
		elif absf(transform.origin.x) - extent_x < center_half_width:
			center.append(row)
		else:
			sides.append(row)
	return [center, sides]
