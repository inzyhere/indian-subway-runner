extends RefCounted
## Charge is earned from actual coin contacts, not wallet purchases.
const GearArt = preload("res://scripts/world/powerup_art.gd")
const Catalog=preload("res://scripts/world/gear_catalog.gd")
const BOARD := 1
const JET := 2
# Absolute engine-space flight plane above every authored overpass, including the
# tallest 11.2-unit decorative station span. These are fictional game units.
const JET_CRUISE := 12.4
const JET_DURATION := 7.0
const JET_TRANSITION := 0.65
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
var jet_fraction := 0.0
var board_id:=Catalog.DEFAULT_BOARD
var board_visual:MeshInstance3D
var board := Node3D.new()
var jet := Node3D.new()
var exhaust := Node3D.new()

func mount(actor:Node3D)->void:
	board.name="MonsoonDeck"
	jet.name="PatangPack"
	actor.add_child(board)
	actor.add_child(jet)
	jet.add_child(exhaust)
	board_visual=GearArt.make("board","RoundedMonsoonDeck")
	board.add_child(board_visual)
	jet.add_child(GearArt.make("jet","PatangTwinCanisters"))
	exhaust.add_child(GearArt.make("exhaust","TaperedJetFlames"))
	exhaust.position.y=-.382
	jet.position=Vector3(0,1.14,.30)
	reset()

## Only the home/shop owner can equip a cosmetic; runtime charge/physics
## never allocates or changes mesh during an active gear run.
func select_board(id:String)->bool:
	if not Catalog.valid(id) or mode!=0 or not is_instance_valid(board_visual):return false
	if id==board_id and board_visual.mesh!=null:return true
	board_visual.mesh=GearArt.board_mesh(id)
	board_id=id
	return true

func reset()->void:
	mode=0
	next=BOARD
	charge=0
	remaining=0.0
	grace=0.0
	lift=0.0
	jet_fraction=0.0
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
	remaining=9.0 if mode==BOARD else JET_DURATION
	charge=0
	board.visible=mode==BOARD
	jet.visible=mode==JET
	return mode

# A solid gameplay deck can delay the takeoff or landing transition, but
# never the cruise itself. Hold at the boundary until a clear flight window.
func tick(dt:float,bank:float,bridge_transition_clear:bool=true)->void:
	grace=maxf(0.0,grace-dt)
	var next_remaining:=maxf(0.0,remaining-dt)
	if mode==JET and not bridge_transition_clear:
		if remaining>=JET_DURATION-0.0001:
			next_remaining=JET_DURATION
		elif remaining>=JET_TRANSITION and next_remaining<JET_TRANSITION:
			next_remaining=JET_TRANSITION
	remaining=next_remaining
	if mode==JET:
		jet_fraction=smoothstep(0.0,JET_TRANSITION,minf(JET_DURATION-remaining,remaining))
		apply_support_height(0.0)
		jet.rotation.z=bank
		exhaust.scale.y=.95+.21*sin(remaining*36.0)
	elif mode==BOARD:
		lift=.19+.025*sin(remaining*7.0)
		board.rotation.z=bank
	if mode!=0 and remaining<=0.0:
		if mode==JET: grace=1.2
		mode=0
		lift=0.0
		jet_fraction=0.0
		board.hide()
		jet.hide()

# Ground support keeps advancing while airborne, but cruise height must
# not bob from ground + roof offsets. Blend to one absolute flight plane.
func apply_support_height(support_y:float)->void:
	if mode==JET:
		lift=maxf(0.0,JET_CRUISE-support_y)*jet_fraction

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
