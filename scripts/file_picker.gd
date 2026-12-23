class_name FilePicker
## Lets the user pick a local text or binary file: a hidden file input on the web, a native open dialog on desktop.

const SHIM := """
window.cycklingPickFile = (accept, done) => {
  const input = document.createElement('input');
  input.type = 'file';
  input.accept = accept;
  input.onchange = async () => { const f = input.files[0]; if (f) done(f.name, await f.text()); };
  input.click();
};
window.cycklingPickBytes = (accept, done) => {
  const input = document.createElement('input');
  input.type = 'file';
  input.accept = accept;
  input.onchange = async () => {
    const f = input.files[0];
    if (!f) return;
    const bytes = new Uint8Array(await f.arrayBuffer());
    let text = '';
    for (let i = 0; i < bytes.length; i += 0x8000) text += String.fromCharCode.apply(null, bytes.subarray(i, i + 0x8000));
    done(f.name, btoa(text));
  };
  input.click();
};
"""

static var _web_callback: JavaScriptObject  # kept alive while the browser dialog is open


## on_text receives (file_name, text). extension is like "gpx".
static func open_text(parent: Node, extension: String, on_text: Callable) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(SHIM, true)
		_web_callback = JavaScriptBridge.create_callback(func(args): on_text.call(String(args[0]), String(args[1])))
		JavaScriptBridge.get_interface("window").cycklingPickFile("." + extension, _web_callback)
		return
	var dialog := FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.filters = PackedStringArray(["*.%s" % extension])
	dialog.file_selected.connect(func(path: String):
		on_text.call(path.get_file(), FileAccess.get_file_as_string(path))
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	parent.add_child(dialog)
	dialog.popup_centered_ratio(0.6)


## on_path receives (file_name, path): for files too big to hold in memory, like map packs. Not on the web, where the
## browser gives no path.
static func open_path(parent: Node, extension: String, on_path: Callable) -> void:
	var dialog := FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.filters = PackedStringArray(["*.%s" % extension])
	dialog.file_selected.connect(func(path: String):
		on_path.call(path.get_file(), path)
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	parent.add_child(dialog)
	dialog.popup_centered_ratio(0.6)


## on_bytes receives (file_name, PackedByteArray). extensions are like ["zwo", "fit"].
static func open_bytes(parent: Node, extensions: Array, on_bytes: Callable) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(SHIM, true)
		_web_callback = JavaScriptBridge.create_callback(func(args):
			on_bytes.call(String(args[0]), Marshalls.base64_to_raw(String(args[1]))))
		JavaScriptBridge.get_interface("window").cycklingPickBytes(",".join(extensions.map(func(e): return "." + e)), _web_callback)
		return
	var dialog := FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.filters = PackedStringArray([", ".join(extensions.map(func(e): return "*." + e))])
	dialog.file_selected.connect(func(path: String):
		on_bytes.call(path.get_file(), FileAccess.get_file_as_bytes(path))
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	parent.add_child(dialog)
	dialog.popup_centered_ratio(0.6)
