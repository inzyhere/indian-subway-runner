extends RefCounted
## Short original editorial sequence. The fictional phone incident is
## implied by an environmental cutaway. No interaction is animated.
## Route, receipt, pooled actors and existing 2.4s acceleration are retained.
const Opening=preload("res://scripts/player/chase_opening.gd")
const HomeStage=preload("res://scripts/player/home_stage.gd")
const STEP:=1.0/60.0
const TOTAL_SECONDS:=11.4
const LAUNCH_START:=9.0
const INTRO_START:=2.2
const CUT_START:=3.6
const TRANSFER_AT:=4.10
const REACTION_START:=4.60
const PREP_START:=7.1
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
	if t<INTRO_START:return Phase.ESTABLISHING
	if t<CUT_START:return Phase.INTRODUCTION
	if t<REACTION_START:return Phase.INCIDENT
	if t<PREP_START:return Phase.CHASE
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
	var dolly:=_ease((t-INTRO_START)/(CUT_START-INTRO_START))
	result["camera"]=HomeStage.CAMERA.lerp(Vector3(-5.32,2.31,8.35),dolly)
	result["target"]=HomeStage.TARGET.lerp(Vector3(-5.36,1.78,4.35),dolly)
	if t>=CUT_START and t<REACTION_START:
		# Environmental cutaway: station roof/sign/sky, no hand or phone action.
		var u:=_ease((t-CUT_START)/0.22)*(1.0-_ease((t-(REACTION_START-0.22))/0.22))
		result["target"]=(result["target"] as Vector3).lerp(Vector3(-5.4,3.85,0.0),u)
		result["fade"]=_fade_near(t,TRANSFER_AT,0.28)
	elif t>=REACTION_START:
		# The next shot is a readable reaction, then a wider platform view.
		var owner:Dictionary=result["detective"]
		var runner:Dictionary=result["player"]
		var reaction_elapsed:=t-REACTION_START
		owner["animation"]="owner_react" if reaction_elapsed<1.8 else "idle_character"
		owner["pose_time"]=reaction_elapsed if reaction_elapsed<1.8 else (reaction_elapsed-1.8)*0.6
		owner["yaw"]=-0.14-0.28*_ease(reaction_elapsed/0.8)
		# Concentrate attention on the shocked owner with a gradual optical
		# push rather than a close-range physical encounter. Maintain space.
		var focus:=_ease(reaction_elapsed/.38)*(1.0-_ease((reaction_elapsed-1.65)/.75))
		result["fov"]=lerpf(base_fov,base_fov-3.0,focus)
		runner["animation"]="idle_character"
		runner["pose_time"]=home_clock+t+0.3
		# Generic dramatic blocking after the implied incident: characters
		# turn and take a few ordinary steps within the fictional platform.
		# The subsequent edit omits the transition into the playable area.
		if t>=PREP_START-0.40:
			var turn:=_ease((t-(PREP_START-0.40))/0.45)
			var u:=clampf((t-(PREP_START-0.05))/1.25,0.0,1.0)
			var speed:=0.50*6.0*u*(1.0-u)/1.25
			runner["position"]=(runner["position"] as Vector3)+Vector3(0.0,0.0,0.50*_ease(u))
			runner["velocity"]=Vector3(0.0,0.0,speed)
			runner["speed"]=speed
			runner["yaw"]=lerp_angle(float(runner["yaw"]),0.0,turn)
			if speed>0.08:
				runner["animation"]="walk"
				runner["pose_time"]=(t-(PREP_START-0.05))*0.55
		if t>=PREP_START-0.05:
			var turn:=_ease((t-(PREP_START-0.05))/0.45)
			var u:=clampf((t-(PREP_START+0.30))/0.96,0.0,1.0)
			var speed:=0.30*6.0*u*(1.0-u)/0.96
			owner["position"]=(owner["position"] as Vector3)+Vector3(0.0,0.0,0.30*_ease(u))
			owner["velocity"]=Vector3(0.0,0.0,speed)
			owner["speed"]=speed
			owner["yaw"]=lerp_angle(float(owner["yaw"]),0.0,turn)
			if speed>0.08:
				owner["animation"]="walk"
				owner["pose_time"]=(t-(PREP_START+0.30))*0.48
		var widen:=_ease((t-(PREP_START-0.40))/1.0)
		result["camera"]=(result["camera"] as Vector3).lerp(HomeStage.CAMERA,widen)
		result["target"]=(result["target"] as Vector3).lerp(HomeStage.TARGET,widen)
		# Fade makes the jump to a chase shot a deliberate film edit,
		# rather than teleporting across live railway geometry in view.
		result["fade"]=_fade_near(t,LAUNCH_START,0.28)
	return result
