extends RefCounted
## India by Rail: original fictional runner chapters inspired by the supplied
## 75-page research guide. No live timetable or surveyed access information.
const MANIFEST="res://assets/models/v20/world/chapter_manifest.json"
const EXPANSION_MANIFEST="res://assets/models/v21/world/chapter_manifest.json"
const STARTERS:Array[String]=["01","02","25"]
const GOAL_METERS:=1000
const ROWS:Array[Dictionary]=[{"id":"01","title":"Manmad to Hazur Sahib Nanded","landmark":"Hazur Sahib Nanded","region":"Maharashtra","biome":"dry","starter":true},{"id":"02","title":"Mumbai to Pune via the Ghats","landmark":"Sahyadri Ghats","region":"Maharashtra","biome":"ghat","starter":true},{"id":"03","title":"Mumbai suburban railway","landmark":"Mumbai Local","region":"Maharashtra","biome":"city","starter":false},{"id":"04","title":"Roha to Thokur via Madgaon","landmark":"Konkan Coast","region":"Maharashtra / Goa / Karnataka","biome":"coast","starter":false},{"id":"05","title":"Ahmedabad to Mumbai Central","landmark":"Ahmedabad","region":"Gujarat / Maharashtra","biome":"city","starter":false},{"id":"06","title":"Jodhpur to Jaisalmer","landmark":"Jaisalmer","region":"Rajasthan","biome":"desert","starter":false},{"id":"07","title":"Delhi to Amritsar","landmark":"Amritsar","region":"Delhi / Punjab","biome":"fields","starter":false},{"id":"08","title":"Delhi to Jaipur and Ajmer","landmark":"Jaipur / Ajmer","region":"Delhi / Rajasthan","biome":"dry","starter":false},{"id":"09","title":"Jammu Tawi to Katra and beyond","landmark":"Katra Hills","region":"Jammu / Kashmir","biome":"mountain","starter":false},{"id":"10","title":"Kalka to Shimla","landmark":"Shimla","region":"Himachal Pradesh","biome":"mountain","starter":false},{"id":"11","title":"Pathankot to Joginder Nagar","landmark":"Kangra Valley","region":"Punjab / Himachal Pradesh","biome":"mountain","starter":false},{"id":"12","title":"Delhi to Dehradun","landmark":"Dehradun","region":"Uttarakhand","biome":"foothill","starter":false},{"id":"13","title":"Lucknow to Varanasi via Prayagraj","landmark":"Varanasi","region":"Uttar Pradesh","biome":"city","starter":false},{"id":"14","title":"Patna to Gaya","landmark":"Gaya","region":"Bihar","biome":"fields","starter":false},{"id":"15","title":"Howrah to Barddhaman","landmark":"Howrah","region":"West Bengal","biome":"city","starter":false},{"id":"16","title":"Kharagpur to Bhubaneswar and Puri","landmark":"Puri","region":"Odisha","biome":"coast","starter":false},{"id":"17","title":"Nagpur to Raipur and Bilaspur","landmark":"Bilaspur","region":"Maharashtra / Chhattisgarh","biome":"yard","starter":false},{"id":"18","title":"Ranchi to Rourkela and Sambalpur","landmark":"Sambalpur","region":"Jharkhand / Odisha","biome":"forest","starter":false},{"id":"19","title":"Bhopal to Jabalpur","landmark":"Jabalpur","region":"Madhya Pradesh","biome":"forest","starter":false},{"id":"20","title":"Secunderabad to Kurnool","landmark":"Kurnool","region":"Telangana / Andhra Pradesh","biome":"dry","starter":false},{"id":"21","title":"Vijayawada to Rajamahendravaram","landmark":"Rajamahendravaram","region":"Andhra Pradesh","biome":"river","starter":false},{"id":"22","title":"Visakhapatnam to Araku","landmark":"Araku","region":"Andhra Pradesh","biome":"ghat","starter":false},{"id":"23","title":"Bengaluru to Mysuru via Mandya","landmark":"Mysuru","region":"Karnataka","biome":"fields","starter":false},{"id":"24","title":"Chennai Central to Coimbatore","landmark":"Coimbatore","region":"Tamil Nadu","biome":"city","starter":false},{"id":"25","title":"Mandapam to Rameswaram","landmark":"Pamban Crossing","region":"Tamil Nadu","biome":"coast","starter":true},{"id":"26","title":"Alappuzha to Thiruvananthapuram","landmark":"Alappuzha","region":"Kerala","biome":"coast","starter":false},{"id":"27","title":"Mettupalayam to Udagamandalam","landmark":"Nilgiri Hills","region":"Tamil Nadu","biome":"mountain","starter":false},{"id":"28","title":"New Jalpaiguri to Darjeeling","landmark":"Darjeeling","region":"West Bengal","biome":"mountain","starter":false},{"id":"29","title":"Dooars via New Mal and Chalsa","landmark":"Dooars","region":"West Bengal","biome":"forest","starter":false},{"id":"30","title":"Guwahati to Upper Assam","landmark":"Upper Assam","region":"Assam","biome":"river","starter":false},{"id":"31","title":"Lumding to Agartala","landmark":"Agartala","region":"Assam / Tripura","biome":"forest","starter":false},{"id":"32","title":"Bairabi to Sairang","landmark":"Sairang","region":"Mizoram","biome":"mountain","starter":false},{"id":"33","title":"Kutch Salt Plains","landmark":"Bhuj","region":"Gujarat","biome":"desert","starter":false},{"id":"34","title":"Tungabhadra Heritage","landmark":"Hampi","region":"Karnataka","biome":"dry","starter":false},{"id":"35","title":"Chambal Sandstone","landmark":"Gwalior","region":"Madhya Pradesh","biome":"dry","starter":false},{"id":"36","title":"Malwa Plateau","landmark":"Indore","region":"Madhya Pradesh","biome":"fields","starter":false},{"id":"37","title":"Barak Valley","landmark":"Silchar","region":"Assam","biome":"river","starter":false},{"id":"38","title":"Southern Tip","landmark":"Kanyakumari","region":"Tamil Nadu","biome":"coast","starter":false},{"id":"39","title":"Coal Country","landmark":"Dhanbad","region":"Jharkhand","biome":"yard","starter":false},{"id":"40","title":"Mahanadi Waterside","landmark":"Cuttack","region":"Odisha","biome":"river","starter":false}]
static var _checked:=false
static var _available:Array[String]=[]
static var _enabled:=false

