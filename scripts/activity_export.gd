class_name ActivityExport
## Turns a saved ride into a .fit file and hands it to the user. No network is involved.


static func is_supported() -> bool:
	return not OS.has_feature("android") or AndroidBleBackend.plugin_loaded()  # Android saves through the plugin


static func file_name(start_unix: int, bias_minutes: int, extension := "fit") -> String:
	var d := Time.get_datetime_dict_from_unix_time(start_unix + bias_minutes * 60)
	return "ride-%04d-%02d-%02d-%02d%02d.%s" % [d.year, d.month, d.day, d.hour, d.minute, extension]


## Turns the ride into a .fit (or .gpx, for rides with positions) file and delivers it (see deliver_bytes).
static func deliver(ride: Dictionary, parent: Node, on_error: Callable, format := "fit") -> void:
	var bytes := GpxWriter.encode(ride) if format == "gpx" else FitWriter.encode(ride)
	var name := file_name(int(ride.start), Time.get_time_zone_from_system().bias, format)
	deliver_bytes(bytes, name, mime(format), "*.gpx ; GPX track" if format == "gpx" else "*.fit ; FIT activity", parent, on_error)


## Downloads the file on web, saves to Downloads on Android, opens a save dialog on desktop.
## on_error gets failures (and the saved location on Android); cancelling is silent.
static func deliver_bytes(bytes: PackedByteArray, name: String, mime_type: String, filter: String, parent: Node, on_error: Callable) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(bytes, name, mime_type)
		return
	if OS.has_feature("android"):
		on_error.call(save_on_android(Engine.get_singleton("CycklingBle"), name, mime_type, bytes))
		return
	var dialog := FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.filters = PackedStringArray([filter])
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	dialog.current_file = name
	dialog.file_selected.connect(func(path: String):
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null or not file.store_buffer(bytes):
			on_error.call(TranslationServer.translate("Could not save %s: %s") % [path, error_string(FileAccess.get_open_error() if file == null else file.get_error())])
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	parent.add_child(dialog)
	dialog.popup_centered_ratio(0.6)


static func mime(format: String) -> String:
	return "application/gpx+xml" if format == "gpx" else "application/vnd.ant.fit"


## Saves through the Android plugin and returns the message for the user.
## mime_type is a MIME type, or "fit"/"gpx" for theirs.
static func save_on_android(plugin: Object, name: String, mime_type: String, bytes: PackedByteArray) -> String:
	var error: String = plugin.saveToDownloads(name, mime_type if "/" in mime_type else mime(mime_type), bytes)
	return TranslationServer.translate("Saved to Downloads/%s") % name if error.is_empty() else TranslationServer.translate("Could not save %s: %s") % [name, error]
