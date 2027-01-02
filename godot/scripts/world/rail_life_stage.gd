extends SubViewportContainer
## A bounded optional map-screen diorama. The train interior is a fictional,
## open-front studio set for storytelling, never inserted in playable lanes.
## On-device it renders only while visible; no runtime asset loading in runs.
const Cast=preload("res://scripts/world/rail_cast_catalog.gd")
const Rules=preload("res://scripts/world/rail_vignette_rules.gd")
const Chapters=preload("res://scripts/world/rail_chapter_catalog.gd")
const ROOT="res://assets/models/v20/vignettes/"
const CLIP_MANIFEST="res://assets/models/v20/npcs/vignette_clips.json"
const EXPANSION_ROOT="res://assets/models/v21/vignettes/"
const LIFE_SIZES=Vector2i(480,270)
# Fictional guest cast can travel. Cards are placed on illustrative regions,
# not implied to be live schedules, local population or real event reports.
const ROUTE_CARDS:Dictionary={
 "01":["S01","S07","S15"],"02":["S02","S13"],"03":["S02","S03","S08"],"04":["S06","S12"],
 "05":["S20","S09"],"06":["S20","S05"],"07":["S03","S09"],"08":["S03","S20"],
 "09":["S14","S17"],"10":["S12","S13"],"11":["S09","S11"],"12":["S03","S04"],
 "13":["S16","S05"],"14":["S08","S09"],"15":["S03","S10"],"16":["S04","S17"],
 "17":["S20","S10"],"18":["S06","S18"],"19":["S11","S05"],"20":["S11","S19"],
 "21":["S10","S12"],"22":["S11","S14"],"23":["S05","S20"],"24":["S18","S19"],
 "25":["S12","S18"],"26":["S06","S12"],"27":["S13","S14"],"28":["S12","S13"],
 "29":["S12","S17"],"30":["S05","S19"],"31":["S05","S18"],"32":["S04","S13"]}

var viewport:SubViewport
var stage:Node3D
var _actors:Array[Dictionary]=[]
var _props:Array[Node3D]=[]
var _prop_nodes:Dictionary={}
var _attachments:Array[Dictionary]=[]
# Visible held-prop continuity only, not a finger/contact/transfer simulation.
# Entire vignettes use original fictional everyday travel poses.
const HELD_PROPS:Dictionary={
 "S01":{"P02":"v_tiffin_body","P03":"v_tiffin_lid"},
 "S02":{"P30":"v_chai_cup"},"S03":{"P11":"v_phone_dummy"},
 "S04":{"P27":"v_phone_dummy"},"S10":{"P20":"v_sample_ticket"},
 "S11":{"P19":"v_phone_dummy","P20":"v_book_open"},
 "S14":{"P20":"v_book_closed"},"S19":{"P19":"v_phone_dummy"}}

var _elapsed:=0.0
var _duration:=0.0
var _playing:=false
var _event_id:=""
var _loaded_cards:Array[Dictionary]=[]
var _current:=0
signal finished

static func _read(path:String)->Variant:
	if not FileAccess.file_exists(path):return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))

