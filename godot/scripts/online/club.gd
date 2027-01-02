extends Node
## Independent of the offline ticket mode. Only explicit actions create an
## online identity. The server supplies the start time and settles both scores.
const AREAS:=["all","north","south","east","west","central","northeast"]
const TEAMS:=["Deccan","Konkan"]
var hub:Control
var net:Node
var game:Node
var board:Dictionary={}
var match_data:Dictionary={}
var selected_region:="all"
var _filter:="all"
var _elapsed:=0.0
var _start_at:=0
var _end_at:=0
var _in_run:=false
var _sequence:=0
var _final:Dictionary={}
var _leaving:=false
var _leave_sent:=false
var _failures:=0
var _pin:LineEdit
var _last_header:Label
var _opponent:Node3D
var _marker_target:=Vector3.ZERO
var _last_peer:=0.0

func attach(ui:Control,client:Node,owner_game:Node)->void:
	hub=ui
	net=client
	game=owner_game
	net.reply.connect(_receive)
	_opponent=Node3D.new()
	_opponent.name="LiveRivalMarker"
	game.add_child(_opponent)
	_opponent.hide()
	for i in range(3):
		var marker:=MeshInstance3D.new()
		var prism:=PrismMesh.new()
		prism.size=Vector3(0.72,0.21,0.1)
		marker.mesh=prism
		marker.rotation.z=PI
		marker.position.y=1.7+0.25*i
		var paint:=StandardMaterial3D.new()
		paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color=Color("58e9ff") if i!=1 else Color("103456")
		marker.material_override=paint
		_opponent.add_child(marker)

func active()->bool:
	return match_data.get("state","") in ["waiting","countdown","running"]

func _process(delta:float)->void:
	if not active():return
	var now:=Time.get_ticks_msec()
	if _start_at>0 and now>=_start_at and not _in_run and _final.is_empty() and not _leaving:
		_in_run=true
		_sequence=0
		hub.hide()
		hub.shell.show()
		game._rules.mode="live"
		game._rules.ticket=int(match_data.seed)
		game._tour_stop=-1
		game._begin_chase(int(match_data.seed))
		if not game._running: leave()
	if _in_run:
		if game._paused or game._app_backgrounded:
			leave()
		elif game._caught_active or not game._running:
			finish()
		elif now>=_end_at:
			game._rules.result="complete"
			game._end_run()
		elif _opponent.visible:
			_marker_target.z=game._distance-_last_peer
			_opponent.position=_opponent.position.lerp(_marker_target,clampf(10.0*delta,0.0,1.0))
	elif is_instance_valid(_last_header) and _start_at>now:
		_last_header.text="Start in %d" % ceili((_start_at-now)/1000.0)
	_elapsed+=delta
	if net.busy() or _elapsed<0.5:return
	_elapsed=0.0
	var body:Dictionary={"action":"poll"}
	if _leaving:
		_leave_sent=true
		body.action="leave"
	elif not _final.is_empty():body=_final.duplicate()
	elif _in_run:body=_sample("tick")
	body.room=match_data.room
	net.send("race",body)

func _sample(action:String)->Dictionary:
	_sequence+=1
	return {"action":action,"seq":_sequence,"distance":clampi(floori(game._distance),0,2165),
		"score":clampi(int(game._score),0,1000000),"lane":game._motor.lane,
		"y":clampi(int(100*(game._motor.y+game._roof_floor+game._gear.lift)),0,3000)}

func finish()->void:
	if not _in_run:return
	_final=_sample("finish")
	_elapsed=1.0
	_in_run=false
	_opponent.hide()
	_start_at=0

func leave()->void:
	if not active() and not net.joining():return
	if not _leaving:_leave_sent=false
	_leaving=true
	_in_run=false
	_start_at=0
	_elapsed=1.0
	_opponent.hide()
	if game._rules.mode=="live":
		game._rules.mode="duel"
		game._rules.rival=""

func reset()->void:
	board={}
	match_data={}
	_final={}
	_leaving=false
	_start_at=0
	_end_at=0
	_in_run=false
	_opponent.hide()
	_failures=0
	game._rules.rival=""

func _receive(op:String,value:Dictionary,err:String)->void:
	if op in ["delete","logout","device","confirm"] and err.is_empty():
		reset()
		if op in ["device","confirm"] and hub.visible and hub.page=="arena":net.send("board",{})
		return
	if op not in ["board","enroll","race","join"]:return
	if not err.is_empty():
		if op=="join":_leaving=false
		if op=="race":
			_failures+=1
			if _failures<3 and net.signed_in(): return
			leave()
			match_data={}
			_final={}
			_leaving=false
			game._rules.rival=""
		if hub.visible and hub.page=="arena":hub._render("arena",err)
		return
	_failures=0
	if op in ["board","enroll"]:
		if not value.get("event") is Dictionary or not value.get("me") is Dictionary:return
		board=value
		if hub.visible and hub.page=="arena":hub._render("arena")
		return
	if not value.get("players") is Array or not value.get("room") is String or not value.get("seed") is float:return
	var changed:bool=match_data.get("state","")!=value.state
	match_data=value
	# Back may be pressed between the join / poll request and the response.
	# Keep the room ID until the server has received an explicit leave.
	if _leaving and active() and not _leave_sent:
		_elapsed=1.0
		return
	var now:=Time.get_ticks_msec()
	if active() and value.state!="waiting" and not _leaving:
		if _start_at==0 and _final.is_empty() and not _in_run:
			_start_at=now+int(value.delay)
			_end_at=now+int(value.left)
		for peer in value.players:
			if peer.code==net.code:continue
			var gap:int=int(peer.score)-int(game._score)
			game._rules.rival="  •  %s %d" % ["BEHIND" if gap>0 else "LEAD",absi(gap)]
			_last_peer=float(peer.distance)
			_marker_target=Vector3(game.LANES[clampi(int(peer.lane),0,2)],float(peer.y)/100.0,game._distance-_last_peer)
			if not _opponent.visible:_opponent.position=_marker_target
			_opponent.visible=_in_run and not peer.done and absf(_marker_target.z)<65.0
	if not active() or _leaving:
		if _in_run and game._running and not _leaving and game._rules.mode=="live":
			_in_run=false
			game._rules.result="time"
			game._end_run()
		_opponent.hide()
		_start_at=0
		_in_run=false
		_final={}
		if _leaving:
			match_data={}
			_leaving=false
		elif value.state=="finished" and game._rules.mode=="live" and not game._running and not game._caught_active:
			hub.shell._summary.text+="\n"+_outcome()
		game._rules.rival=""
		if hub.visible and hub.page=="arena":net.send("board",{"area":_filter})
	elif not _final.is_empty():
		for peer in value.players:
			if peer.code==net.code and peer.done:
				_final={"action":"poll"}
	if changed and hub.visible and hub.page=="arena":hub._render("arena")

