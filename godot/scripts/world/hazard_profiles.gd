extends RefCounted

# Bounds measured from the imported art; dimensions are in virtual route metres.
# Shape lists conservatively bound geometry. Each offset is local to its obstacle.
const TRAIN_MODEL := "res://assets/models/rail_island/vande-bharat-whiteblue-mobile.glb"
const TRAIN_HALF_DEPTH := 7.82
const TRAIN_HALF_WIDTH := 1.117
const TRAIN_RAIL_TOP := preload("res://scripts/world/rail_datum.gd").TOP
const TRAIN_TOP := 3.238
const METRO_MODEL := "res://assets/models/rail_island/dmrc-rs1-mobile.glb"
const METRO_HALF_DEPTH := 7.3525
const METRO_HALF_WIDTH := 1.096
# All curated rolling-stock assets have a zero-based tread plane.
const METRO_BASE_Y := TRAIN_RAIL_TOP
const METRO_TOP := 3.052
const ENGINE_MODEL := "res://assets/models/rail_island/wap7-arcade.glb"
const DIESEL_MODEL := "res://assets/models/rail_island/wdm2-arcade.glb"
const COACH_MODEL := "res://assets/models/rail_island/icf-arcade.glb"
const LHB_MODEL := "res://assets/models/rail_island/lhb-arcade.glb"
const ENGINE_HALF_DEPTH := 4.8
const CONSIST_HALF_DEPTH := 22.62
const ROLLING_WIDTH := 1.07
const ROLLING_TOP := 3.16
const COACH_HALF_DEPTH := 7.0
const COACH_HALF_WIDTH := 1.08
const COACH_TOP := 3.2
const LOW_HALF_DEPTH := 0.35
const HIGH_HALF_DEPTH := 0.30

static func half_depth(kind: String) -> float:
	match kind:
		"train": return TRAIN_HALF_DEPTH
		"metro": return METRO_HALF_DEPTH
		"engine": return ENGINE_HALF_DEPTH
		"consist": return CONSIST_HALF_DEPTH
		"coach","ramp_coach","moving_coach": return COACH_HALF_DEPTH
		"bridge_consist": return CONSIST_HALF_DEPTH
		"high": return HIGH_HALF_DEPTH
	return LOW_HALF_DEPTH

static func volumes(kind: String) -> Array[Dictionary]:
	if kind in ["coach","ramp_coach","moving_coach"]:
		return [{"x":0.0,"width":COACH_HALF_WIDTH,"depth":COACH_HALF_DEPTH,"bottom":0.0,"top":COACH_TOP-0.12}]
	if kind == "train":
		return [{"x": 0.0, "width": TRAIN_HALF_WIDTH, "depth": TRAIN_HALF_DEPTH, "bottom": 0.0, "top": TRAIN_TOP}]
	if kind == "metro":
		return [{"x": 0.0, "width": METRO_HALF_WIDTH, "depth": METRO_HALF_DEPTH, "bottom": 0.0, "top": METRO_TOP}]
	if kind in ["engine","consist"]:
		return [{"x":0.0,"width":ROLLING_WIDTH,"depth":half_depth(kind),"bottom":0.0,"top":ROLLING_TOP}]
	if kind == "high":
		# Centre luggage/beam, plus separate posts with full vertical footprint.
		return [
			{"x": 0.0, "width": 0.99, "depth": 0.30, "bottom": 1.2, "top": 2.27},
			{"x": -0.94, "width": 0.15, "depth": 0.20, "bottom": 0.0, "top": 2.27},
			{"x": 0.94, "width": 0.15, "depth": 0.20, "bottom": 0.0, "top": 2.27}
		]
	return [{"x": 0.0, "width": 0.96, "depth": LOW_HALF_DEPTH, "bottom": 0.0, "top": 1.1}]

static func is_train(kind: String) -> bool:
	return kind in ["train", "metro", "engine", "consist", "coach", "ramp_coach", "moving_coach"]

static func rail_vehicle_model(kind: String) -> String:
	match kind:
		"metro": return METRO_MODEL
		"engine": return ENGINE_MODEL
		"consist": return DIESEL_MODEL
	return TRAIN_MODEL

static func rail_vehicle_base(kind: String) -> float:
	return TRAIN_RAIL_TOP
