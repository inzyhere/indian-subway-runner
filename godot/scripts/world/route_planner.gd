extends RefCounted
## Authored virtual arcade beat patterns. +distance corresponds to scrolling
## world +Z. One authoritative distance cursor; only trains add own motion.
const Rhythm=preload("res://scripts/world/route_rhythm.gd")
const RunGeneration=preload("res://scripts/world/run_generation.gd")
const IntroCourse=preload("res://scripts/world/intro_course.gd")
const RoofCourse=preload("res://scripts/world/roof_course.gd")
const Profiles=preload("res://scripts/world/hazard_profiles.gd")
const LANES := [-2.6,0.0,2.6]
const ROOF_Y:=3.2
const COACH_HALF:=7.0
const MIN_SPEED:=18.0
const MAX_SPEED:=36.0
const MAX_ROUTE_SPEED:=36.0
const LOOKAHEAD:=126.0
const VISIBLE_HORIZON:=92.0
const WARM_MARGIN:=20.0
const FIRST_CENTER:=92.0
const TRAIL_OFFSETS:=[-14.0,-9.0,-4.0,1.0,6.0]
const MAX_APPROACH_RATIO:=1.85
const BODY_RADIUS:=0.36
const ROLL_HEIGHT:=1.10
const JUMP_VELOCITY:=10.8
const GRAVITY:=34.0
const ACTION_PAD:=0.12
const SWITCH_DISTANCE:=MAX_SPEED*0.39
const MOVING_SEP:=60.0
const MOVING_MIN:=12.0
const MOVING_MAX:=18.0
var _seed:=1
var _index:=0
var _next_start:=FIRST_CENTER
var _prior_lane:=1
var _pending:Dictionary={}
var _showcase:=false
var _bag:Array[int]=[]
var _previous_pattern:=-1
var fixed_course := false
var event_mode:=""
var connector_count:=0

func reset(seed_value:int,first_start:float=FIRST_CENTER,showcase:bool=false)->void:
	_seed=seed_value
	_index=0
	_next_start=maxf(FIRST_CENTER,first_start)
	_prior_lane=1
	_showcase=showcase
	_previous_pattern=-1
	_bag.clear()
	connector_count=0
	_pending=_make_next(MIN_SPEED)

func peek()->Dictionary:
	return _pending.duplicate(true)

static func ready_lookahead(_wave:Dictionary)->float:
	return LOOKAHEAD

func is_ready(distance:float)->bool:
	return not _pending.is_empty() and distance+ready_lookahead(_pending)>=float(_pending["start"])

func pop_ready(distance:float,speed:float=MIN_SPEED)->Dictionary:
	if not is_ready(distance): return {}
	var out:=_pending
	commit_ready(speed,true)
	return out

func commit_ready(speed:float,accepted:bool)->void:
	# No cursor or exit-lane advance until the runtime either atomically
	# reserves/publishes the entire macro, or commits a clear connector.
	_next_start=float(_pending["end"])
	if accepted:
		_prior_lane=int(_pending["exit_lane"])
		_previous_pattern=int(_pending.get("family",-1))
	else:
		connector_count+=1
	_index+=1
	_pending=_make_next(speed)

func _make_next(speed:float)->Dictionary:
	var pattern_id:=posmod(_index,9)
	if not _showcase:
		var offset:=posmod(_index,9)
		if offset==0:
			_bag=Rhythm.order(_seed,int(_index/9),_previous_pattern)
		pattern_id=_bag[offset]
	var family := pattern_id
	if not _showcase:
		pattern_id=Rhythm.variant(_seed,_index,family)
	# The daily and friend courses cannot change shape with individual scores.
	var pace := clampf(speed,MIN_SPEED,MAX_SPEED)
	if fixed_course: pace=clampf(MIN_SPEED + _next_start/180.0,MIN_SPEED,MAX_SPEED)
	var p:=plan_pattern(_index,_next_start,pace,_prior_lane,_seed,-1 if _showcase else pattern_id)
	if not _showcase and event_mode in ["gantry","monsoon"] and _index%3==1:
		p=event_pattern(event_mode,_index,_next_start,pace,_prior_lane)
	if not _showcase: _rewards(p,family)
	if not certify(p):
		push_warning("Certified route rejected; using clear connector")
		p=_initial(_next_start,beat_spacing(speed),_prior_lane,"Safe connector",1)
		p["index"]=_index
		pattern_id=-1
	p["family"]=family
	p["pattern_id"]=pattern_id
	return p

