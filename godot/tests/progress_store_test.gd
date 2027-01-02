extends SceneTree

const Store = preload("res://scripts/save/progress_store.gd")
var failures := 0
var base := ""
func _initialize() -> void:
	# V22Legacy exercises the former catalog on the supported migration path.
	# The V19 and map integration suites load the shipped manifest separately.
	var legacy_roster=preload("res://scripts/world/character_roster_v19.gd")
	legacy_roster._ready_checked=true
	legacy_roster._ready=false
	var legacy_map=preload("res://scripts/world/rail_chapter_catalog.gd")
	legacy_map._checked=true
	legacy_map._enabled=false
	call_deferred("_run")
func require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
func write(path: String, content: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(content)
	file.close()
func _run() -> void:
	base = "user://save_test_%d" % Time.get_ticks_usec()
	var store = Store.new(base)
	require(store.load_progress()["runs"] == 0, "new install empty")
	require(store.record_finished_run(600, 500, 12), "first atomic commit")
	require(store.record_finished_run(200, 210, 3), "second atomic commit")
	var opened = Store.new(base)
	var data: Dictionary = opened.load_progress()
	require(data["best_score"] == 600 and data["best_distance_m"] == 500 and data["coins_total"] == 15 and data["coins_wallet"] == 15 and data["runs"] == 2, "exact progress across reopen")
	require(opened.record_finished_run(900, 700, 7), "inactive existing slot atomically replaced")
	write(opened._path(opened.active_slot) + ".tmp", "{partial")
	var reopened = Store.new(base)
	require(reopened.load_progress()["best_score"] == 900, "uncommitted staging ignored")
	write(reopened._path(reopened.active_slot), "{truncated")
	var recovery = Store.new(base)
	require(recovery.load_progress()["best_score"] == 600 and recovery.recovery == "backup_recovered", "corrupt latest falls back")
	var future_slot: int = 1 - recovery.active_slot
	var payload := JSON.stringify(Store.defaults())
	write(recovery._path(future_slot), JSON.stringify({"version": Store.VERSION+1, "generation": 999, "payload": payload, "checksum": Store._checksum(Store.VERSION+1,999,payload)}))
	var future = Store.new(base)
	future.load_progress()
	require(future.read_only and future.recovery == "newer_save" and not future.record_finished_run(10, 10, 1), "newer saves never overwritten")
	write(future._path(0), "{}")
	write(future._path(1), "{}")
	var damaged = Store.new(base)
	damaged.load_progress()
	require(damaged.read_only and damaged.recovery == "both_unreadable" and not damaged.record_finished_run(10,10,1), "two corrupt slots not silently erased")
	for file_name in ["runner_progress_0.json","runner_progress_1.json","runner_progress_0.json.tmp","runner_progress_1.json.tmp"]:
		var path: String = base.path_join(file_name)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(base))
	var old_dir := "user://wallet_migration_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(old_dir))
	var legacy := JSON.stringify({"best_score":900,"best_distance_m":700,"runs":2,"coins_total":300,"music":true,"effects":false})
	write(old_dir.path_join("runner_progress_0.json"),JSON.stringify({"version":1,"generation":4,"payload":legacy,"checksum":Store._checksum(1,4,legacy)}))
	var wallet = Store.new(old_dir)
	var migrated: Dictionary = wallet.load_progress()
	require(migrated["coins_wallet"]==300 and migrated["coins_total"]==300 and migrated["owned_outfits"]==["classic","aarav","meera","anaya"],"v1 wallet migrated once")
	require(wallet.purchase_outfit("metro") and wallet.data["coins_wallet"]==200 and wallet.data["selected_outfit"]=="metro","atomic purchase and select")
	require(not wallet.purchase_outfit("metro") and not wallet.purchase_outfit("sunset") and wallet.data["coins_wallet"]==200,"duplicate and insufficient purchases never debit")
	var wallet2 = Store.new(old_dir)
	var purchased: Dictionary = wallet2.load_progress()
	require(purchased["coins_wallet"]==200 and purchased["coins_total"]==300 and purchased["owned_outfits"].has("metro"),"saved wallet did not recredit legacy balance")
	require(wallet2.select_outfit("classic") and not wallet2.select_outfit("monsoon"),"only owned selection allowed")
	require(wallet2.record_finished_run(1000,800,25) and wallet2.data["coins_wallet"]==225 and wallet2.data["coins_total"]==325,"new earnings credited once and lifetime still tracks")
	for filename in ["runner_progress_0.json","runner_progress_1.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(old_dir.path_join(filename)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(old_dir))
	print("progress_store_test failures=", failures)
	quit(0 if failures == 0 else 1)