func _outcome()->String:
	if match_data.get("kind")=="cup":return "Cup result saved"
	if match_data.get("winner","")=="":return "Draw"
	return "You won" if match_data.winner==net.code else "Opponent won"

func _join(kind:String)->void:
	if net.busy() or active():return
	var request:={"kind":kind,"area":"all"}
	if kind=="ticket":
		var n:=_pin.text.strip_edges()
		if n.length()!=6 or not n.is_valid_int() or int(n)<100000:
			hub._message("Enter six digits, starting with 1 to 9.")
			return
		request.pin=n
	if kind=="region":
		request.kind="quick"
		request.area=board.me.region
	_start_at=0
	_final={}
	_leaving=false
	_in_run=false
	_sequence=0
	net.send("join",request)
	hub._message("Finding a race…")

func _area(next:String)->void:
	_filter=next
	net.send("board",{"area":next})

func draw()->void:
	if not net.signed_in():
		var box:VBoxContainer=hub._card("Live races","Play head to head or join the weekly cup. Your runner code, team, region and scores are shared with other players. Movement is sent only while racing.",true)
		if net.enabled():
			hub._button(box,"Connect this device",net.device,true,true)
			hub._text(box,"A random key stays on this device. Reconnect with the same key. Clearing app data removes it.")
		else:
			hub._text(box,"Online play needs a configured server. Ticket races are available offline.")
			hub._button(box,"Ticket race",hub._render.bind("race"))
		hub._button(box,"Account",hub._render.bind("account"))
		return
	if active():
		var hold:VBoxContainer=hub._card("Race lobby","The race starts automatically. Pausing or leaving forfeits a live race.",true)
		_last_header=hub._text(hold,"Waiting for another runner…",22)
		hub._button(hold,"Leave lobby",leave)
		return
	if match_data.get("state")=="finished":
		var result:VBoxContainer=hub._card(_outcome(),"Final scores",true)
		for p in match_data.players:
			hub._text(result,"%s    %d    %s" % ["You" if p.code==net.code else p.code,p.score,"Left" if p.out else "%d m"%p.distance])
	if board.is_empty():
		var intro:VBoxContainer=hub._card("Weekly cup","Refresh to see the current course and standings.")
		hub._button(intro,"Refresh",_area.bind("all"))
		return
	var event:Dictionary=board.event
	var top:VBoxContainer=hub._card("Weekly cup    /    %d" % int(event.week),"60 seconds on a shared course. Best score counts. Each race adds distance to your team. Resets on Monday, India time.",true)
	if board.me.is_empty():
		hub._text(top,"Choose a region and team for this week. Region is optional.")
		var box:=OptionButton.new()
		box.custom_minimum_size.y=80
		for a in AREAS:box.add_item(String(a).capitalize())
		box.select(AREAS.find(selected_region))
		box.item_selected.connect(func(i:int):selected_region=AREAS[i])
		top.add_child(box)
		for team in TEAMS:hub._button(top,"Join "+team,_enroll.bind(team))
	else:
		hub._text(top,"%s    •    Best %d    •    %d m" % [board.me.team,board.me.best,board.me.metres])
		hub._button(top,"Quick match",_join.bind("quick"),true,true)
		if board.me.region!="all":hub._button(top,"Race my region",_join.bind("region"))
		hub._button(top,"Solo cup attempt",_join.bind("cup"))
		var friend:VBoxContainer=hub._card("Private race","Both players enter the same six digits. Agree on a number before joining.")
		hub._field(friend,str(hub._ticket),6,true)
		_pin=hub._entry
		hub._button(friend,"Join by number",_join.bind("ticket"))
	var team_card:VBoxContainer=hub._card("Community battle","Distance this week")
	for team in TEAMS:hub._text(team_card,"%s    %d m" % [team,board.totals[team]])
	for last in board.last:hub._text(team_card,"Last week    %s    %d m" % [last.team,last.total])
	var feature:String=String(event.featured)
	if feature in ["monsoon","gantry","rush","roof"]:
		var spotlight:VBoxContainer=hub._card("Today's event",game._rules.MODES[feature][1])
		hub._button(spotlight,game._rules.MODES[feature][0],hub._start.bind(feature))
	var ranks:VBoxContainer=hub._card("Cup standings","Casual scores    •    "+_filter.capitalize())
	hub._button(ranks,"Refresh all",_area.bind("all"))
	if board.me.get("region","all")!="all":hub._button(ranks,"My region",_area.bind(board.me.region))
	for row in board.ranking:hub._text(ranks,"%s    %d" % [row.code,row.best])

func _enroll(team:String)->void:
	net.send("enroll",{"team":team,"region":selected_region})