static func beat_spacing(speed:float)->float:
	return lerpf(28.0,22.0,clampf((speed-MIN_SPEED)/(MAX_SPEED-MIN_SPEED),0.0,1.0))

static func _bridge(start:float,b:float,prior:int,parity:int)->Dictionary:
	var p:=_initial(start,b,prior,"Bridge junction",4)
	var center:=start+42.0
	p["end"]=start+84.0
	# The bridge deck is an optional parkour/reward route, never the
	# mandatory witness. A prior same-lane consist made every second
	# bridge an unavoidable overhead hit for the standing route witness.
	var bridge_lane:=_neighbor(prior,parity)
	var blocked_lane:=_other(prior,bridge_lane)
	p["bridge_demo"]={"lane":bridge_lane,"enter":start+1.0,"exit_lane":prior,"exit":center+33.0}
	p["hazards"].append(_event("bridge_consist",bridge_lane,center))
	p["hazards"].append(_event("low",blocked_lane,center))
	for offset in [-21,-16,-11,9,14,19,25]:
		p["pickups"].append(_pickup("coin",float(LANES[bridge_lane]),center+float(offset),RoofCourse.height_at(float(offset))+.95,"roof"))
	for offset in [-3,0,3]:
		p["pickups"].append(_pickup("coin",float(LANES[bridge_lane]),center+float(offset),RoofCourse.BRIDGE_HEIGHT+.95,"bridge"))
	_coins(p["pickups"],prior,center-20.0)
	_coins(p["pickups"],prior,center+20.0)
	return p

static func plan_pattern(index:int,start:float,speed:float,prior_lane:int,seed_value:int=1,pattern_override:int=-1)->Dictionary:
	var b:=beat_spacing(speed)
	var parity:=posmod(seed_value+index*5,84) if pattern_override<0 else RunGeneration.draw(seed_value,71,index,0,84)
	var p:Dictionary
	match (posmod(index,9) if pattern_override<0 else pattern_override):
		0: p=_pattern_a(start,b,prior_lane,parity,speed)
		1: p=_bridge(start,b,prior_lane,parity)
		2: p=_pattern_b(start,b,prior_lane,parity)
		3: p=_pattern_c(start,b,prior_lane,parity)
		4: p=_pattern_d(start,b,prior_lane,parity)
		5: p=_pattern_e(start,b,prior_lane)
		6: p=_pattern_f(start,b,prior_lane)
		7: p=_pattern_g(start,b,prior_lane,parity)
		9,10,11,12,13,14: p=_alternate(pattern_override,start,b,prior_lane,parity)
		_: p=_pattern_h(start,b,prior_lane,parity)
	p["index"]=index
	if (index%18!=0 if pattern_override<0 else int(index/9)%2!=0) and String(p["name"]).begins_with("A"):
		for i in range(p["pickups"].size()-1,-1,-1):
			if p["pickups"][i]["kind"]=="gift":
				p["pickups"].remove_at(i)
	# Mark explicitly linked 0.5m coach seams. No side joins or snap-ups.
	for h in p["hazards"]:
		if String(h["kind"]) not in ["coach","ramp_coach"]:
			continue
		for next in p["hazards"]:
			if String(next["kind"])=="coach" and int(next["lane"])==int(h["lane"]) and absf(float(next["at"])-float(h["at"])-14.5)<.001:
				h["link_next"]=true
				next["link_prev_at"]=float(h["at"])
	return p

static func _event(kind: String, lane: int, distance: float, move_speed: float = 0.0, activation: float = 0.0) -> Dictionary:
	return {"kind":kind,"lane":lane,"at":distance,"move_speed":move_speed,"activation":activation}

static func _pickup(kind: String, lane_x: float, distance: float, height: float,surface:String="") -> Dictionary:
	return {"kind":kind,"x":lane_x,"at":distance,"y":height,"surface":surface if not surface.is_empty() else ("roof" if height>3.0 else "ground")}