static func available_cards(route:String)->Array[Dictionary]:
	var output:Array[Dictionary]=[]
	if not Chapters.valid_id(route):return output
	var prop_manifest=_read(ROOT+"manifest.json")
	var clips=_read(CLIP_MANIFEST)
	var cards=_read(ROOT+"scene_cards_21.json")
	if not prop_manifest is Dictionary or not prop_manifest.get("verified",false) or not cards is Array or not clips is Dictionary or not clips.get("verified",false):return output
	var actual_roles:=Cast.available()
	if route.to_int()>=33:return _expansion_cards(route,actual_roles)
	for rule in Rules.CARDS:
		if rule.stage=="interrupt" or not ROUTE_CARDS.get(route,[]).has(rule.id):continue
		if rule.has("route") and rule.route!=route:continue
		# Authored fictional guest cast, real verified models and animation clips.
		var eligible:=true
		var anims:Dictionary={}
		var role_list:Array=clips.get("cards",{}).get(rule.id,[])
		if role_list.is_empty():continue
		var roles:Array=[]
		for cast_row in role_list:
			var role:=String(cast_row.get("npc",""))
			if not actual_roles.has(role):eligible=false;break
			var clip:String=String(cast_row.get("clip",""))
			if clip.is_empty():eligible=false;break
			roles.append(role);anims[role]=clip
		if not eligible:continue
		var card:Dictionary={}
		for row in cards:
			if "S"+String(row.id)==String(rule.id):card=row.duplicate(true);break
		if card.is_empty():continue
		# Each referenced asset must be verified and importable, including interior set.
		for id in card.props:
			if not prop_manifest.get("ids",[]).has(id) or not ResourceLoader.exists(ROOT+id+".glb"):eligible=false;break
		if not eligible:continue
		card["roles"]=roles
		card["clips"]=anims
		card["event_id"]=rule.id
		card["level"]=String(rule.stage)
		output.append(card)
	return output

static func _expansion_cards(route:String,actual_roles:Array[String])->Array[Dictionary]:
	var output:Array[Dictionary]=[]
	var manifest=_read(EXPANSION_ROOT+"v21_scene_cards.json")
	if not manifest is Dictionary or not manifest.get("verified",false):return output
	for raw in manifest.get("cards",[]):
		if not raw is Dictionary or String(raw.get("route",""))!=route:continue
		var valid:=true
		for id in raw.get("props",[]):
			if not ResourceLoader.exists(EXPANSION_ROOT+String(id)+".glb"):valid=false;break
		for id in raw.get("roles",[]):
			if not actual_roles.has(id) or not raw.get("clips",{}).has(id):valid=false;break
		if valid and not raw.get("roles",[]).is_empty() and not raw.get("props",[]).is_empty():
			var card:Dictionary=raw.duplicate(true);card["expansion"]=true;output.append(card)
	return output

func configure(cards:Array[Dictionary])->void:
	_loaded_cards=cards.duplicate(true)
	stretch=true
	custom_minimum_size=Vector2(0,220)
	viewport=SubViewport.new()
	viewport.own_world_3d=true
	viewport.size=LIFE_SIZES
	viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	viewport.gui_disable_input=true
	add_child(viewport)
	stage=Node3D.new();stage.name="RailLifeStage";viewport.add_child(stage)
	var env:=WorldEnvironment.new();env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("7598ba")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("dcecff")
	env.environment.ambient_light_energy=.75
	env.environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	stage.add_child(env)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-44,-35,0)
	sun.light_color=Color("ffead2");sun.light_energy=1.15;sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance=10.0;stage.add_child(sun)
	var floor_node:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(12,12)
	floor_node.name="StageFloor";floor_node.mesh=plane;var m:=StandardMaterial3D.new();m.albedo_color=Color("8e9aa2");m.roughness=.86
	floor_node.material_override=m;stage.add_child(floor_node)
	var cam:=Camera3D.new();stage.add_child(cam);cam.position=Vector3(3.5,2.45,5.4);cam.look_at(Vector3(0,.95,0));cam.fov=48.0;cam.current=true
	set_process(false)
	if not cards.is_empty():show_card(0)

func count()->int:return _loaded_cards.size()
func label()->String:return String(_loaded_cards[_current].title) if not _loaded_cards.is_empty() else ""
func event_id()->String:return _event_id
func story_caption()->String:
	if _loaded_cards.is_empty():return ""
	return String(_loaded_cards[_current].get("caption",""))
func _clean()->void:
	for item in _actors:
		if is_instance_valid(item.node):item.node.free()
	for p in _props:
		if is_instance_valid(p):p.free()
	_actors.clear();_props.clear();_prop_nodes.clear();_attachments.clear();_playing=false;set_process(false)
func _animation(n:Node)->AnimationPlayer:
	if n is AnimationPlayer:return n as AnimationPlayer
	for child in n.get_children():
		var result:=_animation(child)
		if result!=null:return result
	return null
