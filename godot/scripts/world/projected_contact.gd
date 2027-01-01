extends RefCounted
## Render-only projected grounding. A shared small procedural opacity mask is
## created before the run; no external asset or per-frame texture allocation.
const RECEIVER_LAYER := 8 # Visual layer 4: only designated ground/support art.
const TRAIN_LIMIT := 4 # Mobile permits eight decals per mesh; reserve two for people.
const PLAYER_SIZE := Vector3(1.40, .38, 1.16)
const TRAIN_DEPTH := .32
static var _radial: ImageTexture
static var _vehicle: ImageTexture

static func supported() -> bool:
	return RenderingServer.get_current_rendering_method() == "mobile"

static func _make_mask(radial: bool) -> ImageTexture:
	var w := 64
	var h := 64 if radial else 128
	var image := Image.create(w,h,false,Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var p := Vector2((float(x)+.5)/w,(float(y)+.5)/h)*2.0-Vector2.ONE
			var a := 1.0-smoothstep(.12,1.0,p.length()) if radial else (1.0-smoothstep(.30,1.0,absf(p.x)))*(1.0-smoothstep(.82,1.0,absf(p.y)))
			image.set_pixel(x,y,Color(.035,.028,.022,a))
	return ImageTexture.create_from_image(image)

static func make(label:String, size:Vector3, radial:bool, strength:float) -> Decal:
	if radial and _radial==null:
		_radial=_make_mask(true)
	elif not radial and _vehicle==null:
		_vehicle=_make_mask(false)
	var decal:=Decal.new()
	decal.name=label
	decal.size=size
	decal.texture_albedo=_radial if radial else _vehicle
	decal.modulate=Color(1,1,1,strength)
	decal.cull_mask=RECEIVER_LAYER
	# Shallow receiving slab. Prevent projections on vertical coach walls.
	decal.upper_fade=0.0
	decal.lower_fade=0.0
	decal.normal_fade=.55
	decal.distance_fade_enabled=true
	decal.distance_fade_begin=25.0
	decal.distance_fade_length=8.0
	return decal

static func mark_receiver(node:VisualInstance3D) -> void:
	node.layers |= RECEIVER_LAYER

static func receiver_intersects(center:Vector3, size:Vector3, receiver:AABB) -> bool:
	# Both AABBs must be in the same reference frame. The decal volume is
	# centered, not placed with its lower edge on the support surface.
	return AABB(center-size*.5,size).intersects(receiver.grow(.001))

static func clear_cache()->void:
	_radial=null
	_vehicle=null