static func _coins(out: Array, lane: int, center: float, roof: bool = false) -> void:
	for i in range(5):
		out.append(_pickup("coin", float(LANES[lane]), center+float(i-2)*1.6, (ROOF_Y if roof else 0.0)+0.85))

static func _gate(out: Array, safe: int, at: float, alternate: bool) -> void:
	for lane in range(3):
		if lane != safe:
			out.append(_event("high" if (lane+int(alternate))%2==0 else "low",lane,at))

static func _switch(witness: Array, to_lane: int, start: float) -> void:
	witness.append({"action":"switch","lane":to_lane,"at":start})

static func _skill(witness: Array, action: String, lane: int, center: float) -> void:
	witness.append({"action":action,"lane":lane,"at":center})

static func _neighbor(lane: int, parity: int) -> int:
	return 1 if lane != 1 else (0 if parity%2==0 else 2)

static func _other(a: int,b: int) -> int:
	return 3-a-b

static func _initial(start: float, beat: float, prior_lane: int, name: String, n: int) -> Dictionary:
	return {"name":name, "start":start,"end":start+float(n)*beat,"beat":beat,"entry_lane":prior_lane,"exit_lane":prior_lane,
		"hazards":[],"pickups":[],"witness":[]}

static func _pattern_a(start: float,b: float, prior: int, parity: int,speed: float) -> Dictionary:
	var p := _initial(start,b,prior,"A Roof-chain",3)
	var safe := prior if prior!=1 else _neighbor(1,parity)
	if safe!=prior:
		_switch(p["witness"],safe,start+1.0)
	p["exit_lane"]=safe
	var side := _other(1,safe)
	var first := start+b+6.5
	var second:=first+14.5
	var third:=second+14.5
	p["end"]=maxf(float(p["end"]),third+9.0+13.0)
	p["parkour"]={"launch":second-4.0,"from_lane":1,"to_lane":side,"exit_after":third+10.0,"exit_lane":safe}
	p["hazards"].append(_event("ramp_coach",1,first))
	p["hazards"].append(_event("coach",1,second))
	p["hazards"].append(_event("coach",1,third))
	# Two joined coaches form a receiving roof long enough for the 36 m/s jump.
	p["hazards"].append(_event("coach",side,second+2.0))
	p["hazards"].append(_event("coach",side,third+2.0))
	_coins(p["pickups"],1,first,true)
	_coins(p["pickups"],1,second-3.0,true)
	# Coin arc is visual guidance; pickups use the real current-position test.
	var launch := second-4.0
	var flight := 2.0*JUMP_VELOCITY/GRAVITY
	for i in range(1,8):
		var t:=float(i)/8.0*flight
		var x:=lerpf(float(LANES[1]),float(LANES[side]),clampf(t/0.15,0.0,1.0))
		var y:=ROOF_Y+0.85+JUMP_VELOCITY*t-0.5*GRAVITY*t*t
		p["pickups"].append(_pickup("coin",x,launch+speed*t,y))
	_coins(p["pickups"],side,third+2.0,true)
	_coins(p["pickups"],safe,start+b*0.5)
	_coins(p["pickups"],safe,start+b*1.5)
	_coins(p["pickups"],safe,start+b*2.5)
	p["pickups"].append(_pickup("gift",float(LANES[side]),third+4.0,ROOF_Y+0.85))
	return p

static func _pattern_b(start: float,b: float,prior: int,parity: int) -> Dictionary:
	var p := _initial(start,b,prior,"B Triple-choice",3)
	if prior!=1:
		_switch(p["witness"],1,start+1.0)
	p["exit_lane"]=1
	var moving_lane := 0 if parity%2==0 else 2
	p["hazards"].append(_event("moving_coach",moving_lane,start+MOVING_SEP,MOVING_MIN+float(parity%7),start))
	var center:=start+1.5*b
	p["hazards"].append(_event("low",1,center))
	var flank:=_other(moving_lane,1)
	p["hazards"].append(_event("high",flank,center))
	if prior!=flank:
		p["hazards"].append(_event("low",flank,start+0.5*b))
	p["hazards"].append(_event("low",flank,start+2.5*b))
	_skill(p["witness"],"jump",1,center)
	_coins(p["pickups"],1,start+b*0.4)
	_coins(p["pickups"],1,start+b*2.55)
	return p

