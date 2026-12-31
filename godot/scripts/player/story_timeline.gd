extends RefCounted
## Short original editorial sequence. The fictional phone incident is
## implied by an environmental cutaway. No interaction is animated.
## Route, receipt, pooled actors and existing 2.4s acceleration are retained.
const Opening=preload("res://scripts/player/chase_opening.gd")
const HomeStage=preload("res://scripts/player/home_stage.gd")
const STEP:=1.0/60.0
const TOTAL_SECONDS:=8.4
const LAUNCH_START:=6.0
const TRANSFER_AT:=2.8
const CHASE_BEGIN:=LAUNCH_START
const SHORT_CUT_AT:=0.48
const SHORT_TRANSFER_AT:=0.48
enum Phase { ESTABLISHING, INTRODUCTION, INCIDENT, CHASE, PREPARATION, HANDOFF }

var home_clock := 0.0
var _launch_runner:=PackedFloat32Array()
var _launch_owner:=PackedFloat32Array()

func _init()->void:
	_launch_runner=_build_clock(true)
	_launch_owner=_build_clock(false)

static func phase_at(t:float)->Phase:
	if t<1.4:return Phase.ESTABLISHING
	if t<2.5:return Phase.INTRODUCTION
	if t<3.1:return Phase.INCIDENT
	if t<5.2:return Phase.CHASE
	if t<LAUNCH_START:return Phase.PREPARATION
	return Phase.HANDOFF

static func _ease(u:float)->float:
	var n:=clampf(u,0.0,1.0)
	return n*n*(3.0-2.0*n)

static func _fade_near(t:float,center:float,half_duration:float)->float:
	return 1.0-_ease(absf(t-center)/half_duration)

func _build_clock(runner:bool)->PackedFloat32Array:
	var clocks:=PackedFloat32Array()
	var frames:=roundi(Opening.DURATION/STEP)
	clocks.resize(frames+1)
	var previous:=""
	var clock:=0.0
	for tick in range(frames+1):
		var shot:=Opening.sample(float(tick)*STEP,Vector3.ZERO)
		var actor:Dictionary=shot["player"] if runner else shot["detective"]
		var clip:=String(actor["animation"])
		if clip!=previous:
			clock=0.0
			previous=clip
		elif tick>0:
			clock+=float(actor["rate"])*STEP
		clocks[tick]=clock
	return clocks

func _phase_time(clock:PackedFloat32Array,t:float)->float:
	return clock[clampi(roundi(t/STEP),0,clock.size()-1)]

func _launch_sample(t:float,game_camera:Vector3,base_fov:float)->Dictionary:
	t=clampf(t,0.0,Opening.DURATION)
	var result:=Opening.sample(t,game_camera)
	result["player"]["pose_time"]=_phase_time(_launch_runner,t)
	result["detective"]["pose_time"]=_phase_time(_launch_owner,t)
	result["fov"]=base_fov
	result["phase"]=Phase.HANDOFF
	result["launch_elapsed"]=t
	result["stage"]=false
	result["fade"]=0.0
	return result

func short_sample(t:float,game_camera:Vector3,base_fov:float=60.0)->Dictionary:
	t=clampf(t,0.0,Opening.DURATION)
	# Returning players get the same home composition, then an explicit
	# obscured editorial cut into the existing chase. Never depict the act.
	var result:Dictionary
	if t<SHORT_CUT_AT:
		result=HomeStage.sample(home_clock+t,base_fov)
		result["phase"]=Phase.INCIDENT
		result["launch_elapsed"]=0.0
	else:
		result=_launch_sample(t,game_camera,base_fov)
	result["fade"]=_fade_near(t,SHORT_CUT_AT,0.23)
	return result

func full_sample(t:float,game_camera:Vector3,base_fov:float=60.0)->Dictionary:
	t=clampf(t,0.0,TOTAL_SECONDS)
	if t>=LAUNCH_START-0.000001:
		var launch:=_launch_sample(maxf(0.0,t-LAUNCH_START),game_camera,base_fov)
		launch["fade"]=_fade_near(t,LAUNCH_START,0.28)
		return launch
	var result:=HomeStage.sample(home_clock+t,base_fov)
	result["phase"]=phase_at(t)
	result["launch_elapsed"]=0.0
	# Beginning and introduction: preserve both faces in a portrait two-shot.
	# A subtle dolly emphasizes the waiting owner's ordinary attention.
	var dolly:=_ease((t-1.4)/1.1)
	result["camera"]=HomeStage.CAMERA.lerp(Vector3(-6.52,2.43,4.90),dolly)
	result["target"]=HomeStage.TARGET.lerp(Vector3(-5.94,1.78,-0.15),dolly)
	if t>=2.5 and t<3.1:
		# Environmental cutaway: station roof/sign/sky, no hand or phone action.
		var u:=_ease((t-2.5)/0.18)*(1.0-_ease((t-2.92)/0.18))
		result["target"]=(result["target"] as Vector3).lerp(Vector3(-5.90,3.85,-4.5),u)
		result["fade"]=_fade_near(t,TRANSFER_AT,0.14)
	elif t>=3.1:
		# The next shot is a readable reaction, then a wider platform view.
		var owner:Dictionary=result["detective"]
		var runner:Dictionary=result["player"]
		owner["animation"]="owner_react" if t<3.45 else "idle_character"
		owner["pose_time"]=t-3.1 if t<3.45 else (t-3.45)*0.6
		owner["yaw"]=-0.14-0.28*_ease((t-3.1)/0.8)
		runner["animation"]="idle_character"
		runner["pose_time"]=home_clock+t+0.3
		# Generic dramatic blocking after the implied incident: characters
		# turn and take a few ordinary steps within the fictional platform.
		# The subsequent edit omits the transition into the playable area.
		if t>=4.2:
			var turn:=_ease((t-4.2)/0.45)
			var u:=clampf((t-4.55)/1.25,0.0,1.0)
			var speed:=0.64*6.0*u*(1.0-u)/1.25
			runner["position"]=(runner["position"] as Vector3)-Vector3(0.0,0.0,0.64*_ease(u))
			runner["velocity"]=Vector3(0.0,0.0,-speed)
			runner["speed"]=speed
			runner["yaw"]=lerp_angle(float(runner["yaw"]),PI,turn)
			if speed>0.08:
				runner["animation"]="walk"
				runner["pose_time"]=(t-4.55)*0.55
		if t>=4.55:
			var turn:=_ease((t-4.55)/0.45)
			var u:=clampf((t-4.9)/0.96,0.0,1.0)
			var speed:=0.39*6.0*u*(1.0-u)/0.96
			owner["position"]=(owner["position"] as Vector3)-Vector3(0.0,0.0,0.39*_ease(u))
			owner["velocity"]=Vector3(0.0,0.0,-speed)
			owner["speed"]=speed
			owner["yaw"]=lerp_angle(float(owner["yaw"]),PI,turn)
			if speed>0.08:
				owner["animation"]="walk"
				owner["pose_time"]=(t-4.9)*0.48
		var widen:=_ease((t-4.2)/1.0)
		result["camera"]=(result["camera"] as Vector3).lerp(HomeStage.CAMERA,widen)
		result["target"]=(result["target"] as Vector3).lerp(HomeStage.TARGET,widen)
		# Fade makes the jump to a chase shot a deliberate film edit,
		# rather than teleporting across live railway geometry in view.
		result["fade"]=_fade_near(t,LAUNCH_START,0.28)
	return result
