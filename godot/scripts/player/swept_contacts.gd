extends RefCounted

## Linear segment vs expanded AABB. Returns contact time, or INF for a miss.
## The caller uses a conservative envelope for changing vertical poses.
static func interval(p0: Vector3, p1: Vector3, low: Vector3, high: Vector3) -> float:
	var enter := 0.0
	var exit := 1.0
	for axis in range(3):
		var d: float = p1[axis] - p0[axis]
		if absf(d) < 0.000001:
			if p0[axis] < low[axis] or p0[axis] > high[axis]:
				return INF
			continue
		var a: float = (low[axis] - p0[axis]) / d
		var b: float = (high[axis] - p0[axis]) / d
		enter = maxf(enter, minf(a,b))
		exit = minf(exit, maxf(a,b))
		if enter > exit:
			return INF
	return enter

## Relative feet pose. Each interval uses actual X and relative obstacle motion,
## never requested lane index. Floor collision and overhead are separate.
static func solid(p0: Vector3, p1: Vector3, half_width: float, half_depth: float, bottom: float, top: float, body_height: float) -> float:
	return interval(p0, p1, Vector3(-half_width - 0.31, bottom - body_height, -half_depth-0.29), Vector3(half_width+0.31,top,half_depth+0.29))

## Detailed terminal-contact query. Returns time, outward normal and the
## depth of an exceptional initial overlap (normally zero). This mirrors the
## lightweight interval() test, so terminal and clearance decisions agree.
static func interval_contact(p0:Vector3,p1:Vector3,low:Vector3,high:Vector3)->Dictionary:
	var enter:=0.0
	var exit:=1.0
	var normal:=Vector3.ZERO
	for axis in range(3):
		var d:float=p1[axis]-p0[axis]
		if absf(d)<0.000001:
			if p0[axis]<low[axis] or p0[axis]>high[axis]:
				return {}
			continue
		var a:float=(low[axis]-p0[axis])/d
		var b:float=(high[axis]-p0[axis])/d
		var first:=minf(a,b)
		if first>=enter:
			enter=first
			normal=Vector3.ZERO
			normal[axis]=-1.0 if d>0.0 else 1.0
		exit=minf(exit,maxf(a,b))
		if enter>exit:
			return {}
	var depth:=0.0
	if normal==Vector3.ZERO:
		# Pooled/test placements can start overlapped. Use the nearest
		# expanded face for stable deterministic depenetration.
		depth=INF
		for axis in range(3):
			for side in [-1,1]:
				var dist:float=p0[axis]-low[axis] if side<0 else high[axis]-p0[axis]
				if dist<depth:
					depth=dist
					normal=Vector3.ZERO
					normal[axis]=float(side)
		depth=maxf(0.0,depth)
	return {"time":enter,"normal":normal,"depth":depth}

## Classify the actual entry face, not a lane command or obstacle's broadphase.
## Corners/rear/front and initial overlaps remain solid; only a clean inward
## lateral contact well inside the longitudinal body may cause a stumble.
static func train_side_entry(detail:Dictionary,p0:Vector3,p1:Vector3,half_depth:float)->bool:
	if detail.is_empty():
		return false
	var n:Vector3=detail["normal"]
	if absf(n.x)<0.9 or float(detail["depth"])>0.001 or (p1.x-p0.x)*n.x>=-0.001:
		return false
	var t:=clampf(float(detail["time"]),0.0,1.0)
	var z:=lerpf(p0.z,p1.z,t)
	return absf(z)<half_depth-0.35

## Swept side/underside admission for the fictional climbable deck. Heights
## are evaluated at the caller's real two physics endpoints and interpolated
## through the short fixed step. This is a game-space test, not a real rail
## surface model. Do not grant a support or side exemption from below/above.
static func ramp_side_contact(p0:Vector3,p1:Vector3,half_width:float,z_min:float,z_max:float,h0:float,h1:float)->Dictionary:
	var a:=Vector3(p0.x,p0.y-h0,p0.z)
	var b:=Vector3(p1.x,p1.y-h1,p1.z)
	var detail:=interval_contact(a,b,Vector3(-half_width,-1000.0,z_min),Vector3(half_width,-0.10,z_max))
	if detail.is_empty():
		return {}
	var t:=clampf(float(detail["time"]),0.0,1.0)
	var n:Vector3=detail["normal"]
	var z:=lerpf(p0.z,p1.z,t)
	if absf(n.x)>0.9 and float(detail["depth"])<=0.001 and (p1.x-p0.x)*n.x< -0.001 and z>z_min+0.35 and z<z_max-0.35 and lerpf(h0,h1,t)>0.30:
		detail["zone"]="train_side"
	return detail
