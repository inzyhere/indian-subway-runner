extends SceneTree
const Gen=preload("res://scripts/world/run_generation.gd")
const Route=preload("res://scripts/world/route_planner.gd")
const Intro=preload("res://scripts/world/intro_course.gd")
const Station=preload("res://scripts/world/station_variants.gd")
const Store=preload("res://scripts/save/progress_store.gd")
var checks:=0
var failures:=0

func _initialize()->void:
	call_deferred("run")

func require(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<30: printerr("FAIL: ",why)

func run()->void:
	var stations:Dictionary={}
	var formations:Dictionary={}
	var opening_patterns:Dictionary={}
	var certificates:=0
	for seed_value in range(10000):
		var descriptor:=Gen.describe(seed_value)
		stations[descriptor["station"]]=true
		formations[descriptor["formation"]]=true
		var a:=Route.new()
		var b:=Route.new()
		a.reset(seed_value)
		b.reset(seed_value)
		var previous:=Route.FIRST_CENTER
		var lane:=1
		var last_pattern:=-1
		var bag:Dictionary={}
		var seq:=[]
		for i in range(10):
			var speed:=18.0+float(posmod(seed_value+i*7,19))
			var wave:=a.pop_ready(previous,speed)
			require(wave==b.pop_ready(previous,speed),"deterministic replay")
			require(int(wave["pattern_id"])>=0 and Route.certify(wave),"seed macro certified")
			require(absf(float(wave["start"])-previous)<.001 and int(wave["entry_lane"])==lane,"entry and exit continuity")
			require(last_pattern!=int(wave["pattern_id"]),"no repeated pattern at bag boundary")
			if i<9:
				bag[wave["pattern_id"]]=true
				seq.append(wave["pattern_id"])
			last_pattern=int(wave["pattern_id"])
			previous=float(wave["end"])
			lane=int(wave["exit_lane"])
			certificates+=1
		opening_patterns[str(seq)]=true
		require(bag.size()==9 and a.connector_count==0,"every pattern exactly once per bag")
	require(stations.size()==Gen.STATION_COUNT and formations.size()==Gen.FORMATION_COUNT and opening_patterns.size()>500,"all eight station/formation descriptors and broad wave variation")
	for index in range(Gen.FORMATION_COUNT):
		var events:=Intro.events(index)
		var metro:=false
		for event in events:
			metro=metro or event["kind"]=="metro"
			if event["kind"] in ["low","high"]:
				require(int(event["lane"])==1,"intro skill checks consistent")
			else:
				require(int(event["lane"])!=1,"intro always has free center corridor")
		require(events.size()==6 and metro,"complete varied introduction")
	var history:Array=[]
	for index in range(100):
		var d:=Gen.next_seed(41229+index*37,history)
		for row in history:
			require(d["station"]!=row["station"] and d["formation"]!=row["formation"],"recent starting variant never repeats")
		require(d==Gen.describe(int(d["seed"])),"seed alone reconstructs descriptor")
		history=Gen.remember(history,d)
		require(history.size()<=3,"bounded recent history")
	# Version-three save accepts old missing metadata and new normalized rows.
	var old:=Store.defaults()
	old.erase("recent_generations")
	require(Store._valid_payload(old) and Store._normalize_payload(old)["recent_generations"].is_empty(),"existing v3 save migrates additively")
	var save:=Store.new("user://generation_fixture")
	save.memory_only=true
	var d:=Gen.describe(91)
	require(save.begin_run(false,{},d)>0 and save.data["recent_generations"]==[Gen.record(d)],"history committed in the single run receipt")
	var expected:=save.data.duplicate(true)
	expected["recent_generations"].append({"version":1,"seed":0,"station":8,"formation":0})
	require(not Store._valid_payload(expected),"corrupt history cannot silently select invalid catalogue index")
	var rejected:=Route.new()
	rejected.reset(17)
	var pending:=rejected.peek()
	rejected.commit_ready(18.0,false)
	require(rejected.connector_count==1 and int(rejected.peek()["entry_lane"])==int(pending["entry_lane"]) and float(rejected.peek()["start"])==float(pending["end"]),"reservation failure commits clear connector before selecting next certified macro")
	# Real integration: stage and reserve the existing scene's eight variants.
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	require(game._station_variants.stations.size()==2,"actual station chunks registered")
	var pooled_ids:Array=[]
	for row in game._station_variants.stations: pooled_ids.append(row["segment"].get_instance_id())
	var names:Dictionary={}
	var actual_formations:Dictionary={}
	var layout_signatures:Dictionary={}
	for index in range(8):
		# Find a single seed for that exact start station.
		var seed_value:=0
		for candidate in range(512):
			if Gen.describe(candidate)["station"]==index:
				seed_value=candidate
				break
		game._reset_run(false,seed_value)
		game._show_story(1)
		var selected:Dictionary=game._generation
		var theme:Dictionary=Station.ROWS[index]
		require(int(selected["station"])==index and game._territory.valid_order(game._territory.ordered_segments()),"seeded district uses compatible transition ordering")
		names[theme["name"]]=true
		var layout:Array=[]
		for row in game._station_variants.stations:
			var segment:Node3D=row["segment"]
			require(segment.get_meta("station_name","")==theme["name"],"actual station identity")
			for label in row["labels"]:
				require(label.text in [theme["name"],theme["hindi"]],"bilingual boards updated")
			for entry in row["entries"]:
				require(entry["node"].visible==((int(theme["side"])&int(entry["side"]))!=0),"actual canopy ownership/visibility")
			# Verify no dangling canopy gutter on the open side.
			for side in [1,2]:
				var gutter:=segment.get_node_or_null("RailwayDetail/CanopyGutter%d"%side) as Node3D
				require(gutter!=null and gutter.visible==((int(theme["side"])&side)!=0),"matching gutter visibility")
			var visible_buildings:=0
			for child in row["district"].get_children():
				if not String(child.name).begins_with("NeighbourhoodGround") and child.visible:
					visible_buildings+=1
			layout.append([int(theme["side"]),visible_buildings])
		layout_signatures[str(layout)]=true
		var stock:Array=[]
		for item in game._obstacles:
			if item.get("tutorial",false):
				stock.append(String(item["kind"])+":"+str(item["lane"])+":"+str(item["node"].position.z))
		actual_formations[str(stock)]=true
		require(stock.size()==6,"actual opening reserved as complete formation")
		require(game._gameplay_pool.exhausted==0,"opening pool stays bounded")
		for i in range(2):
			require(game._station_variants.stations[i]["segment"].get_instance_id()==pooled_ids[i],"station nodes reused")
	require(names.size()==8 and layout_signatures.size()>=6 and actual_formations.size()>=4,"runtime changes actual station architecture and train arrangement")
	# Cover every formation in the actual engine, not only descriptor data.
	actual_formations.clear()
	for index in range(8):
		for candidate in range(512):
			if Gen.describe(candidate)["formation"]!=index: continue
			game._reset_run(false,candidate)
			game._show_story(1)
			var stock:Array=[]
			for item in game._obstacles:
				if item.get("tutorial",false):
					stock.append(String(item["kind"])+":"+str(item["lane"])+":"+str(item["node"].position.z))
			actual_formations[str(stock)]=true
			require(stock.size()==6,"all eight formations acquired atomically")
			break
	require(actual_formations.size()==8,"all eight train formations realized")
	# Durable progress receipt and actual repeated reset path, not mock history.
	for index in range(100):
		var before:Array=game._progress_data.get("recent_generations",[]).duplicate(true)
		game._reset_run(true)
		for row in before:
			require(game._generation["station"]!=row["station"] and game._generation["formation"]!=row["formation"],"100 actual starts avoid recent variants")
		require(game._progress_data["recent_generations"].back()==Gen.record(game._generation),"actual run stores generation receipt")
		require(game._gameplay_pool.active_count==0,"old pooled train nodes released on restart")
		game._spawn_opening_course(0.0)
		require(game._obstacles.size()==6 and game._gameplay_pool.exhausted==0,"repeated opening reservation remains complete")
	game.queue_free()
	await process_frame
	print("PROCEDURAL_GENERATION_TEST checks=",checks," failures=",failures," seeds=10000 macro_certificates=",certificates," layouts=",layout_signatures.size()," formations=",actual_formations.size()," wave_bags=",opening_patterns.size())
	quit(0 if failures==0 else 1)
