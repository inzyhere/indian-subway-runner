extends RefCounted
## V19 original roster and earned-coin prices. The release manifest remains
## the readiness gate: no missing or placeholder model enters the live catalog.
const IDS:Array[String]=["r01", "r02", "r03", "r04", "r05", "r06", "r07", "r08", "r09", "r10", "r11", "r12", "r13", "r14", "r15", "r16", "r17", "r18", "r19", "r20", "r21", "r22", "r23", "r24", "r25", "r26", "c01", "c02", "c03", "c04", "c05", "c06"]
const FREE:Array[String]=["r01","r02"]
const CHASERS:Array[String]=["c01","c02","c03","c04","c05","c06"]
const PRICES:Dictionary={"r01": 0, "r02": 0, "r03": 500000, "r04": 500000, "r05": 500000, "r06": 500000, "r07": 500000, "r08": 1000000, "r09": 1000000, "r10": 1000000, "r11": 1000000, "r12": 1000000, "r13": 1500000, "r14": 1500000, "r15": 1500000, "r16": 1500000, "r17": 1500000, "r18": 2000000, "r19": 2000000, "r20": 2000000, "r21": 2000000, "r22": 2000000, "r23": 2500000, "r24": 2500000, "r25": 2500000, "r26": 2500000, "c01": 2500000, "c02": 3000000, "c03": 3000000, "c04": 3000000, "c05": 3000000, "c06": 3000000}
const NAMES:Dictionary={"r01": "Aarav Kulkarni", "r02": "Zoya Khan", "r03": "Karthik Reddy", "r04": "Priya Menon", "r05": "Rohan Verma", "r06": "Kavya Joshi", "r07": "Siddharth Das", "r08": "Tenzin Bhutia", "r09": "Arjun Malhotra", "r10": "Nandini Rao", "r11": "Imran Siddiqui", "r12": "Diya Sharma", "r13": "Prakash Mandal", "r14": "Ritu Kumari", "r15": "Devendra Pawar", "r16": "Sneha Deshpande", "r17": "Bikramjit Roy", "r18": "Lakshmi Narayanan", "r19": "Manoj Nayak", "r20": "Farheen Bano", "r21": "Nikhil Naik", "r22": "Aishwarya Gowda", "r23": "Sameer Qureshi", "r24": "Chongloi Kuki", "r25": "Raghavendra Joshi", "r26": "Pooja Choudhary", "c01": "Vikram Deshmukh", "c02": "Rajeshwari Nair", "c03": "Harpreet Singh Gill", "c04": "Meenakshi Iyer", "c05": "Rameshwar Tiwari", "c06": "Ananya Chatterjee"}
const METADATA:Dictionary={"r01": {"id": "r01", "name": "Aarav Kulkarni", "description": "Mumbai · College Sprinter", "gender": "M", "category": "runner", "price": 0, "color": "#B94D30", "voice_bank": "adult_male", "image": "res://assets/skins/v19/portraits/r01.png", "model": "res://assets/skins/v19/r01.tres"}, "r02": {"id": "r02", "name": "Zoya Khan", "description": "Old Delhi · Streetwear Vlogger", "gender": "F", "category": "runner", "price": 0, "color": "#2F6D97", "voice_bank": "adult_female", "image": "res://assets/skins/v19/portraits/r02.png", "model": "res://assets/skins/v19/r02.tres"}, "r03": {"id": "r03", "name": "Karthik Reddy", "description": "Hyderabad · Bike Delivery Rider", "gender": "M", "category": "runner", "price": 500000, "color": "#E7A025", "voice_bank": "adult_male", "image": "res://assets/skins/v19/portraits/r03.png", "model": "res://assets/skins/v19/r03.tres"}, "r04": {"id": "r04", "name": "Priya Menon", "description": "Thiruvananthapuram · UX Designer", "gender": "F", "category": "runner", "price": 500000, "color": "#168A89", "voice_bank": "adult_female", "image": "res://assets/skins/v19/portraits/r04.png", "model": "res://assets/skins/v19/r04.tres"}, "r05": {"id": "r05", "name": "Rohan Verma", "description": "Jaipur · Folk Parkour Artist", "gender": "M", "category": "runner", "price": 500000, "color": "#304C86", "voice_bank": "adult_male", "image": "res://assets/skins/v19/portraits/r05.png", "model": "res://assets/skins/v19/r05.tres"}, "r06": {"id": "r06", "name": "Kavya Joshi", "description": "Ahmedabad · Garba Choreographer", "gender": "F", "category": "runner", "price": 500000, "color": "#C84D76", "voice_bank": "adult_female", "image": "res://assets/skins/v19/portraits/r06.png", "model": "res://assets/skins/v19/r06.tres"}, "r07": {"id": "r07", "name": "Siddharth Das", "description": "Guwahati · Indie Musician", "gender": "M", "category": "runner", "price": 500000, "color": "#687849", "voice_bank": "adult_male", "image": "res://assets/skins/v19/portraits/r07.png", "model": "res://assets/skins/v19/r07.tres"}, "r08": {"id": "r08", "name": "Tenzin Bhutia", "description": "Gangtok · Mountain Guide", "gender": "F", "category": "runner", "price": 1000000, "color": "#E87362", "voice_bank": "adult_female", "image": "res://assets/skins/v19/portraits/r08.png", "model": "res://assets/skins/v19/r08.tres"}, "r09": {"id": "r09", "name": "Arjun Malhotra", "description": "Chandigarh · Fitness Coach", "gender": "M", "category": "runner", "price": 1000000, "color": "#246BD0", "voice_bank": "adult_male", "image": "res://assets/skins/v19/portraits/r09.png", "model": "res://assets/skins/v19/r09.tres"}, "r10": {"id": "r10", "name": "Nandini Rao", "description": "Bengaluru · Cloud Engineer", "gender": "F", "category": "runner", "price": 1000000, "color": "#258A65", "voice_bank": "adult_female", "image": "res://assets/skins/v19/portraits/r10.png", "model": "res://assets/skins/v19/r10.tres"}, "r11": {"id": "r11", "name": "Imran Siddiqui", "description": "Lucknow · Chikankari Artisan", "gender": "M", "category": "runner", "price": 1000000, "color": "#EDE9DE", "voice_bank": "adult_male", "image": "res://assets/skins/v19/portraits/r11.png", "model": "res://assets/skins/v19/r11.tres"}, "r12": {"id": "r12", "name": "Diya Sharma", "description": "Shimla · Adventure Blogger", "gender": "F", "category": "runner", "price": 1000000, "color": "#D5A32E", "voice_bank": "adult_female", "image": "res://assets/skins/v19/portraits/r12.png", "model": "res://assets/skins/v19/r12.tres"}, "r13": {"id": "r13", "name": "Prakash Mandal", "description": "Patna · Civil Exam Aspirant", "gender": "M", "category": "runner", "price": 1500000, "color": "#72A9D3", "voice_bank": "adult_male", "image": "res://assets/skins/v19/portraits/r13.png", "model": "res://assets/skins/v19/r13.tres"}, "r14": {"id": "r14", "name": "Ritu Kumari", "description": "Ranchi · State Hockey Player", "gender": "F", "category": "runner", "price": 1500000, "color": "#8D2945", "voice_bank": "adult_female", "image": "res://assets/skins/v19/portraits/r14.png", "model": "res://assets/skins/v19/r14.tres"}, "r15": {"id": "r15", "name": "Devendra Pawar", "description": "Indore · Street Food Chef", "gender": "M", "category": "runner", "price": 1500000, "color": "#DC8528", "voice_bank": "adult_male", "image": "res://assets/skins/v19/portraits/r15.png", "model": "res://assets/skins/v19/r15.tres"}, "r16": {"id": "r16", "name": "Sneha Deshpande", "description": "Nagpur · Architecture Student", "gender": "F", "category": "runner", "price": 1500000, "color": "#E87940", "voice_bank": "adult_female", "image": "res://assets/skins/v19/portraits/r16.png", "model": "res://assets/skins/v19/r16.tres"}, "r17": {"id": "r17", "name": "Bikramjit Roy", "description": "Siliguri · Tea Estate Mechanic", "gender": "M", "category": "runner", "price": 1500000, "color": "#346644", "voice_bank": "adult_male", "image": "res://assets/skins/v19/portraits/r17.png", "model": "res://assets/skins/v19/r17.tres"}, "r18": {"id": "r18", "name": "Lakshmi Narayanan", "description": "Madurai · Classical Dancer", "gender": "F", "category": "runner", "price": 2000000, "color": "#643B91", "voice_bank": "adult_female", "image": "res://assets/skins/v19/portraits/r18.png", "model": "res://assets/skins/v19/r18.tres"}, "r19": {"id": "r19", "name": "Manoj Nayak", "description": "Bhubaneswar · Sand Artist", "gender": "M", "category": "runner", "price": 2000000, "color": "#18A4A8", "voice_bank": "adult_male", "image": "res://assets/skins/v19/portraits/r19.png", "model": "res://assets/skins/v19/r19.tres"}, "r20": {"id": "r20", "name": "Farheen Bano", "description": "Bhopal · Pediatric Nurse", "gender": "F", "category": "runner", "price": 2000000, "color": "#87B9D0", "voice_bank": "adult_female", "image": "res://assets/skins/v19/portraits/r20.png", "model": "res://assets/skins/v19/r20.tres"}, "r21": {"id": "r21", "name": "Nikhil Naik", "description": "Panaji · Beach DJ", "gender": "M", "category": "runner", "price": 2000000, "color": "#F29849", "voice_bank": "adult_male", "image": "res://assets/skins/v19/portraits/r21.png", "model": "res://assets/skins/v19/r21.tres"}, "r22": {"id": "r22", "name": "Aishwarya Gowda", "description": "Mysuru · Botanist", "gender": "F", "category": "runner", "price": 2000000, "color": "#A9C944", "voice_bank": "adult_female", "image": "res://assets/skins/v19/portraits/r22.png", "model": "res://assets/skins/v19/r22.tres"}, "r23": {"id": "r23", "name": "Sameer Qureshi", "description": "Srinagar · Landscape Photographer", "gender": "M", "category": "runner", "price": 2500000, "color": "#803F52", "voice_bank": "adult_male", "image": "res://assets/skins/v19/portraits/r23.png", "model": "res://assets/skins/v19/r23.tres"}, "r24": {"id": "r24", "name": "Chongloi Kuki", "description": "Imphal · Martial Arts Coach", "gender": "F", "category": "runner", "price": 2500000, "color": "#C23841", "voice_bank": "adult_female", "image": "res://assets/skins/v19/portraits/r24.png", "model": "res://assets/skins/v19/r24.tres"}, "r25": {"id": "r25", "name": "Raghavendra Joshi", "description": "Dehradun · Trail Runner", "gender": "M", "category": "runner", "price": 2500000, "color": "#E1C239", "voice_bank": "adult_male", "image": "res://assets/skins/v19/portraits/r25.png", "model": "res://assets/skins/v19/r25.tres"}, "r26": {"id": "r26", "name": "Pooja Choudhary", "description": "Raipur · Robotics Engineer", "gender": "F", "category": "runner", "price": 2500000, "color": "#2975D4", "voice_bank": "adult_female", "image": "res://assets/skins/v19/portraits/r26.png", "model": "res://assets/skins/v19/r26.tres"}, "c01": {"id": "c01", "name": "Vikram Deshmukh", "description": "Pune · Senior Ticket Checker", "gender": "M", "category": "chaser", "price": 2500000, "color": "#172B40", "voice_bank": "adult_male", "image": "res://assets/skins/v19/portraits/c01.png", "model": "res://assets/skins/v19/c01.tres"}, "c02": {"id": "c02", "name": "Rajeshwari Nair", "description": "Kochi · RPF Inspector", "gender": "F", "category": "chaser", "price": 3000000, "color": "#B69A68", "voice_bank": "adult_female", "image": "res://assets/skins/v19/portraits/c02.png", "model": "res://assets/skins/v19/c02.tres"}, "c03": {"id": "c03", "name": "Harpreet Singh Gill", "description": "Amritsar · Station Constable", "gender": "M", "category": "chaser", "price": 3000000, "color": "#ECA32D", "voice_bank": "adult_male", "image": "res://assets/skins/v19/portraits/c03.png", "model": "res://assets/skins/v19/c03.tres"}, "c04": {"id": "c04", "name": "Meenakshi Iyer", "description": "Chennai · Commuter Victim", "gender": "F", "category": "chaser", "price": 3000000, "color": "#AF293B", "voice_bank": "adult_female", "image": "res://assets/skins/v19/portraits/c04.png", "model": "res://assets/skins/v19/c04.tres"}, "c05": {"id": "c05", "name": "Rameshwar Tiwari", "description": "Varanasi · Platform Guard", "gender": "M", "category": "chaser", "price": 3000000, "color": "#626D40", "voice_bank": "adult_male", "image": "res://assets/skins/v19/portraits/c05.png", "model": "res://assets/skins/v19/c05.tres"}, "c06": {"id": "c06", "name": "Ananya Chatterjee", "description": "Kolkata · Journalist Victim", "gender": "F", "category": "chaser", "price": 3000000, "color": "#D2A345", "voice_bank": "adult_female", "image": "res://assets/skins/v19/portraits/c06.png", "model": "res://assets/skins/v19/c06.tres"}}
const MANIFEST_PATH:String="res://assets/skins/v19/manifest.json"
static var _ready_checked:bool=false
static var _ready:bool=false

