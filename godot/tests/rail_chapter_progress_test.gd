extends SceneTree
const Chapters=preload("res://scripts/world/rail_chapter_catalog.gd")
const Store=preload("res://scripts/save/progress_store.gd")
var checks:=0
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:push_error(why);quit(1);assert(ok,why)
func _initialize()->void:
	var all:Array[String]=[]
	for row in Chapters.ROWS:
		check(not all.has(row.id),"unique chapter ID")
		all.append(row.id)
	check(all.size()==40,"32 guide + 8 expansion route studies")
	var state:=Store.defaults()
	check(Chapters.state_valid(state),"valid existing save without new keys")
	check(Chapters.unlocked_ids(state,all)==Chapters.STARTERS,"three initial chapters, no paid unlock")
	check(Chapters.select_candidate(state,"03",all).is_empty(),"locked route cannot select")
	check(Chapters.select_candidate(state,"unknown",all).is_empty(),"unknown route cannot select")
	state=Chapters.select_candidate(state,"25",all)
	check(state.selected_chapter=="25","free route selection")
	state.active_run=1
	state.active_chapter="25"
	check(Chapters.select_candidate(state,"01",all).is_empty(),"selection cannot change mid-run")
	state=Chapters.record_finish(state,999.9)
	check(Chapters.unlocked_ids(state,all).size()==3,"below goal no unlock")
	state.active_chapter="25"
	state=Chapters.record_finish(state,1000.0)
	check(Chapters.unlocked_ids(state,all).size()==4 and Chapters.unlocked_ids(state,all).has("03"),"completion unlocks next")
	state.active_chapter="25"
	state=Chapters.record_finish(state,1600)
	check(Chapters.unlocked_ids(state,all).size()==4,"same route cannot unlock repeatedly")
	state.active_chapter="25"
	state=Chapters.record_finish(state,50)
	check(state.chapter_best["25"]==1600,"best cannot regress")
	var bad=state.duplicate(true);bad.chapter_best["fake"]=1000000
	check(not Chapters.state_valid(bad),"reject unknown chapter progress")
	bad=state.duplicate(true);bad.chapter_best["25"]=-1
	check(not Chapters.state_valid(bad),"reject negative progress")
	var partial:Array[String]=["01","02","25","04"]
	check(Chapters.unlocked_ids(state,partial).has("04") and not Chapters.unlocked_ids(state,partial).has("03"),"missing asset cannot unlock")
	# Complete all 32, demonstrating the ladder can reach every route without coins.
	for _i in range(all.size()):
		for id in Chapters.unlocked_ids(state,all):
			state.active_chapter=id
			state=Chapters.record_finish(state,1000)
	check(Chapters.unlocked_ids(state,all).size()==all.size(),"all chapters attainable")
	print("V20_CHAPTER_PROGRESS_OK checks=",checks)
	quit(0)
