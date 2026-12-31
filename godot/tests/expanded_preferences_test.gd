extends SceneTree
const Store=preload("res://scripts/save/progress_store.gd")
const Quality=preload("res://scripts/world/mobile_quality.gd")
const Story=preload("res://scripts/audio/story_voice.gd")
var fails:=0
func check(ok:bool,what:String)->void:
	if not ok:
		fails+=1
		push_error("FAIL: "+what)
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var old:=Store.defaults()
	for k:String in Store.PREFERENCE_DEFAULTS:
		old.erase(k)
	old["effects"]=false
	old["coins_total"]=1000
	old["coins_wallet"]=700
	old["owned_outfits"].append("metro")
	var root_dir:="user://test_preferences_"+str(Time.get_ticks_usec())
	var store:=Store.new(root_dir)
	check(store.commit(old),"legacy v3 payload remains valid")
	var loaded:=Store.new(root_dir)
	loaded.load_progress()
	check(loaded.data["voices"]==false and loaded.data["coins_wallet"]==700 and loaded.data["owned_outfits"].has("metro"),"legacy audio and wallet/ownership preserved")
	check(loaded.set_preference("voices",true),"voice control commits")
	check(loaded.set_preference("music_volume",35),"volume commits")
	check(loaded.set_preference("graphics_quality","low"),"preset commits")
	check(not loaded.set_preference("voice_volume",101),"invalid volume rejected")
	check(not loaded.set_preference("subtitles","bad"),"invalid language rejected")
	var reloaded:=Store.new(root_dir)
	reloaded.load_progress()
	check(reloaded.data["voices"]==true and reloaded.data["effects"]==false and reloaded.data["music_volume"]==35 and reloaded.data["graphics_quality"]=="low","persisted independent prefs")
	var q:=Quality.new()
	q.set_preset("low")
	check(is_equal_approx(q.scale,.75) and q.shadow_distance==35.0,"low graphics tuning")
	for i in range(1800): q.observe(.016)
	check(q.scale<=.75 and q.shadow_distance<=35.0,"low preset bounds survive adaptive recovery")
	q.set_preset("high")
	check(is_equal_approx(q.scale,1.0) and q.shadow_distance==45.0,"high graphics tuning")
	for i in range(1800): q.observe(.035)
	check(q.scale<1.0,"high adapts downward under pressure")
	var story:=Story.new()
	story.active_id="caught"
	check(story.caption_text("english","फोन वापस मिल गया।")=="The phone has been recovered.","English captions")
	check(story.caption_text("hindi","फोन वापस मिल गया।")=="फोन वापस मिल गया।","Hindi captions")
	check(story.caption_text("off","फोन वापस मिल गया।").is_empty(),"subtitles off truly hides")
	story.free()
	print("expanded_preferences_test failures=",fails)
	quit(0 if fails==0 else 1)