static func has(id:String)->bool:
	return PRICES.has(id)

static func price(id:String)->int:
	return int(PRICES.get(id,-1))

static func default_owned()->Array[String]:
	return FREE.duplicate()

static func model_path(id:String)->String:
	return String(METADATA[id]["model"]) if has(id) else ""

static func scene_path(id:String,near:bool=false)->String:
	return "res://assets/models/v19/%s_%s.glb"%[id,"near" if near else "mobile"] if has(id) else ""

static func portrait_path(id:String)->String:
	return String(METADATA[id]["image"]) if has(id) else ""

static func verified_ready()->bool:
	if _ready_checked:return _ready
	_ready_checked=true
	if not FileAccess.file_exists(MANIFEST_PATH):return false
	var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if not parsed is Dictionary or parsed.get("verified")!=true:return false
	var ids:Variant=parsed.get("ids")
	if not ids is Array or ids.size()!=32:return false
	for id in IDS:
		if not ids.has(id) or not ResourceLoader.exists(model_path(id)):return false
		if not ResourceLoader.exists(scene_path(id)) or not ResourceLoader.exists(scene_path(id,true)):return false
	_ready=true
	return _ready

## Ownership is only a user-player entitlement. Six chasers remain available
## as NPCs independent of store purchases. No character ever chases itself.
static func owner_for(runner:String)->String:
	if not has(runner):return ""
	var start:=IDS.find(runner)%CHASERS.size()
	for offset in range(CHASERS.size()):
		var id:=CHASERS[(start+offset)%CHASERS.size()]
		if id!=runner:return id
	return ""