static func _pattern_c(start: float,b: float,prior: int,parity: int) -> Dictionary:
	var p := _initial(start,b,prior,"C Slalom and rooftop reward",3)
	var next:=_neighbor(prior,parity)
	var risky:=_other(prior,next)
	var a:=start+b*0.5
	var c:=start+b*1.5
	# Risky lane contains a long ramp coach, omit gate in that lane.
	p["hazards"].append(_event("low",next,a))
	p["hazards"].append(_event("ramp_coach",risky,c))
	p["hazards"].append(_event("high",prior,c))
	p["hazards"].append(_event("coach",risky,c+14.5))
	_switch(p["witness"],next,a+1.7)
	p["exit_lane"]=next
	_coins(p["pickups"],prior,a)
	_coins(p["pickups"],next,c)
	_coins(p["pickups"],next,start+b*2.50)
	p["pickups"].append(_pickup("magnet",float(LANES[risky]),c+14.5,ROOF_Y+0.85))
	return p

static func _pattern_d(start: float,b: float,prior: int,parity: int) -> Dictionary:
	var p := _initial(start,b,prior,"D Zig-zag gates",3)
	var safe:=prior
	for i in range(3):
		var center:=start+b*(float(i)+0.5)
		if i>0:
			safe=_neighbor(safe,parity+i)
			_switch(p["witness"],safe,center-b+1.7)
		_gate(p["hazards"],safe,center,i%2==0)
		_coins(p["pickups"],safe,center)
	p["exit_lane"]=safe
	return p

static func _pattern_e(start: float,b: float,prior: int) -> Dictionary:
	var p := _initial(start,b,prior,"E Train alley",1)
	var middle:=start+b*0.5
	for lane in range(3):
		if lane!=prior:
			p["hazards"].append(_event("engine" if lane%2==0 else "coach",lane,middle))
	_coins(p["pickups"],prior,middle)
	return p

static func _pattern_f(start: float,b: float,prior: int) -> Dictionary:
	var p := _initial(start,b,prior,"F Jump then slide",3)
	var a:=start+b*0.8
	var c:=start+b*2.4
	p["hazards"].append(_event("low",prior,a))
	p["hazards"].append(_event("high",prior,c))
	_skill(p["witness"],"jump",prior,a)
	_skill(p["witness"],"roll",prior,c)
	for lane in range(3):
		if lane!=prior:
			p["hazards"].append(_event("high",lane,a))
			p["hazards"].append(_event("low",lane,c))
			p["hazards"].append(_event("coach",lane,start+b*1.6))
	_coins(p["pickups"],prior,start+b*1.6)
	return p

static func _pattern_g(start: float,b: float,prior: int,parity: int) -> Dictionary:
	var p := _initial(start,b,prior,"G Oncoming roof escape",3)
	var safe:=prior if prior!=1 else _neighbor(1,parity)
	if safe!=prior:
		_switch(p["witness"],safe,start+1.0)
	p["exit_lane"]=safe
	var risky:=_other(1,safe)
	p["hazards"].append(_event("moving_coach",1,start+MOVING_SEP,MOVING_MIN+float(parity%7),start))
	# Adjacent stationary roof extends across the bounded approaching window.
	var center:=start+b*0.8
	p["hazards"].append(_event("ramp_coach",risky,center))
	p["hazards"].append(_event("coach",risky,center+14.5))
	p["hazards"].append(_event("coach",risky,center+29.0))
	for i in range(3):
		_coins(p["pickups"],safe,start+b*(float(i)+0.5))
	_coins(p["pickups"],risky,center+14.5,true)
	p["pickups"].append(_pickup("magnet",float(LANES[risky]),center+29.0,ROOF_Y+0.85))
	return p

