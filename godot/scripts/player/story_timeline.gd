extends RefCounted
## The Platform Chase: fictional cinematic staging, not an interaction
## mechanic. The phone holder changes at one abstract beat. Same prewarmed
## actors, scenery and existing 2.4s movement segue are reused.
const Opening=preload("res://scripts/player/chase_opening.gd")
const STEP:=1.0/60.0
const TOTAL_SECONDS:=27.0
const LAUNCH_START:=24.6
const TRANSFER_AT:=14.0
const CHASE_BEGIN:=16.0
enum Phase { ESTABLISHING, INTRODUCTION, INCIDENT, CHASE, PREPARATION, HANDOFF }

# Fixed bounded dolly positions and look targets, no world motion.
# t=0 and t=24.6 both exactly match the existing home perspective.
const CAMERA_KEYS: Array[Dictionary] = [
	{"t":0.0,"p":Opening.HOME_CAMERA,"target":Opening.HOME_TARGET,"fov":60.0},
	{"t":2.5,"p":Vector3(0.0,3.5,7.8),"target":Vector3(2.0,1.6,-4.0),"fov":64.0},
	{"t":4.4,"p":Vector3(-0.2,3.4,4.3),"target":Vector3(4.1,1.95,-2.0),"fov":59.0},
	{"t":7.0,"p":Vector3(2.6,2.0,4.6),"target":Vector3(0.50,1.15,0.30),"fov":55.0},
	{"t":9.4,"p":Vector3(1.9,1.9,3.8),"target":Vector3(0.45,1.22,0.48),"fov":51.0},
	{"t":12.0,"p":Vector3(2.15,1.9,3.55),"target":Vector3(0.62,1.22,0.48),"fov":49.0},
	# An environmental cutaway, not a depiction of how the incident occurs.
	{"t":13.7,"p":Vector3(0.6,2.6,4.3),"target":Vector3(4.3,2.05,-2.0),"fov":55.0},
	{"t":14.15,"p":Vector3(0.6,2.6,4.3),"target":Vector3(4.3,2.05,-2.0),"fov":55.0},
	{"t":14.55,"p":Vector3(2.9,1.93,3.45),"target":Vector3(1.35,1.25,0.57),"fov":50.0},
	{"t":16.0,"p":Vector3(2.7,1.95,3.7),"target":Vector3(0.88,1.24,0.40),"fov":51.0},
	{"t":18.5,"p":Vector3(2.45,2.25,4.55),"target":Vector3(0.45,1.12,0.15),"fov":55.0},
	{"t":21.0,"p":Vector3(1.85,2.85,5.65),"target":Vector3(0.30,1.0,-1.2),"fov":58.0},
	{"t":23.2,"p":Vector3(2.45,2.35,5.2),"target":Vector3(0.45,1.05,-0.1),"fov":59.0},
	{"t":24.6,"p":Opening.HOME_CAMERA,"target":Opening.HOME_TARGET,"fov":60.0}
]
# Small expressive steps in the staged scene. Last location and velocity
# match the original launch at the boundary. Actual positions drive gait.
const RUNNER_KEYS: Array[Vector3]=[
	Opening.PLAYER_START,
	Opening.PLAYER_START+Vector3(-0.22,0.0,0.72),
	Opening.PLAYER_START+Vector3(0.14,0.0,0.22),
	Opening.PLAYER_START
]
const OWNER_KEYS: Array[Vector3]=[
	Opening.DETECTIVE_START,
	Opening.DETECTIVE_START+Vector3(0.17,0.0,0.54),
	Opening.DETECTIVE_START+Vector3(-0.10,0.0,0.18),
	Opening.DETECTIVE_START
]
const MOTION_SPANS: Array[Vector2]=[Vector2(7.9,9.8),Vector2(16.2,18.65),Vector2(21.25,22.6)]

var _pre_runner:=PackedFloat32Array()
var _pre_owner:=PackedFloat32Array()
var _launch_runner:=PackedFloat32Array()
var _launch_owner:=PackedFloat32Array()

func _init()->void:
	# Prewarm deterministic gait clocks once. The renderer, skipped capture,
	# pause and normal play all sample identical clip positions.
	_pre_runner=_build_clock(false,true)
	_pre_owner=_build_clock(false,false)
	_launch_runner=_build_clock(true,true)
	_launch_owner=_build_clock(true,false)

static func phase_at(t:float)->Phase:
	if t<7.0:return Phase.ESTABLISHING
	if t<12.0:return Phase.INTRODUCTION
	if t<16.0:return Phase.INCIDENT
	if t<21.0:return Phase.CHASE
	if t<LAUNCH_START:return Phase.PREPARATION
	return Phase.HANDOFF

