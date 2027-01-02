extends RefCounted
## Blender-authored in-place cinematics. Runtime owns world movement, editorial
## cutaway and story state. Actual imported per-character idle supplies the rig basis.
const CLIPS:Dictionary={"phone_handoff":.35,"owner_react":1.8,"owner_recover":.70,"idle_character":2.2,"owner_waiting":3.3,"landing":.24,"look_back":.48,"caught":.65,"victory":1.15}
const ROOT:String="res://assets/v20/cinematics/"
static func _q(a:Array,offset:int=0)->Quaternion:
	return Quaternion(float(a[offset]),float(a[offset+1]),float(a[offset+2]),float(a[offset+3])).normalized()
static func _v(a:Array,offset:int=0)->Vector3:
	return Vector3(float(a[offset]),float(a[offset+1]),float(a[offset+2]))
static func try_install(player:AnimationPlayer,skeleton:Skeleton3D,identity:String)->bool:
	if identity.length()!=3 or identity[0] not in ["r","c"] or not identity.substr(1).is_valid_int():
		return false
	if not player.has_animation_library(&"") or not player.has_animation(&"idle"):
		return false
	var path:=ROOT+identity+".json"
	if not FileAccess.file_exists(path):
		return false
	var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not raw is Dictionary or raw.get("id","")!=identity:
		return false
	var rest:Dictionary=raw.get("rest",{})
	var clips:Dictionary=raw.get("clips",{})
	if rest.size()!=56 or clips.size()!=CLIPS.size():
		return false
	var lib:=player.get_animation_library(&"")
	var idle:=lib.get_animation(&"idle")
	var pending:Dictionary={}
	for name in CLIPS:
		if not clips.has(name):
			return false
		var clip:Dictionary=clips[name]
		var length:=float(clip.get("length",0.0))
		if absf(length-float(CLIPS[name]))>.0001:
			return false
		var anim:=Animation.new()
		anim.length=length
		anim.loop_mode=Animation.LOOP_LINEAR if bool(clip.get("loop",false)) else Animation.LOOP_NONE
		anim.set_meta("blender_authored_identity",identity)
		var channels:Dictionary=clip.get("channels",{})
		var matched:=0
		for idx in range(idle.get_track_count()):
			var typ:=idle.track_get_type(idx)
			if typ not in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D,Animation.TYPE_SCALE_3D] or idle.track_get_key_count(idx)==0:
				continue
			var p:=idle.track_get_path(idx)
			if p.get_subname_count()==0:
				continue
			var bone:=String(p.get_subname(p.get_subname_count()-1))
			if skeleton.find_bone(bone)<0 or not rest.has(bone):
				continue
			var kind:String="rotation" if typ==Animation.TYPE_ROTATION_3D else ("translation" if typ==Animation.TYPE_POSITION_3D else "scale")
			var basis:Variant=idle.track_get_key_value(idx,0)
			var idtrack:=anim.add_track(typ)
			anim.track_set_path(idtrack,p)
			anim.track_set_interpolation_type(idtrack,Animation.INTERPOLATION_LINEAR)
			var track:Array=channels.get(bone,{}).get(kind,[])
			if track.is_empty():
				anim.track_insert_key(idtrack,0.0,basis)
				anim.track_insert_key(idtrack,length,basis)
				continue
			matched+=1
			var neutral:Array=rest[bone][kind]
			for key in track:
				var t:=clampf(float(key[0]),0.0,length)
				var value:Variant=basis
				if typ==Animation.TYPE_ROTATION_3D:
					value=(basis*_q(neutral).inverse()*_q(key,1)).normalized()
				elif typ==Animation.TYPE_POSITION_3D:
					value=basis+(_v(key,1)-_v(neutral))
				else:
					var n:=_v(neutral)
					if absf(n.x)<.00001 or absf(n.y)<.00001 or absf(n.z)<.00001:
						return false
					value=basis*(_v(key,1)/n)
				anim.track_insert_key(idtrack,t,value)
		if matched<1 or anim.get_track_count()<3:
			return false
		pending[name]=anim
	for name in pending:
		if lib.has_animation(StringName(name)):
			lib.remove_animation(StringName(name))
		if lib.add_animation(StringName(name),pending[name])!=OK:
			return false
	return true