static func _pattern_h(start: float,b: float,prior: int,parity: int) -> Dictionary:
	var p := _initial(start,b,prior,"H Alternate ladder",3)
	var ramp_lane:=_neighbor(prior,parity)
	var flank:=_other(prior,ramp_lane)
	var center:=start+b*1.1
	p["hazards"].append(_event("ramp_coach",ramp_lane,center))
	p["hazards"].append(_event("coach",ramp_lane,center+14.5))
	p["hazards"].append(_event("low",flank,start+b*0.5))
	p["hazards"].append(_event("high",flank,start+b*1.5))
	p["hazards"].append(_event("low",flank,start+b*2.5))
	for i in range(3):
		_coins(p["pickups"],prior,start+b*(float(i)+0.5))
	_coins(p["pickups"],ramp_lane,center,true)
	_coins(p["pickups"],ramp_lane,center+14.5,true)
	p["pickups"].append(_pickup("gift",float(LANES[ramp_lane]),center+17.0,ROOF_Y+0.85))
	return p

static func hazard_half(kind: String) -> float:
	return Profiles.half_depth(kind)+BODY_RADIUS+ACTION_PAD

static func encounter(hazard: Dictionary) -> Vector2:
	var d:=float(hazard["at"])
	var half:=hazard_half(String(hazard["kind"]))
	if hazard["kind"]=="ramp_coach":
		# The climb starts 5.54m before its body. Side entry from below
		# can hit the ramp, so include that actual footprint in proof.
		var ramp_run:=ROOF_Y/tan(PI/6.0)
		return Vector2(d-half-ramp_run,d+half)
	if hazard["kind"]=="moving_coach":
		var origin:=float(hazard["activation"])
		# v/(v+u) is bounded for every allowed forward speed, even if v varies.
		var separation:=d-origin
		# Include trigger quantization and one physics tick.
		return Vector2(origin+0.50*(separation-half)-0.8,origin+0.75*(separation+half)+0.8)
	return Vector2(d-half,d+half)

static func _overlap(a: Vector2,b: Vector2) -> bool:
	return a.x<=b.y and b.x<=a.y

static func certify(p: Dictionary) -> bool:
	var windows: Array[Dictionary] = []
	var cursor:=float(p["start"])
	var lane:=int(p["entry_lane"])
	for w in p["witness"]:
		if w["action"]!="switch":
			continue
		var at:=float(w["at"])
		var target:=int(w["lane"])
		if at<cursor or abs(target-lane)!=1:
			return false
		windows.append({"span":Vector2(cursor,at),"lanes":[lane],"switch":false})
		windows.append({"span":Vector2(at,at+SWITCH_DISTANCE),"lanes":[lane,target],"switch":true})
		cursor=at+SWITCH_DISTANCE
		lane=target
	if lane!=int(p["exit_lane"]) or cursor>float(p["end"]):
		return false
	windows.append({"span":Vector2(cursor,float(p["end"])),"lanes":[lane],"switch":false})
	for h in p["hazards"]:
		if h["kind"]=="bridge_consist":
			# Ground witness cannot share the consist lane and cannot jump
			# into the overhead deck. The separate optional roof route keeps
			# its dedicated actual fixed-step bridge traversal test.
			if int(h["lane"])==int(p["entry_lane"]) or int(p["entry_lane"])!=int(p["exit_lane"]) or not p["witness"].is_empty():
				return false
			if RoofCourse.BRIDGE_HEIGHT-RoofCourse.BRIDGE_THICKNESS<=1.85+ACTION_PAD:
				return false
			var center:=float(h["at"])
			if center-RoofCourse.COURSE_HALF<float(p["start"]) or center+RoofCourse.COURSE_HALF>float(p["end"]):
				return false
			continue
		var span:=encounter(h)
		if span.x<float(p["start"]) or span.y>float(p["end"]):
			return false
		for window in windows:
			if not window["lanes"].has(int(h["lane"])) or not _overlap(window["span"],span):
				continue
			if window["switch"]:
				return false
			var valid:=false
			for w in p["witness"]:
				var same:=int(w["lane"])==int(h["lane"]) and absf(float(w["at"])-float(h["at"]))<0.001
				if not same:
					continue
				if w["action"]=="jump" and h["kind"]=="low":
					# At the slowest speed the interval consumes most air time.
					var dt:=hazard_half("low")/MIN_SPEED
					var apex:=JUMP_VELOCITY*JUMP_VELOCITY/(2.0*GRAVITY)
					valid=apex-0.5*GRAVITY*dt*dt>1.1+ACTION_PAD
					valid=valid and float(w["at"])-MAX_SPEED*JUMP_VELOCITY/GRAVITY>=float(p["start"])
					valid=valid and float(w["at"])+MAX_SPEED*JUMP_VELOCITY/GRAVITY<=float(p["end"])
				if w["action"]=="roll" and h["kind"]=="high":
					valid=ROLL_HEIGHT<1.2 and hazard_half("high")/MIN_SPEED<0.65/2.0
					valid=valid and float(w["at"])-MAX_SPEED*0.325>=float(p["start"])
					valid=valid and float(w["at"])+MAX_SPEED*0.325<=float(p["end"])
			if not valid:
				return false
	# Distinct mandatory actions in the same lane may not consume the same time.
	var previous_end:=float(p["start"])
	for w in p["witness"]:
		if w["action"]=="switch":
			continue
		var radius:=MAX_SPEED*(0.325 if w["action"]=="roll" else JUMP_VELOCITY/GRAVITY)
		if float(w["at"])-radius<previous_end:
			return false
		previous_end=float(w["at"])+radius
	return true

