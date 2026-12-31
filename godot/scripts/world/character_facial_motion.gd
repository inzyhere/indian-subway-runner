extends Node
## Three bounded expression units generated from the licensed MakeHuman source
## topology. Cosmetic only: no object/rig root or gameplay state mutation.
var _animator: AnimationPlayer
var _mesh: MeshInstance3D
var _blink: int = -1
var _concern: int = -1
var _relief: int = -1
var _elapsed: float = 0.0
var _blink_cycle: float = 3.6

var _concern_value: float = 0.0
var _relief_value: float = 0.0

func configure(actor: Node3D, animator: AnimationPlayer, identity: String) -> bool:
	_animator = animator
	# Fixed identity offset avoids every person blinking in lockstep.
	_blink_cycle = 3.2 + float(absi(identity.hash()) % 13) * 0.11
	_elapsed = _blink_cycle * 0.31
	for item in actor.find_children("*", "MeshInstance3D", true, false):
		var mi := item as MeshInstance3D
		var b := mi.find_blend_shape_by_name(&"Blink")
		var c := mi.find_blend_shape_by_name(&"Concern")
		var r := mi.find_blend_shape_by_name(&"Relief")
		if b >= 0 and c >= 0 and r >= 0:
			_mesh = mi
			_blink = b
			_concern = c
			_relief = r
			return true
	set_process(false)
	return false

func _process(delta: float) -> void:
	if not is_instance_valid(_mesh) or not is_instance_valid(_animator):
		return
	_elapsed = fposmod(_elapsed + delta, _blink_cycle)
	# A short eased close/open rather than a long mechanical eye closure.
	var blink: float = 0.0
	if _elapsed < 0.15:
		blink = sin(PI * _elapsed / 0.15)
	var clip: StringName = _animator.assigned_animation
	var concern_goal: float = 0.0
	var relief_goal: float = 0.0
	match clip:
		&"run", &"sprint": concern_goal = 0.18
		&"jump", &"roll", &"slide": concern_goal = 0.35
		&"owner_react", &"reaction", &"stumble", &"caught": concern_goal = 0.85
		&"owner_recover", &"victory": relief_goal = 0.75
		&"idle", &"idle_character", &"owner_waiting": relief_goal = 0.10
	var factor := 1.0 - exp(-delta * 14.0)
	_concern_value = lerpf(_concern_value, concern_goal, factor)
	_relief_value = lerpf(_relief_value, relief_goal, factor)
	_mesh.set_blend_shape_value(_blink, clampf(blink, 0.0, 1.0))
	# Preserve eyelid closure, do not superpose a full 'eyes open' unit.
	_mesh.set_blend_shape_value(_concern, _concern_value * (1.0 - blink))
	_mesh.set_blend_shape_value(_relief, _relief_value)