## Additive and non-destructive migration: preserve old legacy possessions and
## wallet; existing old forms never confer a new V19 paid character for free.
static func migrate_payload(current:Dictionary)->Dictionary:
	var next:=current.duplicate(true)
	var owned:Array=next.get("owned_outfits",[])
	for id in FREE:
		if not owned.has(id):owned.append(id)
	next["owned_outfits"]=owned
	var selected:String=String(next.get("selected_outfit","r01"))
	if not has(selected) or not owned.has(selected):next["selected_outfit"]="r01"
	return next

## Validate any caller-supplied price against the immutable catalog; old
## legacy purchase paths must never unlock the new roster with tokens.
static func purchase_allowed(id:String,quoted_price:int=-1)->bool:
	var cost:=price(id)
	return cost>0 and (quoted_price<0 or quoted_price==cost)

## Pure transaction policy: no unknown item, no entitlement without exact
## earned-coin debit and never charge a free character. Save commits atomically.
static func purchase_candidate(current:Dictionary,id:String,quote:int=-1)->Dictionary:
	if not purchase_allowed(id,quote):return {}
	var owned:Variant=current.get("owned_outfits",[])
	var wallet:Variant=current.get("coins_wallet",-1)
	if not owned is Array or owned.has(id) or owned.size()>=256:return {}
	if not (wallet is int or wallet is float) or not is_finite(float(wallet)) or float(wallet)!=floor(float(wallet)) or int(wallet)<price(id):return {}
	var next:=current.duplicate(true)
	next["coins_wallet"]=int(wallet)-price(id)
	next["owned_outfits"].append(id)
	next["selected_outfit"]=id
	return next

static func display_price(id:String)->String:
	var cost:=price(id)
	return "FREE" if cost==0 else ("%dL COINS"%int(cost/100000) if cost>=100000 else "%d COINS"%cost)
