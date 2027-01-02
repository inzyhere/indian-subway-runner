extends RefCounted

## Pooled decorative NPCs; they never enter the play corridor or the hazard set.
## No navigation mesh, per-frame instantiation or extra collision bodies.
const VENDOR = preload("res://assets/models/quaternius/vendor.glb")
const WORKER = preload("res://assets/models/quaternius/rail-worker.glb")
const COMMUTER = preload("res://assets/models/quaternius/commuter.glb")
const MAX_ACTIVE := 6
const RailCast=preload("res://scripts/world/rail_cast_catalog.gd")
const VignetteRules=preload("res://scripts/world/rail_vignette_rules.gd")
const RailLife=preload("res://scripts/world/rail_life_stage.gd")
const PLATFORM_Y := 0.52
const NEAR_Z := -52.0
const REAR_Z := 14.0
const WALK_SPEED := 0.72
const WALK_PERIOD := 8.0
const WALK_SPAN := 1.44

var actors: Array[Dictionary] = []
var active_count := 0
var visual_limit:=MAX_ACTIVE
var elapsed := 0.0
var vendor_cue_pending := false
var _legacy_actors:Array[Dictionary]=[]
var _chapter_cast:=""
var _route_cast_active:=false
var _context_cue:=""
var _last_context_at:=-10000.0
var _context_clock:=0.0
var _context_props:Array[Node3D]=[]
var _live_card:Dictionary={}
var _live_remaining:=0.0
var _live_seen:=false

func build(segment: Node3D, slot: int) -> void:
	# The chai counter is installed only in even-numbered chunks.
	if slot % 2 == 0:
		_add(segment, VENDOR, "ChaiVendor", Vector3(5.18, PLATFORM_Y + 0.015, -5.7), -PI / 2.0, "idle", slot)
		_add(segment, WORKER, "PlatformWorker", Vector3(-5.65, PLATFORM_Y + 0.015, 5.5), 0.0, "walk", slot)

	_add(segment, COMMUTER, "CommuterWaiting", Vector3(-5.23, PLATFORM_Y + 0.015, -7.5), PI/2.0, "idle", slot)
	# On the odd station slot the commuter lives on the same platform as
	# the live title, behind both main actors; never steps through their
	# blocking or into the running lanes.
	var walk_pos:=Vector3(5.62,PLATFORM_Y+0.015,8.0) if slot%2==0 else Vector3(-5.20,PLATFORM_Y+0.015,-4.4)
	_add(segment, COMMUTER, "CommuterWalking",walk_pos,0.0,"walk",slot)

