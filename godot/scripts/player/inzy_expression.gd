extends SkeletonModifier3D
## Bounded, authored neck/head anticipation added after the downloaded
## locomotion animation. It does not change root motion or collision.
var head_yaw := 0.0
var neck_yaw := 0.0

func set_glance(yaw: float) -> void:
	head_yaw = clampf(yaw * 0.72, -0.40, 0.40)
	neck_yaw = clampf(yaw * 0.28, -0.16, 0.16)

func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for item in [["Neck", neck_yaw], ["Head", head_yaw]]:
		var bone := sk.find_bone(String(item[0]))
		var angle := float(item[1])
		if bone < 0 or absf(angle) < 0.0001:
			continue
		var parent := sk.get_bone_parent(bone)
		var up := Vector3.UP
		if parent >= 0:
			up = (sk.get_bone_global_pose(parent).basis.inverse() * Vector3.UP).normalized()
		var pose := sk.get_bone_pose_rotation(bone)
		sk.set_bone_pose_rotation(bone, Quaternion(up, angle) * pose)
