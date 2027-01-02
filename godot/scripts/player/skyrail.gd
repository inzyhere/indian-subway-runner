extends RefCounted
## Charge is earned from actual coin contacts, not wallet purchases.
const BOARD := 1
const JET := 2
const INK := Color("12304b")
const JADE := Color("10e4ca")
const MARIGOLD := Color("ff9d22")
const IVORY := Color("fff4cc")
var manual := false
var board_level := 0
var jet_level := 0
var mode := 0
var next := BOARD
var charge := 0
var remaining := 0.0
var grace := 0.0
var lift := 0.0
var board := Node3D.new()
var jet := Node3D.new()
var exhaust := Node3D.new()

func mount(actor:Node3D)->void:
	board.name="MonsoonDeck"
	jet.name="PatangPack"
	actor.add_child(board)
	actor.add_child(jet)
	jet.add_child(exhaust)
	_block(board,Vector3(0,.01,0),Vector3(.59,.11,1.38),INK)
	_block(board,Vector3(0,.072,0),Vector3(.14,.02,1.36),IVORY)
	for side:float in [-1.0,1.0]:
		_block(board,Vector3(.28*side,-.025,0),Vector3(.062,.08,1.42),JADE,true)
		_block(board,Vector3(0,.06,side*.76),Vector3(.52,.11,.22),MARIGOLD).rotation.x=-side*.32
		_block(board,Vector3(.19*side,-.065,.66),Vector3(.075,.04,.58),JADE,true)
		_block(jet,Vector3(side*.29,0,0),Vector3(.19,.56,.21),MARIGOLD)
		_block(jet,Vector3(side*.29,-.26,0),Vector3(.23,.12,.24),INK)
		_block(jet,Vector3(side*.42,.14,0),Vector3(.36,.09,.14),IVORY).rotation.z=side*.56
		_block(exhaust,Vector3(side*.29,-.26,0),Vector3(.115,.51,.12),JADE,true)
	_block(jet,Vector3.ZERO,Vector3(.43,.58,.28),INK)
	_block(jet,Vector3(0,0,.15),Vector3(.275,.275,.045),JADE,true).rotation.z=PI/4.0
	_block(jet,Vector3(0,0,.18),Vector3(.16,.16,.04),MARIGOLD).rotation.z=PI/4.0
	exhaust.position.y=-.32
	jet.position=Vector3(0,1.14,.26)
	reset()

func _block(parent:Node3D,at:Vector3,size:Vector3,tint:Color,lit:bool=false)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=size
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.roughness=.36
	mat.emission_enabled=lit
	if lit: mat.emission=tint
	mesh.material=mat
	part.mesh=mesh
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position=at
	parent.add_child(part)
	return part

func reset()->void:
	mode=0
	next=BOARD
	charge=0
	remaining=0.0
	grace=0.0
	lift=0.0
	board.hide()
	jet.hide()

func configure(passport:Dictionary, competitive:bool)->void:
	board_level=0 if competitive else int(passport.get("board",0))
	jet_level=0 if competitive else int(passport.get("jet",0))
	manual=not competitive and passport.get("kit")=="manual"
	next=JET if not competitive and passport.get("kit")=="flight" else BOARD

func target()->int:
	return 12-board_level if next==BOARD else 16-jet_level

func coin()->int:
	if mode!=0 or grace>0.0: return 0
	charge=mini(target(),charge+1)
	if manual: return 0
	return activate()

func activate()->int:
	if charge<target() or mode!=0 or grace>0.0: return 0
	mode=next
	next=JET if mode==BOARD else BOARD
	remaining=9.0 if mode==BOARD else 7.0
	charge=0
	board.visible=mode==BOARD
	jet.visible=mode==JET
	return mode

func tick(dt:float,bank:float)->void:
	grace=maxf(0.0,grace-dt)
	remaining=maxf(0.0,remaining-dt)
	if mode==JET:
		lift=4.65*smoothstep(0.0,.65,minf(7.0-remaining,remaining))
		jet.rotation.z=bank
		exhaust.scale.y=.95+.21*sin(remaining*36.0)
	elif mode==BOARD:
		lift=.19+.025*sin(remaining*7.0)
		board.rotation.z=bank
	if mode!=0 and remaining<=0.0:
		if mode==JET: grace=1.2
		mode=0
		lift=0.0
		board.hide()
		jet.hide()

func deflect()->bool:
	if mode==JET or grace>0.0: return true
	if mode!=BOARD: return false
	board.hide()
	mode=0
	lift=0.0
	remaining=0.0
	grace=1.2
	return true

func label_text()->String:
	if mode!=0: return ("JET " if mode==JET else "BOARD ")+str(ceili(remaining))+"s"
	if grace>0.0: return "CLEAR"
	if manual and charge>=target(): return "DOUBLE TAP"
	return ("BOARD " if next==BOARD else "JET ")+str(charge)+"/"+str(target())
