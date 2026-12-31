extends RefCounted
## Visual-only datum for fictional rolling stock. Each axle is derived from
## source GLB vertices touching both rail heads (not from the LOD car AABB).
## Source GLBs have identity node transforms and a zero-based tread plane.
const TOP := 0.34
const OFFSET := 0.52
const HEAD_HALF_WIDTH := 0.07
const CONTACT_TOLERANCE := .003
const SAMPLE_RADIUS := .35
const AXLES := {
	"vande-bharat-whiteblue-mobile.glb": [-5.5080, -3.7672, 4.1956, 5.9364],
	"dmrc-rs1-mobile.glb": [-6.2407, -4.5407, 3.7145, 5.4145],
	"wap7-arcade.glb": [-3.665013, -2.801284, -1.937555, 1.937555, 2.801284, 3.665013],
	"wdm2-arcade.glb": [-3.598318, -2.643925, -1.461869, 1.461869, 2.643925, 3.598318],
	"icf-arcade.glb": [-4.677403, -3.144991, 3.144991, 4.677403],
	"lhb-arcade.glb": [-4.292250, -3.033583, 3.033583, 4.292250],
}

static func find_model(node: Node3D, parent_transform: Transform3D) -> Dictionary:
	var xf := parent_transform * node.transform
	var name := node.scene_file_path.get_file()
	if AXLES.has(name):
		return {"name":name, "transform":xf}
	for child in node.get_children():
		if child is Node3D:
			var match := find_model(child, xf)
			if not match.is_empty():
				return match
	return {}
