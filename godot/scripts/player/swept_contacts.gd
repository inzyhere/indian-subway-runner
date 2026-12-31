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
