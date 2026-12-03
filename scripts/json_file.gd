class_name JsonFile
## Reads and writes JSON files. Writes go through a temp file so a crash never leaves half a file.


## Returns the parsed value, or null when the file is missing or unreadable.
static func read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


static func write(path: String, data: Variant) -> Error:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	if not file.store_string(JSON.stringify(data)):
		return file.get_error()
	file.close()
	return DirAccess.rename_absolute(tmp, path)
