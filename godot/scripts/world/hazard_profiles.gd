extends RefCounted

# Bounds measured from the imported art; dimensions are in virtual route metres.
# Shape lists conservatively bound geometry. Each offset is local to its obstacle.
const TRAIN_MODEL := "res://assets/models/rail_island/vande-bharat-whiteblue-mobile.glb"
const TRAIN_HALF_DEPTH := 7.82
const TRAIN_HALF_WIDTH := 1.117
const TRAIN_RAIL_TOP := 0.34
const TRAIN_TOP := 3.238
const METRO_MODEL := "res://assets/models/rail_island/dmrc-rs1-mobile.glb"
const METRO_HALF_DEPTH := 7.3525
const METRO_HALF_WIDTH := 1.096
# Metro wheel tread minimum = 0.072106 source metres * .68.
const METRO_BASE_Y := 0.291
const METRO_TOP := 3.052
const LOW_HALF_DEPTH := 0.35
const HIGH_HALF_DEPTH := 0.30

static func half_depth(kind: String) -> float:
	match kind:
		"train": return TRAIN_HALF_DEPTH
		"metro": return METRO_HALF_DEPTH
		"high": return HIGH_HALF_DEPTH
	return LOW_HALF_DEPTH

static func volumes(kind: String) -> Array[Dictionary]:
	if kind == "train":
		return [{"x": 0.0, "width": TRAIN_HALF_WIDTH, "depth": TRAIN_HALF_DEPTH, "bottom": 0.0, "top": TRAIN_TOP}]
	if kind == "metro":
		return [{"x": 0.0, "width": METRO_HALF_WIDTH, "depth": METRO_HALF_DEPTH, "bottom": 0.0, "top": METRO_TOP}]
	if kind == "high":
		# Centre luggage/beam, plus separate posts with full vertical footprint.
		return [
			{"x": 0.0, "width": 0.99, "depth": 0.30, "bottom": 1.145, "top": 2.16},
			{"x": -0.94, "width": 0.15, "depth": 0.20, "bottom": 0.0, "top": 2.16},
			{"x": 0.94, "width": 0.15, "depth": 0.20, "bottom": 0.0, "top": 2.16}
		]
	return [{"x": 0.0, "width": 0.96, "depth": LOW_HALF_DEPTH, "bottom": 0.0, "top": 0.82}]

static func is_train(kind: String) -> bool:
	return kind in ["train", "metro"]

static func rail_vehicle_model(kind: String) -> String:
	return METRO_MODEL if kind == "metro" else TRAIN_MODEL

static func rail_vehicle_base(kind: String) -> float:
	return METRO_BASE_Y if kind == "metro" else TRAIN_RAIL_TOP