## Restore baseline actors if a chapter has no verified contextual cast.
## New actors are loaded only during chapter selection, never from update().
func prepare_route(chapter:String,segments:Array[Node3D],running:bool=false)->bool:
	if running:return false
	if chapter==_chapter_cast and _route_cast_active:return true
	if _legacy_actors.is_empty():_legacy_actors=actors.duplicate()
	if _route_cast_active:
		for prop in _context_props:
			if is_instance_valid(prop):prop.free()
		_context_props.clear()
		for item in actors:
			var actor=item.actor
			if is_instance_valid(actor):actor.free()
	actors=_legacy_actors.duplicate()
	_route_cast_active=false
	_chapter_cast=chapter
	var chosen:=RailCast.cast(chapter,RailCast.available())
	if chosen.is_empty() or segments.size()<13:return false
	_live_card={};_live_remaining=0.0;_live_seen=false
	for card in RailLife.available_cards(chapter):
		if card.get("expansion",false) or card.level=="journey" or card.roles.size()<2:continue
		var present:=true
		for role in card.roles:
			if not chosen.has(role):present=false;break
		if present:_live_card=card;break
	var models:Array[PackedScene]=[]
	for id in chosen:
		var path:=RailCast.model_path(id)
		if not _live_card.is_empty() and _live_card.roles.has(id):path="res://assets/models/v20/npcs/overlays/"+id+".glb"
		var model=load(path) as PackedScene
		if model==null:return false
		models.append(model)
	for item in actors:
		(item.actor as Node3D).hide()
	actors=[]
	for i in range(chosen.size()):
		var id:=chosen[i]
		var segment:=segments[11 if i<2 else 12]
		var base:=Vector3(-5.35 if i%2==0 else 5.55,PLATFORM_Y+0.015,-5.5+float(i%2)*9.0)
		_add(segment,models[i],"RailNPC_"+id,base,PI/2.0 if i%2==0 else -PI/2.0,"seated_idle" if id=="P22" else ("idle" if i%2==0 else "walk"),11+i)
		var item:Dictionary=actors.back()
		item["profile"]=id
		item["gesture_timer"]=0.0
		item["context_seen"]=false
		item["vignette"]={}
		item["group_clip"]=""
		if id.substr(1).to_int()>=33:
			var profile:=RailCast.person(id)
			var clips:Array=profile.get("clips",[])
			var action:="" if clips.size()<4 else String(clips[3])
			if not action.is_empty() and (item.animation as AnimationPlayer).has_animation(action):
				item["regional_action"]=action
				item["regional_cue"]="X%02d"%(chapter.to_int()+13)
		if not _live_card.is_empty() and _live_card.roles.has(id):
			var group_index:int=_live_card.roles.find(id)
			var grouped_actor:=item.actor as Node3D
			grouped_actor.reparent(segments[11],false)
			item.base=Vector3(-6.0,PLATFORM_Y+0.015,-5.0+float(group_index)*1.45)
			item.yaw=PI/2.0 if group_index==0 else PI*.25
			item.clip="seated_idle" if id=="P22" else "idle"
			item.group_clip=String(_live_card.clips[id])
			grouped_actor.position=item.base;grouped_actor.rotation.y=item.yaw
			continue
		# Selected roles use verified original props; no prop-transfer claims.
		var role_prop:Dictionary={"P01":"luggage_suitcase","P30":"tea_kiosk","P31":"waste_bin_pair"}
		var prop_id:String=String(role_prop.get(id,""))
		if not prop_id.is_empty():
			var path:="res://assets/models/v20/props/"+prop_id+".glb"
			if ResourceLoader.exists(path):
				var scene=load(path) as PackedScene
				if scene!=null:
					var prop=scene.instantiate() as Node3D
					prop.position=base+Vector3(-1.25 if base.x<0 else 1.25,-0.015,0.9)
					segment.add_child(prop)
					_context_props.append(prop)
					for card in VignetteRules.CARDS:
						if VignetteRules.eligible(card,chapter,[id],[prop_id],String(card.stage)):
							item["vignette"]=card
							break
	# Stage original props visually beside the group; hand transfer is not simulated.
	if not _live_card.is_empty():
		var staged_ids:Array=_live_card.props
		var small_ids=["v_tiffin_body","v_tiffin_lid","v_chai_cup","v_chai_glass","v_chai_lid","v_chai_tray"]
		var counter_present:=staged_ids.has("v_stall_stand")
		for index in range(staged_ids.size()):
			var prop_id:=String(staged_ids[index]);var path=RailLife.ROOT+prop_id+".glb"
			var model=load(path) as PackedScene
			if model==null:continue
			var prop=model.instantiate() as Node3D
			var hand:=counter_present and prop_id in small_ids
			var placement:=Vector3(-7.25,PLATFORM_Y,-4.1)
			if hand:placement=Vector3(-7.25+.18*float(index%2),PLATFORM_Y+.795,-4.1+.18*float(index%2))
			elif prop_id!="v_stall_stand":placement.z+=float(index)*.72
			prop.position=placement;segments[11].add_child(prop);_context_props.append(prop)
	_route_cast_active=true
	reset()
	return true

func has_route_cast()->bool:return _route_cast_active
func consume_context_cue()->String:
	var result:=_context_cue
	_context_cue=""
	return result

func _add(segment: Node3D, model: PackedScene, role: String, base: Vector3, yaw: float, clip: String, slot: int) -> void:
	var actor := model.instantiate() as Node3D
	actor.name = role
	actor.position = base
	actor.rotation.y = yaw
	actor.scale = Vector3.ONE * (0.91 if role == "ChaiVendor" else 0.95)
	segment.add_child(actor)
	var animation := _find_animation(actor)
	assert(animation != null and animation.has_animation(clip), "Required skinned NPC clip missing")
	animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animation.play(clip, 0.0, 0.66 if clip == "walk" else 0.9)
	animation.advance(0.0)
	actor.visible = false
	actors.append({"actor": actor,"animation":animation,"base":base,"yaw":yaw,"clip":clip,"phase":float(slot)*0.74,"vendor_triggered":false})

