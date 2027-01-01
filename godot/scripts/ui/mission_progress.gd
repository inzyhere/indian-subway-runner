extends RefCounted
## Read-only projections of the four existing journal milestones.
## Keep the goals in one place for the home screen, live HUD and mission list.
const GOALS := [
	{"key":"best_distance_m", "title":"Run 1,000 m", "short":"DISTANCE", "target":1000, "icon":"flag"},
	{"key":"best_score", "title":"Score 5,000", "short":"SCORE", "target":5000, "icon":"podium"},
	{"key":"coins_total", "title":"Collect 1,000 lifetime coins", "short":"COINS", "target":1000, "icon":"coin"},
	{"key":"runs", "title":"Complete 10 runs", "short":"RUNS", "target":10, "icon":"reload"},
]

static func completed(data: Dictionary) -> int:
	var count := 0
	for goal in GOALS:
		if int(data.get(goal.key, 0)) >= int(goal.target):
			count += 1
	return count

static func next_live_goal(data: Dictionary) -> Dictionary:
	# A run is counted only by the durable finish transaction.
	for goal in GOALS:
		if goal.key != "runs" and int(data.get(goal.key, 0)) < int(goal.target):
			return goal
	return {}
