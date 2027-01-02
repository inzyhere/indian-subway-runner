extends RefCounted
## Conservative thermal/frame-pressure fallback, visual quality only.
## Runs on actual Android Mobile renderer; never influences route or physics.
var scale:=0.90
var shadow_distance:=40.0
var preset:="medium"
var _ceiling:=0.90
var _shadow_ceiling:=40.0
var _window:=0.0
var _frames:=0
var _slow:=0
var _bad_windows:=0
var _good_windows:=0
var _settle:=5.0
func set_preset(value:String)->void:
	preset=value if value in ["low","medium","high"] else "medium"
	match preset:
		"low":
			_ceiling=.75
			_shadow_ceiling=35.0
		"high":
			_ceiling=1.0
			_shadow_ceiling=45.0
		_:
			_ceiling=.90
			_shadow_ceiling=40.0
	scale=_ceiling
	shadow_distance=_shadow_ceiling
	reset()

func reset()->void:
	_window=0
	_frames=0
	_slow=0
	_bad_windows=0
	_good_windows=0
	_settle=5
func observe(dt:float)->bool:
	if dt<=0.0 or dt>.20:
		return false
	if _settle>0.0:
		_settle-=dt
		return false
	_window+=dt
	_frames+=1
	if dt>.019:
		_slow+=1
	if _window<2.0:
		return false
	var ratio:=float(_slow)/maxf(1.0,float(_frames))
	_window=0
	_frames=0
	_slow=0
	_bad_windows=_bad_windows+1 if ratio>.24 else 0
	_good_windows=_good_windows+1 if ratio<.03 else 0
	if _bad_windows>=2:
		_bad_windows=0
		_good_windows=0
		if scale>.901:
			scale=.90
			return true
		if scale>.851:
			scale=.85
			return true
		# Below .85, preserve texture sampling/silhouettes by sacrificing
		# distant soft shadow coverage before the next resolution tier.
		if shadow_distance>35.0:
			shadow_distance=35.0
			return true
		if scale>.801:
			scale=.80
			return true
		if scale>.751:
			scale=.75
			return true
		if scale>.671:
			scale=.67
			return true
	if _good_windows>=10:
		_good_windows=0
		# Rebuild crisp 3D sampling first. Shadow-distance restoration is
		# last so a recovering device does not trade detail for far shadows.
		if scale<_ceiling-.001:
			scale=minf(_ceiling,.75 if scale<.749 else scale+.05)
			return true
		if shadow_distance<_shadow_ceiling:
			shadow_distance=_shadow_ceiling
			return true
	return false
