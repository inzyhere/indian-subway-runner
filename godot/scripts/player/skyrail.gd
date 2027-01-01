extends RefCounted
## Charge is earned from actual coin contacts, not wallet purchases.
const BOARD := 1
const JET := 2
const Art = preload("res://scripts/world/skyrail_art.gd")
const LOCAL := "res://assets/gear_local/"
var designs: Dictionary = {}
var selected := ""
var deck: MeshInstance3D
var magnet: ArrayMesh
var _preference := ""
var mode := 0
var next := BOARD
var charge := 0
var remaining := 0.0
var grace := 0.0
var lift := 0.0
var board := Node3D.new()
var jet := Node3D.new()
var exhaust := Node3D.new()

# Only discover art already packaged with the game. A saved value is a display
# name, never a file path. Loading other designs waits for an explicit preview.
func mount(actor: Node3D, folder: String = "") -> void:
	_preference = folder.path_join("skyrail.cfg") if not folder.is_empty() else ""
	if DirAccess.dir_exists_absolute(LOCAL):
		var files := ResourceLoader.list_directory(LOCAL)
		files.sort()
		for file in files:
			if not file.ends_with(".tres") or not file.left(2).is_valid_int() or file.substr(2,1) != "_":
				continue
			var title := file.get_basename().substr(3).replace("_"," ").strip_edges()
			if not title.is_empty() and title.length() <= 32:
				designs[title] = LOCAL + file
	if designs.is_empty():
		_builtins()
	var saved := ConfigFile.new()
	if not _preference.is_empty() and saved.load(_preference) == OK:
		var choice: Variant = saved.get_value("gear","board","")
		if choice is String and designs.has(choice):
			selected = choice
	if selected.is_empty():
		selected = designs.keys()[0]
	var face := preview(selected)
	if face == null:
		_builtins()
		selected = Art.BOARDS[0]
		face = preview(selected)
	board.name = "Hoverboard"
	jet.name = "PatangPack"
	actor.add_child(board)
	actor.add_child(jet)
	jet.add_child(exhaust)
	deck = Art.part("Deck", face)
	board.add_child(deck)
	_align_deck()
	magnet = _custom(LOCAL+"magnet.tres")
	if magnet == null:
		magnet = Art.mesh_for("magnet")
	var pack := _custom(LOCAL+"jet.tres")
	if pack != null:
		exhaust.scale.x = .74
	else:
		pack = Art.mesh_for("jet")
	jet.add_child(Art.part("Canisters",pack))
	exhaust.add_child(Art.part("Plumes",Art.mesh_for("exhaust")))
	exhaust.position.y = -.386
	jet.position = Vector3(0,1.14,.30)
	reset()

func _builtins() -> void:
	designs.clear()
	for title in Art.BOARDS:
		designs[title] = ""

func _custom(path: String) -> ArrayMesh:
	if not ResourceLoader.exists(path,"ArrayMesh"):
		return null
	var mesh := load(path) as ArrayMesh
	if mesh == null or mesh.get_surface_count() != 1:
		return null
	var mat := mesh.surface_get_material(0) as StandardMaterial3D
	if mat == null or mat.albedo_texture == null:
		return null
	return mesh

func preview(title: String) -> ArrayMesh:
	if not designs.has(title):
		return null
	var path: String = designs[title]
	return Art.mesh_for(title) if path.is_empty() else _custom(path)

func _align_deck() -> void:
	# Original rig sole markers range from .061 to .070 in the riding pose.
	# Local deck surfaces are normalized around .047 in model space.
	deck.position.y = 0.0 if designs[selected] == "" else .018

func equip(title: String) -> Error:
	if mode != 0 or not is_instance_valid(deck):
		return ERR_BUSY
	var face := preview(title)
	if face == null:
		return ERR_INVALID_DATA
	if not _preference.is_empty():
		var saved := ConfigFile.new()
		saved.set_value("gear","board",title)
		var temp := _preference+".tmp"
		var err := saved.save(temp)
		if err != OK:
			return err
		err = DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(_preference))
		if err != OK:
			return err
	selected = title
	deck.mesh = face
	_align_deck()
	return OK

func reset()->void:
	mode=0
	next=BOARD
	charge=0
	remaining=0.0
	grace=0.0
	lift=0.0
	board.hide()
	jet.hide()

func target()->int:
	return 12 if next==BOARD else 16

func coin()->int:
	if mode!=0 or grace>0.0: return 0
	charge+=1
	if charge<target(): return 0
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
	return ("BOARD " if next==BOARD else "JET ")+str(charge)+"/"+str(target())
