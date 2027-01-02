extends SceneTree
## Spawned in two isolated app-data directories by the league test harness.
var game:Node
var club:Node
var elapsed:=0.0
func _initialize()->void:call_deferred("_test")
func _process(delta:float)->bool:
	elapsed+=delta
	if elapsed>55.0:
		printerr("FAIL: timeout at ",club.match_data if is_instance_valid(club) else {})
		quit(1)
	return false
func _test()->void:
	var args:=OS.get_cmdline_user_args()
	assert(args.size()==2 and args[0].is_valid_int())
	game=load("res://main.tscn").instantiate()
	game.progress_persistence_enabled=false
	game.presentation_audio_enabled=false
	root.add_child(game)
	await process_frame
	var hub:Control=game._challenge_hub
	club=hub.club
	var net:Node=hub._network
	net.origin="http://127.0.0.1:"+args[0]
	hub.open("arena")
	net.device()
	while not net.signed_in() or net.busy() or club.board.is_empty():await process_frame
	print("CONNECTED ",net.code)
	club._enroll(args[1])
	while net.busy() or club.board.me.is_empty():await process_frame
	# Leave during the initial request, before a room ID is available.
	club._join("cup")
	club.leave()
	while net.busy() or club._leaving or club.active():await process_frame
	assert(not game._running and club.match_data.is_empty())
	club._join("quick")
	while not game._running:await process_frame
	assert(game._rules.mode=="live")
	var seed_id:int=game._run_seed
	print("STARTED ",seed_id)
	while game._rules.ticks<80:await process_frame
	assert(club.match_data.players.size()==2)
	assert(game._rules.rival!="")
	game._end_run()
	while club.active():await process_frame
	assert(club.match_data.state=="finished")
	for p in club.match_data.players:
		assert(p.done and not p.out and p.distance>0)
	net.send("board")
	while net.busy():await process_frame
	assert(club.board.ranking.size()==2 and club.board.me.races==1)
	print("FINISHED ",seed_id," ",club.board.totals)
	game._prepare_capture_shutdown()
	game.queue_free()
	await process_frame
	quit()
