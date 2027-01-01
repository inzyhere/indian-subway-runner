extends RefCounted
## The title is an everyday fictional platform shot, not the old face-off
## on the running lanes. Both actors are grounded on the authored platform.
## Sampling is presentation-only; it neither moves the route nor spends a run.
const PLATFORM_TOP := 0.52
# main.gd adds PLAYER_Y (0.11) to cinematic feet; model rig foot datum is 0.
const ACTOR_STAGE_Y := PLATFORM_TOP-0.11+0.015
## The inner walkway at positive Z is clear of the authored station
## booths, crates, bench footprints and canopy supports in every variant.
## The equipped runner is the foreground title actor. The seeded owner
## stays behind so a changing chaser cannot look like a changing selection.
const PLAYER_START := Vector3(-5.05,ACTOR_STAGE_Y,5.10)
const OWNER_START := Vector3(-5.70,ACTOR_STAGE_Y,3.65)
const CAMERA := Vector3(-5.40,2.40,8.60)
const TARGET := Vector3(-5.37,1.70,4.40)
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
