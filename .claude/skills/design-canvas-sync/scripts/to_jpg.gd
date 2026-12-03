extends SceneTree
## Converts screenshots from PNG to JPEG (quality 0.85). Args: <src dir> <dst dir> <name:out>...


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for pair in args.slice(2):
		var parts: PackedStringArray = pair.split(":")
		var image := Image.load_from_file(args[0].path_join(parts[0] + ".png"))
		var err := image.save_jpg(args[1].path_join(parts[1] + ".jpg"), 0.85)
		print("%s -> %s.jpg %s" % [parts[0], parts[1], error_string(err)])
	quit()
