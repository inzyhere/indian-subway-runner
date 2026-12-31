extends SceneTree

const Store = preload("res://scripts/save/progress_store.gd")
var failures := 0
var base := ""
func _initialize() -> void:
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
	require(data["best_score"] == 600 and data["best_distance_m"] == 500 and data["coins_total"] == 15 and data["runs"] == 2, "exact progress across reopen")
	require(opened.record_finished_run(900, 700, 7), "inactive existing slot atomically replaced")
	write(opened._path(opened.active_slot) + ".tmp", "{partial")
	var reopened = Store.new(base)
	require(reopened.load_progress()["best_score"] == 900, "uncommitted staging ignored")
	write(reopened._path(reopened.active_slot), "{truncated")
	var recovery = Store.new(base)
	require(recovery.load_progress()["best_score"] == 600 and recovery.recovery == "backup_recovered", "corrupt latest falls back")
	var future_slot: int = 1 - recovery.active_slot
	var payload := JSON.stringify(Store.defaults())
	write(recovery._path(future_slot), JSON.stringify({"version": 2, "generation": 999, "payload": payload, "checksum": Store._checksum(2,999,payload)}))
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
	print("progress_store_test failures=", failures)
	quit(0 if failures == 0 else 1)
