class_name UiParts
extends RefCounted
## The plain controls the areas of the play screen are made of, and how they
## answer to the keyboard (hub/specs/play-screen.md, sections 2.1 and 11).
## Static functions only.

const GAP := 6
const INDENT := RecordSheet.INDENT
## How far one press of Up or Down scrolls an area.
const SCROLL_STEP := 40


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