func show_card(index:int)->bool:
	if not is_instance_valid(stage) or _loaded_cards.is_empty():return false
	_clean();_current=posmod(index,_loaded_cards.size())
	var card:Dictionary=_loaded_cards[_current]
	_event_id=String(card.event_id)
	var floor_node:=stage.get_node_or_null("StageFloor") as Node3D
	if floor_node!=null:floor_node.position.y=-.025 if card.get("expansion",false) else 0.0
	if card.get("expansion",false):return _show_expansion(card)
	# Stage/seat props use actual origin-aligned original Blender meshes.
	var stage_props:Array=[]
	var small_props:Array=[]
	var hand_props:Array=[]
	var hand_ids=["v_tiffin_body","v_tiffin_lid","v_chai_cup","v_chai_glass","v_chai_lid","v_chai_tray","v_phone_dummy","v_phone_dim","v_sample_ticket","v_book_open","v_book_closed","v_shawl_folded"]
	for raw in card.props:
		var id:=String(raw)
		if id.ends_with("_stage") or id.contains("_group") or id.begins_with("v_window") or id=="v_stall_shutter":stage_props.append(id)
		elif id in hand_ids:hand_props.append(id)
		elif id!="v_stall_stand":small_props.append(id)
	# Each scene contains one coherent interior set, not overlapping alternative sets.
	var has_car:=false
	for id in stage_props:
		if String(id).ends_with("_stage"):
			if has_car:continue
			has_car=true
		var scene=load(ROOT+String(id)+".glb") as PackedScene
		if scene==null:_clean();return false
		var p:=scene.instantiate() as Node3D
		stage.add_child(p);_props.append(p);_prop_nodes[String(id)]=p
		p.position=Vector3(0,0,-1.65) if String(id).ends_with("_stage") else Vector3(-1.45,0,-1.0)
		if String(id).begins_with("v_window"):p.position=Vector3(-1.15,1.0,-1.0)
	for i in range(small_props.size()):
		var id:=String(small_props[i]);var scene=load(ROOT+id+".glb") as PackedScene
		if scene==null:_clean();return false
		var p:=scene.instantiate() as Node3D
		stage.add_child(p);_props.append(p);_prop_nodes[id]=p;p.position=Vector3(-1.9+float(i%3)*.62,0,-.35-float(i/3)*.6)
	# Small props rest on a real authored counter, not on the platform floor.
	if not hand_props.is_empty() or card.props.has("v_stall_stand"):
		var counter_scene=load(ROOT+"v_stall_stand.glb") as PackedScene
		if counter_scene!=null:
			var counter:=counter_scene.instantiate() as Node3D
			stage.add_child(counter);_props.append(counter);counter.position=Vector3(-1.05,0,.6)
			for i in range(hand_props.size()):
				var id:=String(hand_props[i]);var hand_scene=load(ROOT+id+".glb") as PackedScene
				if hand_scene==null:continue
				var p:=hand_scene.instantiate() as Node3D;stage.add_child(p);_props.append(p);_prop_nodes[id]=p
				p.position=Vector3(-1.32+float(i%3)*.25,.795,.48+float(i/3)*.22)
	# Genuine role-specific clips, no invented contact sensing or ownership transfer.
	_duration=0.0
	for i in range(card.roles.size()):
		var role:=String(card.roles[i]);var overlay="res://assets/models/v20/npcs/overlays/"+role+".glb"
		var scene=load(overlay) as PackedScene if ResourceLoader.exists(overlay) else null
		if scene==null:_clean();return false
		var actor:=scene.instantiate() as Node3D;stage.add_child(actor)
		var anim:=_animation(actor);var clip:=String(card.clips[role])
		if anim==null or not anim.has_animation(clip):actor.free();_clean();return false
		actor.position=Vector3(-.1+float(i)*.95,0,.7);actor.rotation.y=-.38+float(i)*.4
		anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		anim.get_animation(clip).loop_mode=Animation.LOOP_NONE
		anim.play(clip);anim.advance(0)
		_actors.append({"node":actor,"animation":anim,"clip":clip,"role":role})
		_duration=maxf(_duration,anim.get_animation(clip).length)
	_prepare_held_props()
	_sync_held_props()
	_elapsed=0.0;_playing=true;set_process(true)
	return true
