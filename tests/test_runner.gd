extends RefCounted
## What the runner offers to tests of scenes: a root that is in the tree, and
## tests that may wait. See hub/specs/play-screen.md, section 13.1.


func test_added_node_is_ready_at_once() -> String:
	var node := Node.new()
	var calls: Array[String] = []
	node.ready.connect(func() -> void: calls.append("ready"))
	_root().add_child(node)
	var ready_calls := calls.size()
	var inside := node.is_inside_tree()
	_remove(node)
	if not inside:
		return "the node is not in the tree"
	return "" if ready_calls == 1 else "expected 1 ready before add_child returned, got %d" % ready_calls


## The runner can only pass this if it waits: until the end there is no "".
func test_waits_for_two_frames() -> String:
	var tree := _tree()
	var before := Engine.get_process_frames()
	await tree.process_frame
	await tree.process_frame
	var frames := Engine.get_process_frames() - before
	return "" if frames == 2 else "expected 2 frames, got %d" % frames


func test_button_takes_the_focus() -> String:
	var button := Button.new()
	_root().add_child(button)
	button.grab_focus()
	var focused := button.has_focus()
	var is_owner := _root().gui_get_focus_owner() == button
	_remove(button)
	return "" if focused and is_owner else "the button did not take the focus"


func test_key_event_reaches_the_focused_control() -> String:
	var other := Button.new()
	var focused := Button.new()
	var keys: Array[String] = []
	other.gui_input.connect(_note_key.bind("other", keys))
	focused.gui_input.connect(_note_key.bind("focused", keys))
	_root().add_child(other)
	_root().add_child(focused)
	focused.grab_focus()
	var event := InputEventKey.new()
	event.keycode = KEY_A
	event.pressed = true
	_root().push_input(event)
	_remove(other)
	_remove(focused)
	var expected: Array[String] = ["focused:A"]
	return "" if keys == expected else "expected %s, got %s" % [expected, keys]


func _note_key(event: InputEvent, who: String, keys: Array[String]) -> void:
	if event is InputEventKey:
		keys.append("%s:%s" % [who, OS.get_keycode_string(event.keycode)])


func _tree() -> SceneTree:
	return Engine.get_main_loop()


func _root() -> Window:
	return _tree().root


func _remove(node: Node) -> void:
	_root().remove_child(node)
	node.free()
