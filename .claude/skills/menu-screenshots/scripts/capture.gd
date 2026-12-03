extends SceneTree
## godot -s capture.gd -- <scene> <width> <height> <locale> <out.png> [frames]
## Builds one screen in an offscreen viewport at the logical size a real window of width×height gets
## (small windows are scaled 1.35, see UI.SMALL_WINDOW_SCALE), waits, saves a PNG.

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var real := Vector2(int(a[1]), int(a[2]))
	var logical := real / UI.SMALL_WINDOW_SCALE if UI.is_compact(real) else real
	var view := SubViewport.new()
	view.size = Vector2i(logical.round())
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	await process_frame
	TranslationServer.set_locale(a[3])  # after the profile autoload applied its own language
	var screen: Node = load(a[0] if a[0].ends_with(".tscn") else "res://scenes/%s.tscn" % a[0]).instantiate()
	view.add_child(screen)
	if OS.get_environment("CALL"):  # open something on the screen first, such as a modal
		await process_frame
		screen.call(OS.get_environment("CALL"))
	for i in (int(a[5]) if a.size() > 5 else 40):
		await process_frame
	if OS.get_environment("SCROLL"):  # show the bottom of every scrolled list
		for area in screen.find_children("*", "ScrollContainer", true, false):
			area.scroll_vertical = 100000
		for i in 5:
			await process_frame
	if OS.get_environment("FOCUS"):  # show the focus ring on the first button
		var b: Button = screen.find_children("*", "Button", true, false)[int(OS.get_environment("FOCUS"))]
		b.focus_mode = Control.FOCUS_ALL
		b.grab_focus()
		for i in 5:
			await process_frame
	for problem in LayoutCheck.problems(screen, Rect2(Vector2.ZERO, logical)):
		print("LAYOUT ", problem)
	view.get_texture().get_image().save_png(a[4])
	quit()
