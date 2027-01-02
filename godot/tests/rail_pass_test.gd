extends SceneTree
const Pass=preload("res://scripts/save/rail_pass.gd")
const Store=preload("res://scripts/save/progress_store.gd")
const Run=preload("res://scripts/player/run_rules.gd")
func _initialize() -> void:
	var dir := "user://pass_"+str(Time.get_ticks_usec())
	var store := Store.new(dir)
	var old := Store.defaults()
	old.erase("passport")
	assert(store.commit(old) and store.data.has("passport"))
	var day := 20500
	var r := Run.new()
	r.mode="daily"
	r.reset(2,day)
	assert(Pass.transact(store,"login","",day)!="")
	assert(Pass.transact(store,"login","",day)=="")
	assert(Pass.transact(store,"login","",day-1)=="")
	assert(Pass.transact(store,"welcome","",day)!="")
	assert(Pass.transact(store,"arm","",day)!="")
	var id := store.begin_run(false,{},{},true)
	assert(store.data.passport.armed==1 and not store.data.active_booster)
	for i in range(3599): r.advance(1200,120,20,3000)
	assert(r.remaining()==1 and r.result=="")
	r.advance(1200,120,20,3000)
	assert(r.result=="complete" and r.remaining()==0)
	var receipt:=r.stats(20,r.seed_for(day))
	assert(store.finish_run(3000,1200,120,1,id,{},receipt))
	var once:=store.data.duplicate(true)
	assert(store.finish_run(3000,1200,120,1,id,{},receipt) and store.data==once)
	assert(store.data.passport.wins==1 and store.data.passport.board_scores.size()==1)
	var check := Store.new(dir)
	check.load_progress()
	assert(check.data.passport==store.data.passport)
	for action in ["tier","draw"]:
		assert(Pass.transact(check,action,"0",day)!="")
		assert(Pass.transact(check,action,"0",day)=="")
	assert(Pass.transact(check,"buy","board",day)!="" and check.data.passport.board==1)
	id=check.begin_run()
	assert(check.data.active_booster and not check.data.passport.armed)
	assert(check.abandon_run() and not check.data.active_booster)
	var fresh:=Pass.current(check.data,day+28)
	assert(fresh.tiers==0 and fresh.d_coins==0 and fresh.coins==120 and fresh.board==1)
	var bad:=check.data.duplicate(true)
	bad.passport.board=5
	assert(not check.commit(bad))
	for mode in Run.MODES:
		r.mode=mode
		r.reset(2,day)
		if mode=="classic": continue
		for t in range(3601):
			if mode=="relay" and t>0: r.jumps+=1
			r.powers+=1
			r.advance(1300,0 if mode=="quiet" else t*40,20,1900)
			if r.result!="": break
		assert(r.result=="complete",mode)
	r.mode="quiet"
	r.reset(0,day)
	r.advance(450,1,0,0)
	assert(r.result=="coin")
	r.mode="rush"
	r.reset(0,day)
	for i in range(2700): r.advance(800,34,10,200)
	assert(r.result=="time")
	print("RAIL_PASS_OK saved, migrated, retried, restored, 10 modes")
	quit()
