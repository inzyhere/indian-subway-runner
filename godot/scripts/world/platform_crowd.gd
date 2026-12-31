extends RefCounted

## Pooled decorative NPCs; they never enter the play corridor or the hazard set.
## No navigation mesh, per-frame instantiation or extra collision bodies.
const VENDOR = preload("res://assets/models/quaternius/vendor.glb")
const WORKER = preload("res://assets/models/quaternius/rail-worker.glb")
const COMMUTER = preload("res://assets/models/quaternius/commuter.glb")
const MAX_ACTIVE := 6
const PLATFORM_Y := 0.52
const NEAR_Z := -52.0
const REAR_Z := 14.0
const WALK_SPEED := 0.72
const WALK_PERIOD := 8.0
const WALK_SPAN := 1.44

var actors: Array[Dictionary] = []
var active_count := 0
var visual_limit:=MAX_ACTIVE
var elapsed := 0.0
var vendor_cue_pending := false

func build(segment: Node3D, slot: int) -> void:
	# The chai counter is installed only in even-numbered chunks.
	if slot % 2 == 0:
		_add(segment, VENDOR, "ChaiVendor", Vector3(5.18, PLATFORM_Y + 0.015, -5.7), -PI / 2.0, "idle", slot)
		_add(segment, WORKER, "PlatformWorker", Vector3(-5.65, PLATFORM_Y + 0.015, 5.5), 0.0, "walk", slot)

	_add(segment, COMMUTER, "CommuterWaiting", Vector3(-5.23, PLATFORM_Y + 0.015, -7.5), PI/2.0, "idle", slot)
	# On the odd station slot the commuter lives on the same platform as
	# the live title, behind both main actors; never steps through their
	# blocking or into the running lanes.
	var walk_pos:=Vector3(5.62,PLATFORM_Y+0.015,8.0) if slot%2==0 else Vector3(-5.20,PLATFORM_Y+0.015,-4.4)
	_add(segment, COMMUTER, "CommuterWalking",walk_pos,0.0,"walk",slot)

func _add(segment: Node3D, model: PackedScene, role: String, base: Vector3, yaw: float, clip: String, slot: int) -> void:
	var actor := model.instantiate() as Node3D
	actor.name = role
	actor.position = base
	actor.rotation.y = yaw
	actor.scale = Vector3.ONE * (0.91 if role == "ChaiVendor" else 0.95)
	segment.add_child(actor)
	var animation := _find_animation(actor)
	assert(animation != null and animation.has_animation(clip), "Required skinned NPC clip missing")
	animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animation.play(clip, 0.0, 0.66 if clip == "walk" else 0.9)
	animation.advance(0.0)
	actor.visible = false
	actors.append({"actor": actor,"animation":animation,"base":base,"yaw":yaw,"clip":clip,"phase":float(slot)*0.74,"vendor_triggered":false})

func _find_animation(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation(child)
		if found != null:
			return found
	return null

func reset() -> void:
	elapsed = 0.0
	vendor_cue_pending = false
	for item in actors:
		item["vendor_triggered"] = false
		var actor := item["actor"] as Node3D
		actor.position = item["base"]
		actor.rotation.y = item["yaw"]
		var animation := item["animation"] as AnimationPlayer
		animation.seek(float(item["phase"]) * 0.1, true)
	update(0.0)

func update(delta: float, focus_z: float = -16.0) -> void:
	elapsed += maxf(delta, 0.0)
	var candidates: Array[Dictionary] = []
	for item in actors:
		var actor := item["actor"] as Node3D
		var z := actor.global_position.z
		if actor.name == "ChaiVendor" and z < -30.0:
			item["vendor_triggered"] = false # segment recycled far ahead
		if delta > 0.0 and actor.name == "ChaiVendor" and not item["vendor_triggered"] and z >= -13.0 and z < -2.0:
			item["vendor_triggered"] = true
			vendor_cue_pending = true
		if z >= NEAR_Z and z <= REAR_Z:
			candidates.append({"item":item,"distance":absf(z-focus_z)})
	# Prioritise the forward platform area actually inside the portrait view.
	# Only six may update skinning or render. Selection is deterministic
	# at a fixed player/chunk state, independent of frame rate.
	candidates.sort_custom(func(a,b): return float(a["distance"]) < float(b["distance"]))
	var visible_items: Array[Node3D] = []
	for i in range(mini(candidates.size(),visual_limit)):
		visible_items.append(candidates[i]["item"]["actor"])
	active_count = 0
	for item in actors:
		var actor := item["actor"] as Node3D
		actor.visible = actor in visible_items
		if not actor.visible:
			continue
		active_count += 1
		if item["clip"] == "walk":
			# Triangle path, 0.72 m/s in its own chunk. Turn only at endpoints.
			# The station scroll is separate from NPC locomotion.
			var phase := fposmod(elapsed + float(item["phase"]), WALK_PERIOD)
			var forward := phase < WALK_PERIOD / 2.0
			var offset := -WALK_SPAN + WALK_SPEED * phase if forward else WALK_SPAN - WALK_SPEED * (phase - WALK_PERIOD / 2.0)
			actor.position = Vector3(float(item["base"].x),float(item["base"].y),float(item["base"].z)+offset)
			actor.rotation.y = 0.0 if forward else PI
		var animation := item["animation"] as AnimationPlayer
		animation.advance(delta)

func consume_vendor_cue() -> bool:
	var pending := vendor_cue_pending
	vendor_cue_pending = false
	return pending
