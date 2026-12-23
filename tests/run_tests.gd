extends SceneTree
## Headless test runner: godot --headless -s tests/run_tests.gd
## Runs every test_* method of every tests/test_*.gd file and exits non-zero on any failure.

## Counts script errors, so a test that crashes or fails to compile is a failure too.
class ScriptErrors extends Logger:
	var count := 0

	func _log_error(_function, _file, _line, _code, _rationale, _editor_notify, error_type, _backtraces) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			count += 1


var failures := 0
var _current := ""


func _init() -> void:
	var script_errors := ScriptErrors.new()
	OS.add_logger(script_errors)
	TranslationServer.set_locale("en")  # assertions are in English whatever the machine's language
	RidePacks.dir = "user://test/no-packs"  # never the rider's own map packs; tests that need one set it
	for file in DirAccess.get_files_at("res://tests"):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var suite = load("res://tests/" + file).new()
		for method in suite.get_method_list():
			if method.name.begins_with("test_"):
				_current = "%s:%s" % [file, method.name]
				suite.call(method.name, self)
	failures += script_errors.count
	print("%d failure(s), %d of them script errors" % [failures, script_errors.count])
	quit(1 if failures else 0)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL %s: %s" % [_current, what])


## Empties a test directory under user:// so each test starts clean.
func clean(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	for file in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
