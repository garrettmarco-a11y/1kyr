class_name UiParts
extends RefCounted
## The plain controls the areas of the play screen and the creation screen are made
## of, and how they answer to the keyboard (hub/specs/play-screen.md, sections 2.1,
## 7.3 and 11).
## Static functions only.

const GAP := 6
const INDENT := RecordSheet.INDENT
## How far one press of Up or Down scrolls an area.
const SCROLL_STEP := 40
## The height of the writing box, and the width of the labels beside the controls.
const WRITING_LINES := 4
const LABEL_WIDTH := 90


# --- Text ---


## Text that wraps, also inside a word that is too long for the line.
static func line(text: String, indent: int = 0) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if indent > 0:
		var space := StyleBoxEmpty.new()
		space.content_margin_left = indent * INDENT
		label.add_theme_stylebox_override("normal", space)
	return label


static func heading(text: String) -> Label:
	var label := line(text)
	label.add_theme_font_size_override("font_size", RecordSheet.HEADING_SIZE)
	return label


static func column() -> VBoxContainer:
	var made := VBoxContainer.new()
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.add_theme_constant_override("separation", GAP)
	return made


## Takes everything out of a container at once. The nodes are freed at the end of
## the frame, because one of them may be the button that is being pressed.
static func clear(container: Node) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


# --- Buttons ---


## A full-width button whose text wraps.
static func button(text: String, action: Callable) -> Button:
	var made := Button.new()
	made.text = text
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.resized.connect(_break_long_words.bind(made))
	made.pressed.connect(action)
	made.gui_input.connect(_press_by_key.bind(made))
	return made


## A button of Godot 4.8 does not break a word that is too long for the line if
## it comes after a line break and other words, and most of it is then cut off.
## Only such a text is broken at any letter.
static func _break_long_words(wrapped: Button) -> void:
	var width := wrapped.size.x - wrapped.get_theme_stylebox("normal").get_minimum_size().x
	if width <= 0.0:
		return
	var smart := (TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
			| TextServer.BREAK_ADAPTIVE | TextServer.BREAK_TRIM_EDGE_SPACES)
	var needed := wrapped.get_theme_font("font").get_multiline_string_size(wrapped.text,
			HORIZONTAL_ALIGNMENT_LEFT, width, wrapped.get_theme_font_size("font_size"), -1, smart)
	wrapped.autowrap_mode = (TextServer.AUTOWRAP_ARBITRARY if needed.x > width
			else TextServer.AUTOWRAP_WORD_SMART)


## A tick box, or with a group a radio button.
static func tick_box(text: String, group: ButtonGroup = null) -> CheckBox:
	var made := CheckBox.new()
	made.text = text
	made.button_group = group
	made.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	return made


## Godot presses a button when the key comes up again. Here the key going down
## does it, once: its repeats and its release then find another control.
static func _press_by_key(event: InputEvent, pressed_button: Button) -> void:
	if event.is_action_pressed("ui_accept"):
		pressed_button.accept_event()
		pressed_button.pressed.emit()


# --- Forms ---


## A control with its label beside it.
static func labelled(text: String, control: Control) -> HBoxContainer:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.x = LABEL_WIDTH
	label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_child(label)
	row.add_child(control)
	return row


## A box for a name. Give it to send_from_name_box() too.
static func name_box() -> LineEdit:
	var box := LineEdit.new()
	box.name = "NameBox"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	link_arrows([box])
	return box


## A box for longer text. Give it to send_from_writing_box() too.
static func writing_box() -> TextEdit:
	var box := TextEdit.new()
	box.name = "WritingBox"
	box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.tab_input_mode = false
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	link_arrows([box])
	# The size of the text is only known in the tree.
	box.ready.connect(_fit_writing_box.bind(box))
	return box


static func _fit_writing_box(box: TextEdit) -> void:
	var frame := box.get_theme_stylebox("normal").get_minimum_size().y
	box.custom_minimum_size.y = WRITING_LINES * box.get_line_height() + frame


