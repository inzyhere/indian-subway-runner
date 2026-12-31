extends RefCounted
## The title is an everyday fictional platform shot, not the old face-off
## on the running lanes. Both actors are grounded on the authored platform.
## Sampling is presentation-only; it neither moves the route nor spends a run.
const PLATFORM_TOP := 0.52
# main.gd adds PLAYER_Y (0.11) to cinematic feet; model rig foot datum is 0.
const ACTOR_STAGE_Y := PLATFORM_TOP-0.11+0.015
const PLAYER_START := Vector3(-6.55,ACTOR_STAGE_Y,0.65)
const OWNER_START := Vector3(-5.55,ACTOR_STAGE_Y,-0.50)
const CAMERA := Vector3(-6.60,2.60,5.25)
const TARGET := Vector3(-6.00,1.70,0.0)
const FOV := 60.0

static func sample(clock: float, base_fov: float=FOV) -> Dictionary:
	var player := {
		"position":PLAYER_START,"velocity":Vector3.ZERO,"speed":0.0,
		"yaw":0.23+0.14*sin(clock*0.55),"pitch":0.0,
		"animation":"idle_character","rate":0.83,"pose_time":clock*0.83+0.33,
		"support_y":PLATFORM_TOP
	}
	var owner := {
		"position":OWNER_START,"velocity":Vector3.ZERO,"speed":0.0,
		"yaw":-0.30+0.12*sin(clock*0.42+1.7),"pitch":0.0,
		"animation":"owner_waiting","rate":0.72,"pose_time":clock*0.72+1.17,
		"support_y":PLATFORM_TOP
	}
	return {"player":player,"detective":owner,"camera":CAMERA,"target":TARGET,"fov":base_fov,
		"stage":true,"fade":0.0}