func _show_expansion(card:Dictionary)->bool:
	_duration=0.0
	var positions:Dictionary=card.get("placements",card.get("positions",{}))
	for i in range(card.props.size()):
		var id:=String(card.props[i])
		var model:=load(EXPANSION_ROOT+id+".glb") as PackedScene
		if model==null:_clean();return false
		var p:=model.instantiate() as Node3D
		stage.add_child(p);_props.append(p);_prop_nodes[id]=p
		var xyz:Array=positions.get(id,[0,0,-1.65] if id.begins_with("v21_stage_") else [-1.1+float(i%3)*.55,0,.25-float(i/3)*.5])
		p.position=Vector3(float(xyz[0]),float(xyz[1]),float(xyz[2]))
	for i in range(card.roles.size()):
		var role:=String(card.roles[i]);var scene:=load(Cast.model_path(role)) as PackedScene
		if scene==null:_clean();return false
		var actor:=scene.instantiate() as Node3D;stage.add_child(actor)
		var clip:=String(card.clips[role]);var anim:=_animation(actor)
		if anim==null or not anim.has_animation(clip):actor.free();_clean();return false
		var authored_positions:Array=card.get("actor_positions",[])
		var authored_yaws:Array=card.get("actor_yaws",[])
		var xyz:Array=positions.get(role,authored_positions[i] if i<authored_positions.size() else [-.1+float(i)*.95,0,.7])
		actor.position=Vector3(float(xyz[0]),float(xyz[1]),float(xyz[2]))
		actor.rotation.y=float(authored_yaws[i]) if i<authored_yaws.size() else -.38+float(i)*.4
		anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		anim.get_animation(clip).loop_mode=Animation.LOOP_NONE
		anim.play(clip);anim.advance(0.0)
		_actors.append({"node":actor,"animation":anim,"clip":clip,"role":role})
		_duration=maxf(_duration,anim.get_animation(clip).length)
	_elapsed=0.0;_playing=true;set_process(true)
	return true

func _prepare_held_props()->void:
	var specs:Dictionary=HELD_PROPS.get(_event_id,{})
	var source=_read(ROOT+"attachment_candidates.json")
	if not source is Dictionary:return
	var points:Dictionary=source.get("points",{})
	for item in _actors:
		var prop_id:=String(specs.get(item.role,""))
		if prop_id.is_empty() or not _prop_nodes.has(prop_id) or not points.has(prop_id):continue
		var rigs: Array[Node]=(item.node as Node3D).find_children("*","Skeleton3D",true,false)
		if rigs.is_empty():continue
		var rig:=rigs[0] as Skeleton3D
		var bone:=rig.find_bone("Hand.R")
		if bone<0:continue
		var p:=_prop_nodes[prop_id] as Node3D
		var offset:Array=points[prop_id].godot_local_position
		_attachments.append({"prop":p,"rig":rig,"bone":bone,"offset":Vector3(float(offset[0]),float(offset[1]),float(offset[2]))})
func _sync_held_props()->void:
	for item in _attachments:
		var rig:=item.rig as Skeleton3D
		var p:=item.prop as Node3D
		if not is_instance_valid(rig) or not is_instance_valid(p):continue
		# Bone pose is evaluated after the actual animation frame; subtract the
		# modeled grip center in world axes so a cup does not tip artificially.
		var hand:=rig.global_transform*rig.get_bone_global_pose(int(item.bone))
		p.global_position=hand.origin-Vector3(item.offset)
func replay()->void:show_card(_current)
func next()->void:show_card(_current+1)
func _process(delta:float)->void:
	if not _playing or not is_visible_in_tree():return
	_elapsed+=delta
	for item in _actors:(item.animation as AnimationPlayer).advance(delta)
	_sync_held_props()
	if _elapsed>=_duration:
		_playing=false;set_process(false);finished.emit()