# A bounded set of new obstacle arrangements. All use the same geometric
# verifier, pooled meshes and actual 60 Hz input witnesses as the other waves.
static func _alternate(id:int, start:float, b:float, prior:int, parity:int) -> Dictionary:
	var p := _initial(start,b,prior,["Crossing","Return","Freight","Island","Underpass","Hops"][id-9],3)
	var near := _neighbor(prior,parity)
	var far := _other(prior,near)
	var mid := start + 1.5 * b
	var first := mid - b
	var last := mid + b
	match id:
		9,10:
			var end := _neighbor(near,parity+1) if id == 9 else prior
			_gate(p.hazards,prior,first,false)
			_switch(p.witness,near,first+1.9)
			p.hazards.append(_event("engine",far,mid))
			p.hazards.append(_event("high",prior,mid))
			_switch(p.witness,end,mid+5.6)
			_gate(p.hazards,end,last,true)
			p.exit_lane = end
			_coins(p.pickups,prior,first)
			_coins(p.pickups,near,mid)
			_coins(p.pickups,end,last)
		11,12:
			p.hazards.append(_event("train",far,mid))
			p.hazards.append(_event("metro" if id == 11 else "engine",near,mid))
			var rail := far if id == 11 else near
			p.hazards.append(_event("low",rail,first))
			p.hazards.append(_event("high",rail,last))
			for at in [first,mid,last]: _coins(p.pickups,prior,at)
		13,14:
			for i in range(2):
				var at := start + b * (0.8 + 1.6 * i)
				var high := (id == 13 and i == 0)
				p.hazards.append(_event("high" if high else "low",prior,at))
				_skill(p.witness,"roll" if high else "jump",prior,at)
				p.hazards.append(_event("low" if high else "high",near,at))
				if high: _coins(p.pickups,prior,at)
			p.hazards.append(_event("train",far,mid))
			_coins(p.pickups,prior,mid)
	return p

func _rewards(p:Dictionary, family:int) -> void:
	# Powers used to exist in the inventory with no normal course placement.
	# Put them on the proven line away from jumps, never inside stock.
	var at := float(p.start)
	var lane := int(p.entry_lane)
	var kind := ""
	match family:
		1:
			kind = "boost"
			at += 19.0
		4:
			kind = "shield" # existing score badge
			lane = int(p.exit_lane)
			at = float(p.end) - 6.0
		5:
			kind = "magnet"
			at += float(p.beat) * 0.5
	if not kind.is_empty():
		p.pickups.append(_pickup(kind,LANES[lane],at,0.85))

# Two mandatory, separated beats. The outside lanes remain usable with the
# same gesture. Obstacle volumes and the independent route check stay active.
static func event_pattern(mode:String,index:int,start:float,speed:float,lane:int)->Dictionary:
	var step:=maxf(31.0,beat_spacing(speed)*1.4)
	var p:=_initial(start,step,lane,"Monsoon crossing" if mode=="monsoon" else "Signal sprint",3)
	p.index=index
	for i in range(2):
		var high:bool=(mode=="gantry") if i==0 else (index%2==0)
		var at:=start+step*(i+1)
		for track in range(3):
			p.hazards.append(_event("high" if high else "low",track,at))
		_skill(p.witness,"roll" if high else "jump",lane,at)
		_coins(p.pickups,lane,at-8.0)
	return p
