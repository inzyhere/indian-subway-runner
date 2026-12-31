extends RefCounted
## Eight authored fictional platform identities. Uses existing licensed
## building meshes and shared PBR surfaces; no geometry or material allocation
## after register() and no change to platform/staging or collision coordinates.
const ROWS := [
	{"hindi":"चाय चौक","name":"CHAI CHOWK","side":3,"buildings":["Market","Apartment","House"],"facade":true,"tint":Color(.73,.88,.88),"exit":"road_overpass"},
	{"hindi":"मेट्रो नगर","name":"METRO NAGAR","side":3,"buildings":["Market","Apartment"],"facade":true,"tint":Color(.75,.85,.98),"exit":"connector"},
	{"hindi":"गुलमोहर","name":"GULMOHAR","side":1,"buildings":["House","Apartment"],"facade":true,"tint":Color(.77,.92,.75),"exit":"connector"},
	{"hindi":"अनाजपुर","name":"ANAJPUR","side":2,"buildings":["House"],"facade":false,"tint":Color(.86,.70,.53),"exit":"farmland"},
	{"hindi":"कारखाना","name":"KARKHANA","side":3,"buildings":["Market"],"facade":false,"tint":Color(.77,.76,.67),"exit":"road_overpass"},
	{"hindi":"सह्य घाट","name":"SAHYA GHAT","side":0,"buildings":["House"],"facade":false,"tint":Color(.83,.73,.63),"exit":"connector"},
	{"hindi":"नदी रोड","name":"NADI ROAD","side":1,"buildings":["Market","House"],"facade":false,"tint":Color(.60,.80,.86),"exit":"farmland"},
	{"hindi":"लाल बाग","name":"LAL BAGH","side":2,"buildings":["Market","Apartment","House"],"facade":true,"tint":Color(.98,.72,.67),"exit":"road_overpass"},
]
var stations:Array[Dictionary]=[]
var _palette:Dictionary={}

func register(segment:Node3D,platform:Node3D,facade:Node3D)->void:
	if platform==null:
		return
	var entries:Array[Dictionary]=[]
	for raw in platform.find_children("*","MeshInstance3D",true,false):
		var mesh:=raw as MeshInstance3D
		var label:=String(mesh.name)
		if not (label.begins_with("Canopy") or label.begins_with("Lamp")):
			continue
		# Source kit bakes world-relative vertices and sometimes leaves mesh
		# origin at zero. Use bounds rather than unreliable imported name suffix.
		var x:float=(segment.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb()).get_center().x
		var side:=1 if x<0.0 else 2
		var material:=mesh.material_override as StandardMaterial3D
		var colors:Array[Material]=[]
		if label.begins_with("CanopyRoof") and material!=null:
			var id:=material.get_instance_id()
			if not _palette.has(id):
				var options:Array[Material]=[]
				for row in ROWS:
					var tint:=material.duplicate() as StandardMaterial3D
					tint.albedo_color=row["tint"]
					options.append(tint)
				_palette[id]=options
			colors=_palette[id]
		entries.append({"node":mesh,"side":side,"materials":colors})
	var labels:Array[Node]=platform.find_children("*","Label3D",true,false)
	var district:=segment.get_node_or_null("Neighbourhood") as Node3D
	stations.append({"segment":segment,"entries":entries,"labels":labels,"district":district,"facade":facade})

func apply(index:int)->void:
	var theme:Dictionary=ROWS[posmod(index,ROWS.size())]
	for row in stations:
		var segment:=row["segment"] as Node3D
		segment.set_meta("station_variant",index)
		segment.set_meta("station_name",theme["name"])
		for entry in row["entries"]:
			var mesh:=entry["node"] as MeshInstance3D
			mesh.visible=(int(theme["side"])&int(entry["side"]))!=0
			var colors:Array=entry["materials"]
			if not colors.is_empty():
				mesh.material_override=colors[index]
		for item in row["labels"]:
			var label:=item as Label3D
			label.text=theme["hindi"] if bool(label.get_meta("station_hindi",false)) else theme["name"]
		var district:=row["district"] as Node3D
		if district!=null:
			for building in district.get_children():
				if String(building.name).begins_with("NeighbourhoodGround"):
					continue
				var role:=String(building.name).get_slice("_",0)
				(building as Node3D).visible=theme["buildings"].has(role)
		var facade:=row["facade"] as Node3D
		if facade!=null: facade.visible=bool(theme["facade"])
		# Decorative gutter batches correspond to canopy side (no hanging
		# roof strip on an otherwise open platform).
		for bit in [1,2]:
			var gutter:=segment.get_node_or_null("RailwayDetail/CanopyGutter%d"%bit) as Node3D
			if gutter!=null: gutter.visible=(int(theme["side"])&bit)!=0
