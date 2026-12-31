extends RefCounted
## A short game-only lateral deck seam. The physical world below the
## runner is untouched; actual obstacles still enter normal swept checks.
const Motor=preload("res://scripts/player/runner_motor.gd")
const Coach=preload("res://scripts/world/arcade_coach.gd")
const MAX_TICKS:=6
const EPS:=0.0001

var source_id:=-1
var target_id:=-1
var source_generation:=-1
var target_generation:=-1
var ticks:=0

func reset()->void:
	source_id=-1
	target_id=-1
	source_generation=-1
	target_generation=-1
	ticks=0

# Each candidate carries the actual deck and its predicted longitudinal
# endpoints through the bounded window. No extrapolation beyond six ticks.
func resolve(rows:Array, support_id:int, height:float, grounded:bool, motor:RefCounted, previous_x:float,dt:float,jump:bool,fast_fall:bool)->Dictionary:
	if jump or fast_fall or not grounded or absf(height-Coach.HEIGHT)>0.04:
		reset()
		return {}
	var source:Dictionary={}
	for row in rows:
		if int(row.id)==support_id:
			source=row
			break
	if source.is_empty() or (source_id>=0 and source_id!=support_id):
		reset()
		return {}
	var src_lane:=int(source.lane)
	if abs(int(motor.lane)-src_lane)!=1:
		reset()
		return {}
	if source_id<0 and absf(previous_x-float(Motor.LANES[src_lane]))>Coach.SUPPORT_HALF_WIDTH+EPS:
		return {}
	if source_id>=0 and int(source.generation)!=source_generation:
		reset()
		return {}
	# A real support that still holds at the destination of the tick does
	# not need artificial seam support. Reserve before the first gap tick.
	var target:Dictionary={}
	var arrival:=-1
	var max_future:=MAX_TICKS-1-ticks
	if max_future<0:
		reset()
		return {}
	for row in rows:
		if int(row.lane)!=int(motor.lane):
			continue
		if target_id>=0 and (int(row.id)!=target_id or int(row.generation)!=target_generation):
			continue
		var future:=-1
		for i in range(max_future+1):
			if absf(motor.predicted_x(dt*float(i))-float(Motor.LANES[int(row.lane)]))<=Coach.SUPPORT_HALF_WIDTH:
				future=i
				break
		if future<0:
			continue
		# Both decks must contain the same longitudinal coordinate throughout
		# the crossing. Excludes the sloped portion of a ramp coach.
		if not _continuous_deck(source,future) or not _continuous_deck(row,future):
			continue
		if target.is_empty() or future<arrival or (future==arrival and int(row.id)<int(target.id)):
			target=row
			arrival=future
	if target.is_empty():
		reset()
		return {}
	if source_id<0:
		source_id=support_id
		target_id=int(target.id)
		source_generation=int(source.generation)
		target_generation=int(target.generation)
		ticks=0
	ticks+=1
	var completed:=arrival==0
	var sample:Dictionary={"id":target_id if completed else source_id,"h0":Coach.HEIGHT,"h1":Coach.HEIGHT,
		"enter":0.0,"exit":1.0,"kind":"roof","center":float(target.center if completed else source.center)}
	if completed:
		sample["continuous_from"]=source_id
		reset()
	return sample

static func _continuous_deck(row:Dictionary,future:int)->bool:
	if float(row.old_offset)<-Coach.HALF-EPS or float(row.old_offset)>Coach.HALF+EPS:
		return false
	var ends:Array=row.ends
	if future>=ends.size():
		return false
	for i in range(future+1):
		if float(ends[i])<-Coach.HALF-EPS or float(ends[i])>Coach.HALF+EPS:
			return false
	return true
