extends RefCounted
## Original deterministic staging in game coordinates. Travel is integrated
## from continuous bounded velocity, not a camera-driven scenery illusion.
const DURATION := 2.4
const ENTRY_SPEED := 3.8
const LAUNCH_ACCEL := 3.8
const WALK_METRES_PER_CYCLE_SECOND := 1.35
const RUN_METRES_PER_CYCLE_SECOND := 3.1
const PLAYER_START := Vector3(-0.35,0.0,0.0)
const DETECTIVE_START := Vector3(1.45,0.0,0.45)
const PLAYER_START_YAW := PI-0.10
const DETECTIVE_START_YAW := -PI+0.12
const HOME_CAMERA := Vector3(2.7,2.1,5.1)
const HOME_TARGET := Vector3(0.50,1.05,-0.05)
const GAME_PITCH := -18.0
const TARGET_Z := -5.5

static func _progress(t: float, start: float, duration: float) -> float:
	return clampf((t-start)/duration,0.0,1.0)

static func _ease(u: float) -> float:
	return u*u*(3.0-2.0*u)

static func _ease_velocity(u: float, duration: float) -> float:
	return 6.0*u*(1.0-u)/duration

static func _travel(t: float, start: float, ramp: float, target: float) -> Vector2:
	# Integral of 3u²-2u³ over the ramp, then constant-speed travel.
	var u := _progress(t,start,ramp)
	var s := target*ramp*(u*u*u-0.5*u*u*u*u)
	s += target*maxf(0.0,t-start-ramp)
	return Vector2(s,target*_ease(u))

static func _actor(t: float, start: Vector3, end_x: float, side_start: float, side_duration: float, move_start: float, ramp: float, target: float, home_yaw: float) -> Dictionary:
	var u := _progress(t,side_start,side_duration)
	var travel := _travel(t,move_start,ramp,target)
	var dx := end_x-start.x
	var pos := Vector3(start.x+dx*_ease(u),0.0,start.z-travel.x)
	var velocity := Vector3(dx*_ease_velocity(u,side_duration),0.0,-travel.y)
	var speed := velocity.length()
	var yaw := home_yaw
	if speed>0.01:
		var heading := atan2(velocity.x,velocity.z)
		yaw = lerp_angle(home_yaw,heading,smoothstep(0.0,0.35,speed))
	var clip := "idle"
	var rate := 1.0
	if speed>0.08:
		if speed<1.75:
			clip = "walk"
			rate = clampf(speed/WALK_METRES_PER_CYCLE_SECOND,0.08,1.5)
		else:
			clip = "run"
			rate = clampf(speed/RUN_METRES_PER_CYCLE_SECOND,0.55,1.6)
	var pitch := 0.06*smoothstep(0.8,3.0,speed)
	return {"position":pos,"velocity":velocity,"speed":speed,"yaw":yaw,"pitch":pitch,"animation":clip,"rate":rate}

static func sample(t: float, game_camera: Vector3) -> Dictionary:
	t = clampf(t,0.0,DURATION)
	var player := _actor(t,PLAYER_START,0.0,0.35,0.85,0.48,1.70,ENTRY_SPEED,PLAYER_START_YAW)
	var detective := _actor(t,DETECTIVE_START,0.35,0.65,1.45,0.78,1.52,3.5,DETECTIVE_START_YAW)
	var camera_blend := _ease(_progress(t,0.36,DURATION-0.36))
	var player_world: Vector3 = player["position"]
	var camera := HOME_CAMERA.lerp(player_world+game_camera,camera_blend)
	var game_target:=Vector3(0.0,game_camera.y+tan(deg_to_rad(GAME_PITCH))*(game_camera.z-TARGET_Z),TARGET_Z)
	var target := HOME_TARGET.lerp(player_world+game_target,camera_blend)
	return {"player":player,"detective":detective,"camera":camera,"target":target}

static func rebase_vector(pos: Vector3, player_pos: Vector3) -> Vector3:
	return pos-Vector3(0.0,0.0,player_pos.z)
