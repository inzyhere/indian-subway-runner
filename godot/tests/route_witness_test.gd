extends SceneTree
const Route=preload("res://scripts/world/route_planner.gd")
var failures:=0
func _initialize()->void:
	call_deferred("_run")
func require(ok:bool,message:String)->void:
	if not ok:
		failures+=1
		printerr("FAIL: ",message)
func _run()->void:
	var count:=0
	for speed:float in [18.0,21.0,27.0,31.0,36.0]:
		for lane in range(3):
			for index in range(9):
				for seed_value in range(24):
					var p:=Route.plan_pattern(index,0.0,speed,lane,seed_value)
					require(Route.certify(p),"certificate "+str(p["name"]))
					require(float(p["beat"])>=22.0 and float(p["beat"])<=28.0,"bounded beat spacing")
					count+=1
	func_check_routes()
	var blocked:=Route.plan_pattern(5,0.0,36.0,1)
	blocked["hazards"].append({"kind":"coach","lane":1,"at":11.0,"move_speed":0.0,"activation":0.0})
	require(not Route.certify(blocked),"blocked witness rejects macro")
	var a:=Route.plan_pattern(0,0.0,36.0,1,42)
	require(a["hazards"].size()==5 and a["hazards"][0]["kind"]=="ramp_coach","center ramp and both long roof paths")
	require(bool(a["hazards"][0]["link_next"]) and bool(a["hazards"][1]["link_next"]),"chain links explicitly authored")
	var bridge:=Route.plan_pattern(1,0.0,36.0,2,42)
	require(bridge["hazards"][0]["kind"]=="bridge_consist" and bridge["hazards"][0]["lane"]!=bridge["entry_lane"] and bridge["entry_lane"]==bridge["exit_lane"],"every repeated bridge leaves a standing ground witness")
	bridge["hazards"][0]["lane"]=bridge["entry_lane"]
	require(not Route.certify(bridge),"rejects forced bridge that would strike overhead")
	var ramp:Dictionary=a["hazards"][0]
	var ramp_window:=Route.encounter(ramp)
	require(ramp_window.x<float(ramp["at"])-12.5 and ramp_window.x>1.0+Route.SWITCH_DISTANCE,"ramp toe certified with reaction room")
	var moving:=Route.plan_pattern(2,0.0,36.0,1,42)["hazards"][0] as Dictionary
	require(float(moving["move_speed"])>=12.0 and float(moving["move_speed"])<=18.0,"actual approaching speed")
	var window:=Route.encounter(moving)
	require(window.x>20.0 and window.y<60.0,"conservative approach window")
	print("route_witness_test failures=",failures," certificates=",count," sequences=24x40")
	quit(0 if failures==0 else 1)
func func_check_routes()->void:
	for seed_value in range(24):
		var r:=Route.new()
		var same:=Route.new()
		r.reset(seed_value)
		same.reset(seed_value)
		var previous_end:=Route.FIRST_CENTER
		var previous_lane:=1
		for i in range(40):
			var row:=r.peek()
			var ready_at:=float(row["start"])-Route.ready_lookahead(row)
			require(r.pop_ready(ready_at-.001).is_empty(),"no early publication")
			var speed:=18.0+18.0*absf(sin(float(i)*.27))
			var wave:=r.pop_ready(ready_at,speed)
			require(wave==same.pop_ready(ready_at,speed),"seeded descriptors reproducible")
			require(absf(float(wave["start"])-previous_end)<.001,"no macro gaps")
			require(int(wave["entry_lane"])==previous_lane,"continuous ground witness")
			require(Route.certify(wave),"variable speed macro certified")
			previous_end=float(wave["end"])
			previous_lane=int(wave["exit_lane"])