## The line under a writing box: a hint, if there is one, and the count, which
## follows the text.
static func count_row(box: TextEdit, longest: int, hint: String = "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP)
	if hint != "":
		var label := Label.new()
		label.text = hint
		label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(label)
	var count := line(Wording.character_count(box.text, longest))
	count.name = "CharacterCount"
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(count)
	var recount := func() -> void: count.text = Wording.character_count(box.text, longest)
	# Unlike text_changed, this does not wait for the end of the frame.
	box.lines_edited_from.connect(recount.unbind(2))
	box.text_set.connect(recount)
	return row


## Fills a container with radio buttons, none of them chosen, and returns their
## group. choices maps the value each one sends to its text.
static func add_radio_buttons(holder: Container, choices: Dictionary) -> ButtonGroup:
	var group := ButtonGroup.new()
	var buttons: Array[Control] = []
	for value: String in choices:
		var made := tick_box(choices[value], group)
		made.set_meta("answer", value)
		holder.add_child(made)
		buttons.append(made)
	link_arrows(buttons)
	return group


## The value of the radio button that is chosen, or "" if none is.
static func chosen(group: ButtonGroup) -> String:
	var pressed_button := group.get_pressed_button()
	return "" if pressed_button == null else pressed_button.get_meta("answer")


## Enter in the name box does the same as the form's button, and Esc nothing.
static func send_from_name_box(box: LineEdit, send: Callable) -> void:
	box.gui_input.connect(_on_name_box_key.bind(box, send))


## Ctrl+Enter in the writing box does the same as the form's button.
static func send_from_writing_box(box: TextEdit, send: Callable) -> void:
	box.gui_input.connect(_on_writing_box_key.bind(box, send))


static func _on_name_box_key(event: InputEvent, box: LineEdit, send: Callable) -> void:
	if event.is_action("ui_text_submit"):
		box.accept_event()
		if event.is_action_pressed("ui_text_submit"):
			send.call()
	elif event.is_action("ui_cancel"):
		# Godot would stop the editing and leave the box deaf to typing.
		box.accept_event()


static func _on_writing_box_key(event: InputEvent, box: TextEdit, send: Callable) -> void:
	var key := event as InputEventKey
	if key != null and key.ctrl_pressed and key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		box.accept_event()
		if key.pressed and not key.echo:
			send.call()


# --- Moving the focus ---


## The arrow keys move between these controls, and stop at the first and the last.
static func link_arrows(controls: Array) -> void:
	for i: int in controls.size():
		var control: Control = controls[i]
		var before := control.get_path_to(controls[maxi(i - 1, 0)])
		var after := control.get_path_to(controls[mini(i + 1, controls.size() - 1)])
		control.focus_neighbor_top = before
		control.focus_neighbor_left = before
		control.focus_neighbor_bottom = after
		control.focus_neighbor_right = after


## Tab goes through these controls in order, and round again.
static func link_tab(controls: Array) -> void:
	for i: int in controls.size():
		var control: Control = controls[i]
		control.focus_next = control.get_path_to(controls[(i + 1) % controls.size()])
		control.focus_previous = control.get_path_to(controls[i - 1])


# --- Scrolling ---


## Lets an area take the focus and be scrolled with the keys.
static func scroll_by_keys(area: ScrollContainer) -> void:
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	area.focus_mode = Control.FOCUS_ALL
	area.draw_focus_border = true
	# Godot draws this outline just outside the area, where the area cuts it off.
	var outline: StyleBoxFlat = area.get_theme_stylebox("focus").duplicate()
	outline.set_expand_margin_all(0)
	area.add_theme_stylebox_override("focus", outline)
	area.gui_input.connect(_scroll_by_key.bind(area))
	link_arrows([area])


static func _scroll_by_key(event: InputEvent, area: ScrollContainer) -> void:
	var page := maxi(int(area.size.y) - SCROLL_STEP, SCROLL_STEP)
	var bottom := int(area.get_v_scroll_bar().max_value)
	var moves := {
		"ui_up": -SCROLL_STEP, "ui_down": SCROLL_STEP,
		"ui_page_up": -page, "ui_page_down": page,
		"ui_home": -bottom, "ui_end": bottom,
	}
	for action: String in moves:
		if event.is_action_pressed(action, true):
			area.scroll_vertical += moves[action]
			area.accept_event()
			return


## Scrolls no further than needed to show a control inside the area; its top, if
## it is taller than the area. Sizes must be settled.
static func scroll_to(area: ScrollContainer, shown: Control) -> void:
	var top := int(shown.global_position.y - area.global_position.y) + area.scroll_vertical
	var bottom := top + int(ceilf(shown.size.y))
	area.scroll_vertical = mini(maxi(area.scroll_vertical, bottom - int(area.size.y)), top)
