extends SkeletonModifier3D
## Cosmetic two-bone foot-plant cues. Targets are built once before the run.
## Collision and motion never read from this skinned pose.
var _iks:Array[TwoBoneIK3D]=[]
var _targets:Array[Marker3D]=[]
var _poles:Array[Marker3D]=[]
var _foot:PackedInt32Array=[]
var _sole:PackedInt32Array=[]
var _knee:PackedInt32Array=[]
var _grounded:=false
var _phase:=0.0
var _receiver:=0.128
var _run:=false
var _bank:=0.0
var _lag:=0.0
func configure()->void:
	var sk:=get_skeleton()
	if sk==null:
		return
	for side in ["L","R"]:
		var ik:=TwoBoneIK3D.new()
		ik.name="StanceIK"+side
		sk.add_child(ik)
		var target:=Marker3D.new()
		target.name="StanceTarget"+side
		sk.add_child(target)
		var pole:=Marker3D.new()
		pole.name="StancePole"+side
		sk.add_child(pole)
		ik.setting_count=1
		ik.set_root_bone_name(0,"UpperLeg."+side)
		ik.set_middle_bone_name(0,"LowerLeg."+side)
		ik.set_end_bone_name(0,"Foot."+side)
		ik.set_target_node(0,ik.get_path_to(target))
		ik.set_pole_node(0,ik.get_path_to(pole))
		ik.influence=0.0
		_iks.append(ik)
		_targets.append(target)
		_poles.append(pole)
		_foot.append(sk.find_bone("Foot."+side))
		_sole.append(sk.find_bone("Sole."+side))
		_knee.append(sk.find_bone("LowerLeg."+side))
func feed(grounded:bool,phase:float,receiver:float,run:bool,bank:float,lag:float)->void:
	_grounded=grounded
	_phase=phase
	_receiver=receiver
	_run=run
	_bank=bank
	_lag=lag
func _process_modification_with_delta(delta:float)->void:
	var sk:=get_skeleton()
	if sk==null:
		return
	# Two authored secondary cues, bounded and applied after base animation.
	_add_roll(sk,"Chest",-_bank*.36 if _run else 0.0)
	_add_roll(sk,"HairTip",_lag*.42 if _run else 0.0)
	for i in range(_iks.size()):
		var ik:=_iks[i]
		if _foot[i]<0 or _sole[i]<0 or _knee[i]<0:
			ik.influence=0.0
			continue
		var ankle:=sk.global_transform*sk.get_bone_global_pose(_foot[i]).origin
		var sole:=sk.global_transform*sk.get_bone_global_pose(_sole[i]).origin
		var knee:=sk.global_transform*sk.get_bone_global_pose(_knee[i]).origin
		var correction:=_receiver-sole.y
		_targets[i].global_position=ankle+Vector3(0,clampf(correction,-.10,.10),0)
		_poles[i].global_position=knee+Vector3(0,0,-.45)
		# The authored run is phase-offset a half-cycle between feet.
		# v7 contact phase is left .25, right .75. Only apply IK through
		# the weight-acceptance and support span, not during flight/toe-off.
		var planted_phase:=fposmod(_phase+(.75 if i==0 else .25),1.0)
		var stance:=smoothstep(0.0,.07,planted_phase)*(1.0-smoothstep(.25,.38,planted_phase))
		var desired:=stance*.55 if _run and _grounded and absf(correction)<.10 else 0.0
		ik.influence=lerpf(ik.influence,desired,1.0-exp(-20.0*maxf(delta,0.0)))
func _add_roll(sk:Skeleton3D,bone:String,angle:float)->void:
	var i:=sk.find_bone(bone)
	if i<0 or absf(angle)<0.0001:
		return
	var parent:=sk.get_bone_parent(i)
	var axis:=Vector3.FORWARD
	if parent>=0:
		axis=(sk.get_bone_global_pose(parent).basis.inverse()*Vector3.FORWARD).normalized()
	sk.set_bone_pose_rotation(i,(Quaternion(axis,angle)*sk.get_bone_pose_rotation(i)).normalized())
