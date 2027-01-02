extends RefCounted
## Fictional profiles from user-supplied guide. Only match explicitly authored
## characters to contexts; no inferential demographic/behavior stereotypes.
const PEOPLE:Array[Dictionary]=[{"id":"P01","name":"Sana","age":28,"location":"Nanded","cues":["V01"]},{"id":"P02","name":"Rajan","age":46,"location":"Nanded","cues":["V02"]},{"id":"P03","name":"Farah","age":39,"location":"Nanded","cues":["V03"]},{"id":"P04","name":"Prakash","age":33,"location":"Lonavala","cues":["V04"]},{"id":"P05","name":"Nisha","age":24,"location":"Mumbai","cues":[]},{"id":"P06","name":"Nilesh","age":62,"location":"Mumbai","cues":["V05"]},{"id":"P07","name":"Hina","age":36,"location":"Ahmedabad","cues":["V07"]},{"id":"P08","name":"Zubin","age":29,"location":"Goa","cues":[]},{"id":"P09","name":"Iqbal","age":43,"location":"Jaisalmer","cues":["V08"]},{"id":"P10","name":"Mehar","age":31,"location":"Ludhiana","cues":["V09"]},{"id":"P11","name":"Kabir","age":21,"location":"Delhi","cues":[]},{"id":"P12","name":"Ritu","age":38,"location":"Jammu","cues":["V11"]},{"id":"P13","name":"Suman","age":52,"location":"Lucknow","cues":["V15"]},{"id":"P14","name":"Aman","age":20,"location":"Patna","cues":["V16"]},{"id":"P15","name":"Deb","age":34,"location":"Howrah","cues":["V17"]},{"id":"P16","name":"Ananya","age":42,"location":"Bhubaneswar","cues":["V18"]},{"id":"P17","name":"Leena","age":27,"location":"Nagpur","cues":["V19"]},{"id":"P18","name":"Deepak","age":23,"location":"Ranchi","cues":["V20"]},{"id":"P19","name":"Ayesha","age":35,"location":"Hyderabad","cues":["V22"]},{"id":"P20","name":"Naveen","age":39,"location":"Vijayawada","cues":["V24"]},{"id":"P21","name":"Lakshmi","age":48,"location":"Mandya","cues":["V26"]},{"id":"P22","name":"Kavya","age":30,"location":"Chennai","cues":["V27"]},{"id":"P23","name":"Rafi","age":55,"location":"Alappuzha","cues":["V29"]},{"id":"P24","name":"Maya","age":26,"location":"Darjeeling","cues":["V31"]},{"id":"P25","name":"Rina","age":22,"location":"Jorhat","cues":["V33"]},{"id":"P26","name":"Bijoy","age":41,"location":"Agartala","cues":["V34"]},{"id":"P27","name":"Lalrin","age":32,"location":"Sairang","cues":["V35"]},{"id":"P28","name":"Anil","age":44,"location":"intercity","cues":["V42"]},{"id":"P29","name":"Lata","age":37,"location":"interchange","cues":["V40"]},{"id":"P30","name":"Joseph","age":50,"location":"junction","cues":["V36"]},{"id":"P31","name":"Priya","age":28,"location":"terminal","cues":["V43"]},{"id":"P32","name":"Imran","age":40,"location":"forecourt","cues":["V44"]}]
const ROUTES:Dictionary={"01":["P01","P02","P03","P28"],"02":["P04","P05","P06","P28"],"03":["P05","P06","P29","P31"],"04":["P08","P04","P28","P32"],"05":["P07","P05","P29","P32"],"06":["P09","P28","P29","P32"],"07":["P10","P11","P28","P31"],"08":["P11","P09","P29","P32"],"09":["P12","P11","P28","P31"],"10":["P12","P28","P29","P31"],"11":["P10","P28","P29","P31"],"12":["P11","P28","P29","P31"],"13":["P13","P11","P28","P29"],"14":["P14","P28","P29","P31"],"15":["P15","P29","P30","P31"],"16":["P16","P15","P29","P31"],"17":["P17","P28","P30","P31"],"18":["P18","P16","P28","P30"],"19":["P17","P28","P29","P30"],"20":["P19","P28","P30","P31"],"21":["P20","P28","P29","P31"],"22":["P20","P28","P29","P31"],"23":["P21","P28","P29","P31"],"24":["P22","P28","P29","P31"],"25":["P22","P28","P29","P31"],"26":["P23","P28","P29","P32"],"27":["P22","P21","P28","P31"],"28":["P24","P28","P29","P31"],"29":["P24","P15","P28","P31"],"30":["P25","P28","P29","P31"],"31":["P26","P28","P29","P31"],"32":["P27","P28","P29","P31"],"33":["P33","P28","P29","P31"],"34":["P34","P28","P29","P31"],"35":["P35","P28","P29","P31"],"36":["P39","P28","P29","P31"],"37":["P36","P28","P29","P31"],"38":["P37","P28","P29","P31"],"39":["P38","P28","P29","P31"],"40":["P40","P28","P29","P31"]}
const SITUATIONS:Array[Dictionary]=[{"id":"S01","name":"Forgotten tiffin","stage":"boarding"},{"id":"S02","name":"Chai round","stage":"boarding"},{"id":"S03","name":"A lost meeting point","stage":"boarding"},{"id":"S04","name":"Information queue","stage":"boarding"},{"id":"S05","name":"Help with baggage","stage":"boarding"},{"id":"S06","name":"Rain reaches the roof","stage":"boarding"},{"id":"S07","name":"Closed kiosk","stage":"boarding"},{"id":"S08","name":"Boarding wave","stage":"journey"},{"id":"S09","name":"Seat exchange","stage":"journey"},{"id":"S10","name":"Ticket check","stage":"journey"},{"id":"S11","name":"Delayed departure","stage":"journey"},{"id":"S12","name":"River or valley","stage":"journey"},{"id":"S13","name":"Tunnel and exit","stage":"journey"},{"id":"S14","name":"Night carriage","stage":"journey"},{"id":"S15","name":"Arrival","stage":"arrival"},{"id":"S16","name":"Stuck wheel","stage":"arrival"},{"id":"S17","name":"Missing item","stage":"arrival"},{"id":"S18","name":"Exit surge","stage":"arrival"},{"id":"S19","name":"Local pickup","stage":"arrival"},{"id":"S20","name":"Festival return","stage":"arrival"},{"id":"S21","name":"Interrupted run","stage":"arrival"}]
const MANIFEST="res://assets/models/v20/npcs/manifest.json"
const EXPANSION_MANIFEST="res://assets/models/v21/npcs/manifest.json"
static func model_path(id:String)->String:return "res://assets/models/%s/npcs/%s.glb"%["v21" if id.substr(1).to_int()>=33 else "v20",id]
static func _manifest(path:String)->Dictionary:
	if not FileAccess.file_exists(path):return {}
	var raw=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not raw is Dictionary or raw.get("verified",false)!=true:return {}
	return raw
static func person(id:String)->Dictionary:
	for row in PEOPLE:
		if row.id==id:return row
	for row in _manifest(EXPANSION_MANIFEST).get("people",[]):
		if row is Dictionary and row.get("id","")==id:return row
	return {}
static func available()->Array[String]:
	var result:Array[String]=[]
	for path in [MANIFEST,EXPANSION_MANIFEST]:
		var m:=_manifest(path)
		for id in m.get("ids",[]):
			if not person(String(id)).is_empty() and ResourceLoader.exists(model_path(String(id))) and not result.has(id):result.append(String(id))
	return result
static func cast(route:String,ids:Array[String])->Array[String]:
	var out:Array[String]=[]
	for id in ROUTES.get(route,[]):
		if ids.has(id) and not out.has(id):out.append(id)
	for id in ["P28","P29","P30","P31","P32"]:
		if out.size()>=4:break
		if ids.has(id) and not out.has(id):out.append(id)
	return out