static func reset_cache()->void:
	_checked=false
	_available.clear()
	_enabled=false

static func available_ids()->Array[String]:
	if not _checked:
		_checked=true
		for manifest in [MANIFEST,EXPANSION_MANIFEST]:
			if not FileAccess.file_exists(manifest):continue
			var data=JSON.parse_string(FileAccess.get_file_as_string(manifest))
			if data is Dictionary and data.get("verified",false)==true and data.get("ids") is Array:
				for raw in data.ids:
					var id:=String(raw)
					if valid_id(id) and ResourceLoader.exists(scene_path(id)) and ResourceLoader.exists(scenery_path(id)) and not _available.has(id):_available.append(id)
		_enabled=STARTERS.all(func(id):return _available.has(id))
	return _available.duplicate()

static func enabled()->bool:
	available_ids()
	return _enabled

static func scene_path(id:String)->String:
	return "res://assets/models/%s/world/world_route_%s.glb"%["v21" if id.to_int()>=33 else "v20",id]

static func scenery_path(id:String)->String:
	return scene_path(id).replace(".glb","_scenery.glb")

static func row(id:String)->Dictionary:
	for item in ROWS:
		if item.id==id:return item
	return {}

static func valid_id(id:String)->bool:
	return not row(id).is_empty()

static func state_valid(data:Dictionary)->bool:
	var best=data.get("chapter_best",{})
	if not best is Dictionary or best.size()>ROWS.size():return false
	for id in best:
		if not id is String or not valid_id(id):return false
		var value=best[id]
		if not (value is int or value is float) or not is_finite(float(value)) or value<0 or value>1000000000 or floor(float(value))!=float(value):return false
	for key in ["selected_chapter","active_chapter"]:
		var id=data.get(key,"")
		if not id is String or (not id.is_empty() and not valid_id(id)):return false
	return true

## Completion counts are derived from the best distance, not arbitrary save
## flags. Each distinct chapter can unlock one more chapter.
static func unlocked_ids(data:Dictionary,available:Array[String])->Array[String]:
	var result:Array[String]=[]
	for id in STARTERS:
		if available.has(id):result.append(id)
	var best:Dictionary=data.get("chapter_best",{})
	var completed:=0
	for id in best:
		if valid_id(String(id)) and available.has(id) and int(best[id])>=GOAL_METERS:completed+=1
	for item in ROWS:
		var id:=String(item.id)
		if completed<=0:break
		if STARTERS.has(id) or not available.has(id):continue
		result.append(id)
		completed-=1
	return result

static func selected(data:Dictionary,available:Array[String])->String:
	var choices:=unlocked_ids(data,available)
	var stored:=String(data.get("selected_chapter","01"))
	return stored if choices.has(stored) else (choices[0] if not choices.is_empty() else "")

static func normalize(data:Dictionary)->Dictionary:
	var next:=data
	next["chapter_best"]=next.get("chapter_best",{})
	for id in next.chapter_best:next.chapter_best[id]=int(next.chapter_best[id])
	next["active_chapter"]=String(next.get("active_chapter",""))
	next["selected_chapter"]=selected(next,available_ids())
	return next

static func select_candidate(data:Dictionary,id:String,available:Array[String])->Dictionary:
	if not unlocked_ids(data,available).has(id) or int(data.get("active_run",0))!=0:return {}
	var next:=data.duplicate(true)
	next["selected_chapter"]=id
	next["chapter_best"]=next.get("chapter_best",{})
	next["active_chapter"]=""
	return next

static func record_finish(data:Dictionary,distance:float)->Dictionary:
	var chapter:=String(data.get("active_chapter",""))
	if valid_id(chapter):
		var best:Dictionary=data.get("chapter_best",{})
		best[chapter]=maxi(int(best.get(chapter,0)),int(clampf(distance,0,1000000000)))
		data["chapter_best"]=best
	data["active_chapter"]=""
	return data

## Weather is a deterministic art recipe, not live observed weather.
static func weather(id:String,seed:int)->String:
	var biome:=String(row(id).get("biome","city"))
	if biome=="desert" or biome=="dry":return "wet" if posmod(seed,7)==0 else "dry"
	return "wet" if posmod(seed+id.to_int(),3)==0 else "dry"
