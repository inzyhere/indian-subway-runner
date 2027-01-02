extends SceneTree
const Chapters=preload("res://scripts/world/rail_chapter_catalog.gd")
const World=preload("res://scripts/world/rail_chapter_runtime.gd")
const Extras=preload("res://scripts/world/rail_route_extras.gd")
const Cast=preload("res://scripts/world/rail_cast_catalog.gd")
const Crowd=preload("res://scripts/world/platform_crowd.gd")
const Life=preload("res://scripts/world/rail_life_stage.gd")
const Bank=preload("res://scripts/audio/rail_voice_bank.gd")
const Store=preload("res://scripts/save/progress_store.gd")
var checks:=0
func chk(ok:bool,why:String)->void:
	checks+=1
	if not ok:push_error(why);quit(1);assert(ok,why)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var ids:=Chapters.available_ids()
	chk(ids.size()==40,"40 actual world chapters")
	chk(Chapters.unlocked_ids(Store.defaults(),ids)==Chapters.STARTERS,"starter map unchanged")
	var state:=Store.defaults()
	for _i in range(40):
		for id in Chapters.unlocked_ids(state,ids):
			state.active_chapter=id
			state=Chapters.record_finish(state,1001)
	chk(Chapters.unlocked_ids(state,ids).size()==40,"all new chapters earned through distinct completions")
	chk(Chapters.select_candidate(state,"40",ids).selected_chapter=="40","new chapter saves")
	var parent:=Node3D.new();root.add_child(parent)
	var chunks:Array[Node3D]=[]
	for i in range(13):
		var chunk:=Node3D.new();chunk.position.z=20-float(12-i)*20;parent.add_child(chunk);chunks.append(chunk)
	var world:=World.new();world.configure(chunks)
	var extras:=Extras.new();extras.configure(parent,chunks)
	var crowd:=Crowd.new();crowd.build(chunks[11],11);crowd.build(chunks[12],12)
	var actor_ids:=Cast.available()
	chk(actor_ids.size()>=40,"40 verified imported NPC identities")
	var bank:=Bank.new()
	var reached:Dictionary={}
	var stage_ids:Dictionary={}
	for id in ids:
		if int(id)<33:continue
		chk(world.prepare(id) and world.count()==4,"new original landmark/scenery mounted "+id)
		chk(extras.prepare(id),"new route-specific props and consist "+id)
		chk(crowd.prepare_route(id,chunks),"new contextual NPC prewarmed "+id)
		chk(crowd.actors.size()<=4 and crowd.actors.size()>0,"bounded active cast "+id)
		var own:=String(Cast.ROUTES[id][0])
		chk(Cast.cast(id,actor_ids).has(own),"new authored regional NPC included "+id)
		var regional:Dictionary={}
		for item in crowd.actors:
			if item.profile==own:regional=item;break
		chk(not regional.is_empty() and regional.has("regional_action"),"unique regional action prepared "+id)
		var actor:Node3D=regional.actor
		var chunk:Node3D=actor.get_parent()
		var saved_z:=chunk.position.z
		chunk.position.z=-8.0-actor.position.z
		crowd._context_clock=crowd._last_context_at+30.0
		crowd.update(.05)
		chk((regional.animation as AnimationPlayer).current_animation==regional.regional_action,"actual unique animated platform action "+id)
		chk(crowd.consume_context_cue()==regional.regional_cue,"contextual audio script cue "+id)
		chunk.position.z=saved_z
		var actor_model:=load(Cast.model_path(own)) as PackedScene
		chk(actor_model!=null,"new actual rigged cast "+own)
		var instance:=actor_model.instantiate() as Node3D;root.add_child(instance)
		var animator:=crowd._find_animation(instance)
		chk(animator!=null and animator.has_animation("idle") and animator.has_animation("walk") and animator.has_animation("gesture"),"new actual base motion "+own)
		chk(not instance.find_children("*","Skeleton3D",true,false).is_empty(),"skinned original actor "+own)
		instance.free()
		var load_count:=extras.loads
		for seed in range(extras._variants.size()):
			extras.reset(seed)
			for _frame in range(160):extras.update(1.0/60.0,22.0)
			chk(extras.active_car_count<=8 and extras.logical_length_m>0.0,"decorative train pool bounded "+id)
		chk(extras.loads==load_count,"no new train allocation while running "+id)
		var recipe:Dictionary=extras._recipes[id]
		for category in ["station","vegetation","ground","road","wildlife"]:
			for prop in recipe[category]:reached[prop]=true
		for variant in recipe.variants:
			for unit in variant.units:reached[unit.asset_id]=true
		var cards:=Life.available_cards(id)
		chk(not cards.is_empty(),"new regional life card "+id)
		for card in cards:
			stage_ids[card.event_id]=true
			var one:Array[Dictionary]=[card]
			var stage:=Life.new();root.add_child(stage);stage.configure(one)
			chk(stage._playing and stage._props.size()==card.props.size(),"new real Blender scene installed "+id)
			chk(stage._actors.size()==card.roles.size(),"new real animated roles "+id)
			stage._process(stage._duration+.1)
			chk(not stage._playing,"new scene reaches end "+id)
			stage.replay();chk(stage._playing,"new scene replay "+id)
			stage.free()
		var cue:=bank.contextual(id,0)
		chk(not cue.is_empty() and not bank.caption(cue,"hindi").is_empty(),"new caption script "+id)
		chk(bank.approved_audio(cue)==null,"unrecorded dialogue never masquerades as audio "+id)
		chk(not world.prepare(id,true) and not extras.prepare(id,true) and not crowd.prepare_route(id,chunks,true),"active run never reloads models "+id)
	for prop in extras._catalog:
		if not String(prop).begins_with("v21_"):continue
		chk(reached.has(prop),"new model reachable in world recipes "+prop)
		chk(ResourceLoader.exists(Extras.asset_path(prop)),"new model imported "+prop)
		var model:=load(Extras.asset_path(prop)) as PackedScene
		var node:=model.instantiate() as Node3D;root.add_child(node)
		chk(not node.find_children("*","MeshInstance3D",true,false).is_empty(),"actual mesh "+prop)
		if String(prop).begins_with("v21_animal_"):
			var animators:=node.find_children("*","AnimationPlayer",true,false)
			chk(not animators.is_empty(),"new actual wildlife animation "+prop)
			extras._decorative(node)
			chk((animators[0] as AnimationPlayer).has_animation("WildlifeIdle") and (animators[0] as AnimationPlayer).current_animation=="WildlifeIdle","wildlife idle loop "+prop)
		node.free()
	chk(stage_ids.size()>=8,"eight new stage stories")
	world.shutdown();extras.shutdown();parent.free()
	print("V21_EXPANSION_OK checks=",checks," stages=",stage_ids.size())
	quit(0)