func _find_animation(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation(child)
		if found != null:
			return found
	return null

func reset() -> void:
	elapsed = 0.0
	vendor_cue_pending = false
	_context_cue=""
	_live_remaining=0.0;_live_seen=false
	for item in actors:
		item["vendor_triggered"] = false
		if _route_cast_active:
			item["gesture_timer"]=0.0
			item["context_seen"]=false
		var actor := item["actor"] as Node3D
		actor.position = item["base"]
		actor.rotation.y = item["yaw"]
		var animation := item["animation"] as AnimationPlayer
		animation.play(String(item["clip"]))
		animation.seek(float(item["phase"]) * 0.1, true)
	update(0.0)

func update(delta: float, focus_z: float = -16.0) -> void:
	elapsed += maxf(delta, 0.0)
	_context_clock += maxf(delta,0.0)
	var candidates: Array[Dictionary] = []
	for item in actors:
		var actor := item["actor"] as Node3D
		var z := actor.global_position.z
		if actor.name == "ChaiVendor" and z < -30.0:
			item["vendor_triggered"] = false # segment recycled far ahead
		if delta > 0.0 and actor.name == "ChaiVendor" and not item["vendor_triggered"] and z >= -13.0 and z < -2.0:
			item["vendor_triggered"] = true
			vendor_cue_pending = true
		if z >= NEAR_Z and z <= REAR_Z:
			candidates.append({"item":item,"distance":absf(z-focus_z)})
	# Prioritise the forward platform area actually inside the portrait view.
	# Only six may update skinning or render. Selection is deterministic
	# at a fixed player/chunk state, independent of frame rate.
	candidates.sort_custom(func(a,b): return float(a["distance"]) < float(b["distance"]))
	var visible_items: Array[Node3D] = []
	for i in range(mini(candidates.size(),mini(visual_limit,4) if _route_cast_active else visual_limit)):
		visible_items.append(candidates[i]["item"]["actor"])
	# A grouped card starts only with all actors in view and a cooldown. The
	# clips share time zero, their authored internal windows coordinate timing.
	if _route_cast_active and not _live_card.is_empty() and delta>0.0:
		var group:Array[Dictionary]=[]
		var near:=true
		var far:=true
		for item in actors:
			if String(item.get("group_clip","" )).is_empty():continue
			group.append(item)
			var z:float=(item.actor as Node3D).global_position.z
			if not ((item.actor as Node3D) in visible_items) or z< -24.0 or z>2.0:near=false
			if z> -35.0:far=false
		if far:_live_seen=false
		if _live_remaining>0.0:
			_live_remaining=maxf(0.0,_live_remaining-delta)
			if _live_remaining<=0.0 or not near:
				_live_remaining=0.0
				for item in group:(item.animation as AnimationPlayer).play(String(item.clip))
		elif not _live_seen and near and group.size()==_live_card.roles.size() and _context_clock-_last_context_at>25.0:
			_live_seen=true;_last_context_at=_context_clock
			for item in group:
				var anim:=item.animation as AnimationPlayer;var clip:=String(item.group_clip)
				if anim.has_animation(clip):
					anim.play(clip);anim.advance(0.0)
					_live_remaining=maxf(_live_remaining,anim.get_animation(clip).length)
	active_count = 0
	for item in actors:
		var actor := item["actor"] as Node3D
		actor.visible = actor in visible_items
		if not actor.visible:
			continue
		active_count += 1
		if _route_cast_active and not String(item.get("group_clip","" )).is_empty():
			(item.animation as AnimationPlayer).advance(delta)
			continue
		if _route_cast_active and delta>0:
			var z:=actor.global_position.z
			var anim:=item["animation"] as AnimationPlayer
			if z< -30.0:item["context_seen"]=false
			if float(item["gesture_timer"])>0.0:
				item["gesture_timer"]=maxf(0.0,float(item["gesture_timer"])-delta)
				if float(item["gesture_timer"])<=0.0:anim.play(String(item["clip"]))
				else:
					anim.advance(delta)
					continue
			if not item["context_seen"] and z>=-13.0 and z<-2.0 and _context_clock-_last_context_at>25.0 and (_chapter_cast.to_int()<33 or item.has("regional_action")):
				item["context_seen"]=true
				var card:Dictionary=item.get("vignette",{})
				if not card.is_empty():_context_cue=String(card.get("cue",""))
				var action:=String(item.get("regional_action","gesture"))
				if anim.has_animation(action):
					anim.play(action)
					item["gesture_timer"]=anim.get_animation(action).length
					if item.has("regional_cue"):_context_cue=String(item.regional_cue)
				_last_context_at=_context_clock
		if item["clip"] == "walk":
			# Triangle path, 0.72 m/s in its own chunk. Turn only at endpoints.
			# The station scroll is separate from NPC locomotion.
			var phase := fposmod(elapsed + float(item["phase"]), WALK_PERIOD)
			var forward := phase < WALK_PERIOD / 2.0
			var offset := -WALK_SPAN + WALK_SPEED * phase if forward else WALK_SPAN - WALK_SPEED * (phase - WALK_PERIOD / 2.0)
			actor.position = Vector3(float(item["base"].x),float(item["base"].y),float(item["base"].z)+offset)
			actor.rotation.y = 0.0 if forward else PI
		var animation := item["animation"] as AnimationPlayer
		animation.advance(delta)

func consume_vendor_cue() -> bool:
	var pending := vendor_cue_pending
	vendor_cue_pending = false
	return pending
