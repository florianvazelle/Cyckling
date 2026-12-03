class_name LayoutCheck
## Finds layout problems on a screen: interactive controls that overlap, are under the touch minimum,
## or sit outside the window. Controls scrolled out of view are ignored.


static func problems(root: Node, window: Rect2, min_touch := float(UI.MIN_TOUCH)) -> PackedStringArray:
	var controls := []
	for node in root.find_children("*", "Control", true, false):
		if _interactive(node) and _visible(node, root) and node.get_viewport() == root.get_viewport():
			if _shown_rect(node).has_area():
				controls.append(node)
	var out := PackedStringArray()
	for c in controls:
		var full: Rect2 = c.get_global_rect()
		if full.size.x < min_touch - 0.5 or full.size.y < min_touch - 0.5:
			out.append("%s is %dx%d, under %d px" % [_name(c), full.size.x, full.size.y, min_touch])
		if not window.grow(0.5).encloses(_shown_rect(c)):
			out.append("%s is outside the window (%s)" % [_name(c), _shown_rect(c)])
	for i in controls.size():
		for j in range(i + 1, controls.size()):
			if controls[i].is_ancestor_of(controls[j]) or controls[j].is_ancestor_of(controls[i]):
				continue  # a control inside another one (a star in a row button) is on purpose
			if _shown_rect(controls[i]).intersection(_shown_rect(controls[j])).get_area() > 1.0:
				out.append("%s overlaps %s" % [_name(controls[i]), _name(controls[j])])
	return out


## Like is_visible_in_tree(), but also works on a node tree that isn't in the scene tree (tests).
static func _visible(node: Node, root: Node) -> bool:
	while node:
		if node is CanvasItem and not node.visible:
			return false
		if node == root:
			return true
		node = node.get_parent()
	return true


static func _interactive(node: Control) -> bool:
	if node is ScrollBar or node is ProgressBar or node.get_parent() is SpinBox:
		return false  # parts of other controls, or not interactive
	return node is BaseButton or node is LineEdit or node is Range


## The part of a control actually on screen once scroll containers clip it.
static func _shown_rect(c: Control) -> Rect2:
	var rect := c.get_global_rect()
	var parent := c.get_parent()
	while parent:
		if parent is ScrollContainer:
			rect = rect.intersection(parent.get_global_rect())
		parent = parent.get_parent()
	return rect


static func _name(c: Control) -> String:
	var text: String = c.get("text") if c.get("text") is String else ""
	return "%s '%s'" % [c.get_class(), text] if text else c.get_class()
