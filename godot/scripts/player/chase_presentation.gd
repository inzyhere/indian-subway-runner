extends RefCounted
## Bounded fixed-tick pose history. The chase actor follows the runner's
## earlier movement, not a permanent offset in an adjacent lane.
const CAPACITY := 64
const STEP := 1.0/60.0
var samples: Array[Dictionary] = []
var cursor := 0
var elapsed := 0.0
var follow_x := 0.0
var follow_z := 1.2
var camera_x := 0.0

func reset() -> void:
	samples.clear()
	cursor = 0
	elapsed = 0.0
	follow_x = 0.0
	follow_z = 1.2
	camera_x = 0.0
	for i in range(CAPACITY):
		samples.append({"x":0.0,"y":0.0,"floor":0.0,"slide":0,"air":0,"vx":0.0})

func update(x: float,y: float,floor_height: float,slide: int,air: int,vx: float,gap: float,speed: float,dt: float) -> Dictionary:
	elapsed += dt
	if samples.is_empty():
		reset()
	samples[cursor] = {"x":x,"y":y,"floor":floor_height,"slide":slide,"air":air,"vx":vx}
	var escape := smoothstep(3.0,6.0,elapsed) * smoothstep(5.0,9.0,gap)
	var target_z := lerpf(1.25,5.4,escape)
	follow_z = lerpf(follow_z,target_z,1.0-exp(-dt*4.8))
	var delay := clampi(roundi(follow_z/maxf(1.0,speed)/STEP),5,CAPACITY-1)
	var past := samples[posmod(cursor-delay,CAPACITY)]
	cursor = (cursor+1)%CAPACITY
	var separation := 0.35 if float(past["x"])<0.5 else -0.35
	if float(past["floor"])>0.0:
		separation *= 0.5
	follow_x = lerpf(follow_x,float(past["x"])+separation,1.0-exp(-dt*16.0))
	camera_x = lerpf(camera_x,x*0.45,1.0-exp(-dt*14.0))
	return {"x":follow_x,"z":follow_z,"y":past["y"],"floor":past["floor"],"slide":past["slide"],"air":past["air"],"vx":past["vx"],"camera_x":camera_x}
