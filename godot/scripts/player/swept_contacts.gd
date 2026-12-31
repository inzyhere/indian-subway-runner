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
