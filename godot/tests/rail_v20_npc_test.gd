extends SceneTree
const Cast=preload("res://scripts/world/rail_cast_catalog.gd")
const Crowd=preload("res://scripts/world/platform_crowd.gd")
var checks:=0
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:push_error(why);quit(1);assert(ok,why)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var ids:=Cast.available()
	check(not ids.is_empty(),"at least one actual staged NPC")
	var parent:=Node3D.new();root.add_child(parent)
	var segments:Array[Node3D]=[]
	for i in range(13):
		var node:=Node3D.new();node.position.z=20-float(12-i)*20;parent.add_child(node);segments.append(node)
	var crowd:=Crowd.new();crowd.build(segments[11],11);crowd.build(segments[12],12)
	for id in ids:
		var actor=(load(Cast.model_path(id)) as PackedScene).instantiate() as Node3D
		root.add_child(actor)
		var anim:=crowd._find_animation(actor)
		check(anim!=null,id+" actual AnimationPlayer")
		for clip in (["idle","seated_idle","roll","gesture"] if id=="P22" else ["idle","walk","gesture"]):check(anim.has_animation(clip),id+" actual Blender "+clip)
		check(not actor.find_children("*","Skeleton3D",true,false).is_empty(),id+" rig")
		actor.free()
	check(crowd.prepare_route("01",segments),"actual contextual cast Nanded")
	check(crowd.has_route_cast() and crowd.actors.size()<=4,"bounded actual cast")
	if not crowd._live_card.is_empty():
		check(crowd._live_card.event_id=="S01","actual Nanded group selected")
		segments[11].position.z=-10.0
		crowd.update(.01)
		check(crowd._live_remaining>0.0,"actual three-role vignette begins when all visible")
		for item in crowd.actors:
			if not String(item.get("group_clip","")).is_empty():check(item.animation.current_animation==item.group_clip,"actual authored synchronized role clip")
		crowd.update(5.0)
		check(crowd._live_remaining==0.0,"bounded live vignette ends without repeated call")
		crowd.update(.01)
		check(crowd._live_remaining==0.0,"cooldown and seen gate")
	for row in crowd.actors:
		check(String(row.profile).begins_with("P"),"distinct contextual NPC")
		check(absf(row.actor.position.x)>=5.0,"never enters lane")
		var profile:=Cast.person(row.profile)
		check(not profile.is_empty(),"known researched fictional profile")
	for _i in range(60):crowd.update(1.0/60.0)
	check(crowd.active_count<=4,"bounded animated close cast")
	check(not crowd.prepare_route("02",segments,true),"no actor instantiation in playable run")
	if ids.size()>=32:
		for route in Cast.ROUTES:
			check(crowd.prepare_route(route,segments),"contextual cast for route "+route)
			check(crowd.actors.size()==4,"exact four cast for "+route)
			for item in crowd.actors:
				check(Cast.ROUTES[route].has(item.profile),"correct authored cast "+route)
				if item.profile=="P22":check(item.clip=="seated_idle","wheelchair user seated clip")
			crowd.update(0.0)
	parent.free()
	print("V20_NPC_OK imported=",ids.size()," checks=",checks)
	quit(0)