static func _ease(u:float)->float:
	return u*u*(3.0-2.0*u)

static func _staged_actor(t:float,runner:bool)->Dictionary:
	var keys:=RUNNER_KEYS if runner else OWNER_KEYS
	var home_yaw:=Opening.PLAYER_START_YAW if runner else Opening.DETECTIVE_START_YAW
	var point:Vector3=keys[0]
	var velocity:=Vector3.ZERO
	for i in range(MOTION_SPANS.size()):
		var span:=MOTION_SPANS[i]
		if t<span.x:break
		if t>=span.y:
			point=keys[i+1]
			continue
		var duration:=span.y-span.x
		var u:=clampf((t-span.x)/duration,0.0,1.0)
		point=keys[i].lerp(keys[i+1],_ease(u))
		velocity=(keys[i+1]-keys[i])*(6.0*u*(1.0-u)/duration)
		break
	var speed:=velocity.length()
	var clip:="idle" if speed<0.08 else "walk"
	var yaw:=home_yaw
	if speed>0.01:
		yaw=lerp_angle(home_yaw,atan2(velocity.x,velocity.z),smoothstep(0.0,0.32,speed))
	var pitch:=0.0
	if runner and t>=21.0 and t<LAUNCH_START:
		# Quiet anticipation, not a method or traversal instruction.
		pitch=0.055*sin(PI*clampf((t-21.0)/(LAUNCH_START-21.0),0.0,1.0))
	return {"position":point,"velocity":velocity,"speed":speed,"yaw":yaw,"pitch":pitch,
		"animation":clip,"rate":1.0 if clip=="idle" else clampf(speed/Opening.WALK_METRES_PER_CYCLE_SECOND,0.12,1.1)}

func _build_clock(launch:bool,runner:bool)->PackedFloat32Array:
	var clocks:=PackedFloat32Array()
	var duration:=Opening.DURATION if launch else LAUNCH_START
	var frames:=roundi(duration/STEP)
	clocks.resize(frames+1)
	var previous:=""
	var clock:=0.0
	for tick in range(frames+1):
		var t:=float(tick)*STEP
		var state:Dictionary
		if launch:
			var shot:=Opening.sample(t,Vector3.ZERO)
			state=shot["player"] if runner else shot["detective"]
		else:
			state=_staged_actor(t,runner)
		var clip:=String(state["animation"])
		if clip!=previous:
			clock=0.0
			previous=clip
		elif tick>0:
			clock+=float(state["rate"])*STEP
		clocks[tick]=clock
	return clocks

func _phase_time(clock:PackedFloat32Array,t:float)->float:
	return clock[clampi(roundi(t/STEP),0,clock.size()-1)]

func short_sample(t:float,game_camera:Vector3,base_fov:float=60.0)->Dictionary:
	t=clampf(t,0.0,Opening.DURATION)
	var result:=Opening.sample(t,game_camera)
	result["player"]["pose_time"]=_phase_time(_launch_runner,t)
	result["detective"]["pose_time"]=_phase_time(_launch_owner,t)
	result["fov"]=base_fov
	result["phase"]=Phase.HANDOFF
	result["launch_elapsed"]=t
	return result

func full_sample(t:float,game_camera:Vector3,base_fov:float=60.0)->Dictionary:
	t=clampf(t,0.0,TOTAL_SECONDS)
	if t>=LAUNCH_START-0.000001:
		return short_sample(maxf(0.0,t-LAUNCH_START),game_camera,base_fov)
	var runner:=_staged_actor(t,true)
	var owner:=_staged_actor(t,false)
	runner["pose_time"]=_phase_time(_pre_runner,t)
	owner["pose_time"]=_phase_time(_pre_owner,t)
	var shot:=CAMERA_KEYS[0]
	var following:=CAMERA_KEYS[1]
	for i in range(CAMERA_KEYS.size()-1):
		shot=CAMERA_KEYS[i]
		following=CAMERA_KEYS[i+1]
		if t<=float(following["t"]):break
	var u:=_ease(clampf((t-float(shot["t"]))/(float(following["t"])-float(shot["t"])),0.0,1.0))
	var from:Vector3=shot["p"]
	var from_target:Vector3=shot["target"]
	# If gameplay FOV changes, handoff begins/ends at that exact baseline.
	var fov:=base_fov+lerpf(float(shot["fov"])-60.0,float(following["fov"])-60.0,u)
	return {"player":runner,"detective":owner,"camera":from.lerp(following["p"],u),
		"target":from_target.lerp(following["target"],u),"fov":fov,
		"phase":phase_at(t),"launch_elapsed":0.0}
