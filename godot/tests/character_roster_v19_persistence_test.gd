extends SceneTree
const Roster=preload("res://scripts/world/character_roster_v19.gd")
const Store=preload("res://scripts/save/progress_store.gd")
var checks:=0
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		push_error(why)
		quit(1)
		assert(ok,why)
func _initialize()->void:
	Roster._ready_checked=true
	Roster._ready=true
	var dir:="user://v19_roster_test_"+str(Time.get_ticks_usec())
	var original:=Store.new(dir)
	original.load_progress()
	check(original.selected_runner()=="r01","brand new default")
	check(original.select_outfit("r02"),"free selection committed")
	var next:=Store.new(dir)
	next.load_progress()
	check(next.selected_runner()=="r02","fresh process recovers selected R02")
	var test_wallet:=next.data.duplicate(true)
	test_wallet.coins_total=6000000
	test_wallet.coins_wallet=6000000
	check(next.commit(test_wallet),"test wallet journal")
	check(next.purchase_outfit("c06",3000000),"exact high tier purchase")
	var recovered:=Store.new(dir)
	recovered.load_progress()
	check(recovered.selected_runner()=="c06","paid character persists across new store instance")
	check(recovered.data.coins_wallet==3000000 and recovered.data.owned_outfits.has("c06"),"coin debit and ownership persist together")
	check(not recovered.purchase_outfit("c06",3000000),"no duplicate purchase after restart")
	check(recovered.data.coins_wallet==3000000,"wallet unchanged")
	# Remove only this test-created directory.
	for f in DirAccess.get_files_at(dir):DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)
	print("V19_PERSISTENCE_OK checks=",checks)
	quit(0)
