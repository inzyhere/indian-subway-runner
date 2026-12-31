extends RefCounted
## Virtual game support; absolute feet height. Never modify an actual railway.
## Supply preallocated samples of allowed top surfaces for the current tick.
## Sample keys id:int, h0/h1:float, enter/exit:float in [0,1].
## h0/h1 are heights at entry/exit; an object may only support at the end
## if its footprint still contains the runner. Ground ID=0 is always present.
## Optional continuous_from:int only for authored equal-height seam links.
const Motor = preload("res://scripts/player/runner_motor.gd")
const G := Motor.GRAVITY
const LAUNCH := Motor.LAUNCH
const EPS := 0.0001
const COYOTE_SECONDS := 0.15
var coyote_left := 0.0
var y := 0.0
var vy := 0.0
var grounded := true
var support_id := 0
var floor_y := 0.0
var landing_speed := 0.0

func reset(height:float=0.0,id:int=0)->void:
	y=height
	floor_y=height
	vy=0.0
	grounded=true
	support_id=id
	landing_speed=0.0
	coyote_left=COYOTE_SECONDS

func can_jump()->bool:
	return grounded or coyote_left>EPS

func step(dt:float,samples:Array,jump:bool=false,fast_fall:bool=false)->void:
	assert(dt>0.0)
	landing_speed=0.0
	var y0:=y
	var v0:=vy
	if jump and can_jump():
		coyote_left=0.0
		v0=LAUNCH
		grounded=false
		support_id=-1
	if fast_fall and not grounded:
		coyote_left=0.0
		v0=minf(v0,Motor.SLAM_MIN_VY)
	# An existing support can move smoothly. A newly entered higher
	# surface cannot acquire support merely because X/Z overlap.
	if grounded:
		coyote_left=COYOTE_SECONDS
		# Authoring links permit an explicitly contiguous equal-height ramp
		# seam. Do not set this on side-entry or arbitrary elevated decks.
		for s in samples:
			if int(s.get("continuous_from",-1))==support_id and float(s.exit)>=1.0-EPS:
				if absf(float(s.h0)-y0)<=0.04 and absf(float(s.h1)-y0)<=0.45:
					support_id=int(s.id)
					y=float(s.h1)
					floor_y=y
					vy=0.0
					return
		for s in samples:
			if int(s.id)==support_id and float(s.enter)<=EPS and float(s.exit)>=1.0-EPS:
				# Reject an accidental pooled-node teleport; apply only continuous motion.
				if absf(float(s.h0)-y0)<=0.04 and absf(float(s.h1)-y0)<=0.45:
					y=float(s.h1)
					floor_y=y
					vy=0.0
					return
		grounded=false
		support_id=-1
		v0=0.0
	var gravity := G * (Motor.SLAM_MULTIPLIER if fast_fall else 1.0)
	var end_y:=y0+v0*dt-0.5*gravity*dt*dt
	var best_t:=2.0
	var best_id:=-1
	var best_height:=0.0
	var best_impact:=0.0
	for s in samples:
		var a:=clampf(float(s.enter),0.0,1.0)
		var b:=clampf(float(s.exit),0.0,1.0)
		# No persistent support if the footprint is exited during this tick.
		# The planner must ensure no pass-through deck narrower than one tick.
		if b<1.0-EPS or b-a<=EPS:
			continue
		var h0:=float(s.h0)
		var h1:=float(s.h1)
		var ta:=a*dt
		var tb:=b*dt
		var ga:=y0+v0*ta-0.5*gravity*ta*ta-h0
		var gb:=y0+v0*tb-0.5*gravity*tb*tb-h1
		var surface_v:=(h1-h0)/maxf(tb-ta,EPS)
		if ga < -EPS or gb > EPS or v0-gravity*tb-surface_v>0.0:
			continue
		var lo:=a
		var hi:=b
		# Bounded bisection, only candidate surfaces, fixed physics tick.
		for _i in range(12):
			var mid:=(lo+hi)*0.5
			var t:=mid*dt
			var h:=lerpf(h0,h1,(mid-a)/(b-a))
			var gap:=y0+v0*t-0.5*gravity*t*t-h
			if gap>0.0:
				lo=mid
			else:
				hi=mid
		var hit_t:=hi*dt
		if v0-gravity*hit_t-surface_v>EPS:
			continue
		if hi<best_t-EPS or (absf(hi-best_t)<=EPS and h1>best_height):
			best_t=hi
			best_id=int(s.id)
			best_height=h1
			best_impact=maxf(0.0,surface_v-(v0-gravity*hit_t))
	if best_id>=0:
		y=best_height
		floor_y=y
		vy=0.0
		grounded=true
		support_id=best_id
		landing_speed=best_impact
		coyote_left=COYOTE_SECONDS
	else:
		y=end_y
		vy=v0-gravity*dt
		grounded=false
		support_id=-1
		coyote_left=maxf(0.0,coyote_left-dt)

func assert_contact(visual_sole_y:float)->void:
	if grounded:
		assert(absf(visual_sole_y-floor_y)<=0.035,"Visual sole diverged from support")
