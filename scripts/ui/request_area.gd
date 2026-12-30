class_name RequestArea
extends ScrollContainer
## What the last answer changed, the open question, its controls and the error
## line. hub/specs/play-screen.md, sections 3, 5.3, 6, 7 and 8. It checks nothing:
## it sends what was picked or typed, and the play screen asks the rules.
##
## Each show_... call replaces everything in the area and puts the focus on the
## first control. The controls have the names of section 13.1.

signal roll_pressed
signal age_pressed
## The id of the Character who died, or NOBODY.
signal age_answered(answer: String)
## An answer in the form the rules take.
signal answered(answer: Variant)
signal went_back
## Section 8: the answer that ends the game was confirmed.
signal end_confirmed(answer: Variant)

const NOBODY := "none"
const WRITING_LINES := 4
const LABEL_WIDTH := 90
const OUTLINE_ROOM := 4
const ERROR_COLOR := Color(1.0, 0.65, 0.6)

const _TYPES := {"mundane": "Mundane", "magical": "Magical"}
const _DISPOSITIONS := {"friendly": "Friendly", "neutral": "Neutral", "hostile": "Hostile"}

var _content := UiParts.column()
var _error_line: Label = null
## Everything that can take the focus, from top to bottom.
var _controls: Array[Control] = []


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Room for the outline of the control that has the focus.
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, OUTLINE_ROOM)
	margin.add_child(_content)
	add_child(margin)


## The controls in the order Tab goes through them.
func controls() -> Array[Control]:
	return _controls


# --- What it shows ---


func clear() -> void:
	# Following the focus would scroll by sizes that are not settled yet.
	follow_focus = false
	_controls.clear()
	_error_line = null
	UiParts.clear(_content)


func show_ready(happened: Array[String], someone_may_die: bool, note: String) -> void:
	_begin(happened)
	_add_button("RollButton", "Roll", roll_pressed.emit)
	if someone_may_die:
		_add_button("AgeButton", "Someone has died of age", age_pressed.emit)
	UiParts.link_arrows(_controls)
	if note != "":
		_content.add_child(UiParts.line(note))
	_finish()


## characters are traits from the record.
func show_age_list(happened: Array[String], characters: Array) -> void:
	_begin(happened)
	_content.add_child(UiParts.heading("Who has died of age?"))
	var options := characters.map(func(who: Dictionary) -> Dictionary:
		return {"answer": who["id"], "text": "%s (%s, %s)" % [
				who["name"], _TYPES[who["type"]], who["disposition"]]})
	options.append({"answer": NOBODY, "text": "Nobody"})
	_add_options([{"line": "", "options": options}], age_answered.emit)
	_finish()


## words are those of Wording.request_words(), and limits those of the game.
func show_request(happened: Array[String], request: Dictionary, words: Dictionary,
		limits: Dictionary) -> void:
	_begin(happened)
	_content.add_child(UiParts.heading(words["question"]))
	for line: Dictionary in words["lines"]:
		_content.add_child(UiParts.line(line["text"], line["indent"]))
	if not words["groups"].is_empty():
		_add_options(words["groups"], answered.emit)
	match request["kind"]:
		"create_trait", "create_character":
			_add_new_trait_form(request, words)
		"write_entry":
			_add_writing_form(words, limits["ENTRY_TEXT_MAX_LENGTH"])
		"place_entry":
			if words["button"] != "":
				_add_new_container_form(words)
	_finish()


func show_end_warning(container_name: String, answer: Variant) -> void:
	_begin([])
	_content.add_child(UiParts.heading("This ends the game."))
	_content.add_child(UiParts.line(("%s is your last Relationship. Without one, your wizard loses"
			+ " touch with reality and the line ends, even with an Heir.") % container_name))
	_add_button("GoBackButton", "Go back", went_back.emit)
	_add_button("EndGameButton", "Give it up and end the game", end_confirmed.emit.bind(answer))
	UiParts.link_arrows(_controls)
	_finish()


## Everything typed, ticked and chosen stays, and so does the focus.
func show_error(text: String) -> void:
	_error_line.text = text


## Shows the error line, if it says anything. Sizes must be settled.
func scroll_to_error() -> void:
	if _error_line != null and _error_line.text != "":
		UiParts.scroll_to(self, _error_line)


# --- Building ---


func _begin(happened: Array[String]) -> void:
	clear()
	for text: String in happened:
		_content.add_child(UiParts.line(text))


func _finish() -> void:
	_error_line = UiParts.line("")
	_error_line.name = "ErrorLine"
	_error_line.add_theme_color_override("font_color", ERROR_COLOR)
	_content.add_child(_error_line)
	_controls[0].grab_focus()
	scroll_vertical = 0
	follow_focus = true


func _add_button(node_name: String, text: String, action: Callable) -> Button:
	var made := UiParts.button(text, action)
	made.name = node_name
	_content.add_child(made)
	_controls.append(made)
	return made


func _add_options(groups: Array, action: Callable) -> void:
	var holder := UiParts.column()
	holder.name = "Options"
	_content.add_child(holder)
	var buttons: Array[Control] = []
	for group: Dictionary in groups:
		if group["line"] != "":
			holder.add_child(UiParts.line(group["line"]))
		for option: Dictionary in group["options"]:
			var made := UiParts.button(option["text"], action.bind(option["answer"]))
			made.set_meta("answer", option["answer"])
			holder.add_child(made)
			buttons.append(made)
	UiParts.link_arrows(buttons)
	_controls.append_array(buttons)


# --- Forms ---


func _add_new_trait_form(request: Dictionary, words: Dictionary) -> void:
	var is_character: bool = request["kind"] == "create_character"
	var name_box := _add_name_box()
	var type: ButtonGroup = null
	var disposition: ButtonGroup = null
	# Every Tradition is Magical, so there is nothing to say about its type.
	if request.get("trait_kind", "") != "tradition":
		type = _add_choice("TypeChoice", "Type", _TYPES, request["type"])
	if is_character:
		disposition = _add_choice(
				"DispositionChoice", "Disposition", _DISPOSITIONS, request["disposition"])
	var tick: CheckBox = null
	if words["tick"] != "":
		tick = UiParts.tick_box(words["tick"])
		tick.name = "HeirBox" if is_character else "StationaryBox"
		tick.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_content.add_child(tick)
		_add_lone_control(tick)
	if words["tick_note"] != "":
		_content.add_child(UiParts.line(words["tick_note"], 1))

	var send := func() -> void:
		var answer := {"name": name_box.text}
		# What was not chosen is left out, and the rules say what is missing.
		if type != null and type.get_pressed_button() != null:
			answer["type"] = type.get_pressed_button().get_meta("answer")
		if disposition != null and disposition.get_pressed_button() != null:
			answer["disposition"] = disposition.get_pressed_button().get_meta("answer")
		if tick != null:
			answer["is_heir" if is_character else "stationary"] = tick.button_pressed
		answered.emit(answer)
	_add_send_button(words["button"], send)
	name_box.gui_input.connect(_on_name_box_key.bind(name_box, send))


func _add_new_container_form(words: Dictionary) -> void:
	var name_box := _add_name_box()
	var send := func() -> void:
		answered.emit({"option": Containers.NEW, "name": name_box.text})
	_add_send_button(words["button"], send).set_meta("answer", Containers.NEW)
	name_box.gui_input.connect(_on_name_box_key.bind(name_box, send))


func _add_writing_form(words: Dictionary, longest: int) -> void:
	var box := TextEdit.new()
	box.name = "WritingBox"
	box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.tab_input_mode = false
	_add_labelled("Sentence", box)
	_add_lone_control(box)
	var frame := box.get_theme_stylebox("normal").get_minimum_size().y
	box.custom_minimum_size.y = WRITING_LINES * box.get_line_height() + frame

	var hint := Label.new()
	hint.text = "One sentence is enough."
	hint.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var count := UiParts.line(Wording.character_count("", longest))
	count.name = "CharacterCount"
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var under := HBoxContainer.new()
	under.add_theme_constant_override("separation", UiParts.GAP)
	under.add_child(hint)
	under.add_child(count)
	_content.add_child(under)
	var recount := func() -> void: count.text = Wording.character_count(box.text, longest)
	# Unlike text_changed, this does not wait for the end of the frame.
	box.lines_edited_from.connect(recount.unbind(2))
	box.text_set.connect(recount)

	var send := func() -> void: answered.emit(box.text)
	_add_send_button(words["button"], send)
	box.gui_input.connect(_on_writing_box_key.bind(box, send))


func _add_send_button(text: String, action: Callable) -> Button:
	var made := _add_button("SendButton", text, action)
	UiParts.link_arrows([made])
	return made


func _add_name_box() -> LineEdit:
	var box := LineEdit.new()
	box.name = "NameBox"
	_add_labelled("Name", box)
	_add_lone_control(box)
	return box


## Radio buttons with none chosen; or only a text, and null, if the step fixes it.
func _add_choice(node_name: String, label: String, choices: Dictionary, fixed: String) -> ButtonGroup:
	if fixed != "":
		_add_labelled(label, UiParts.line(choices[fixed]))
		return null
	var group := ButtonGroup.new()
	var holder := HFlowContainer.new()
	holder.name = node_name
	_add_labelled(label, holder)
	var buttons: Array[Control] = []
	for value: String in choices:
		var made := UiParts.tick_box(choices[value], group)
		made.set_meta("answer", value)
		holder.add_child(made)
		buttons.append(made)
	UiParts.link_arrows(buttons)
	_controls.append_array(buttons)
	return group


func _add_labelled(text: String, control: Control) -> void:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.x = LABEL_WIDTH
	label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_child(label)
	row.add_child(control)
	_content.add_child(row)


## A control the arrow keys do not leave.
func _add_lone_control(control: Control) -> void:
	UiParts.link_arrows([control])
	_controls.append(control)


# --- Keys in the boxes ---


func _on_name_box_key(event: InputEvent, box: LineEdit, send: Callable) -> void:
	if event.is_action("ui_text_submit"):
		box.accept_event()
		if event.is_action_pressed("ui_text_submit"):
			send.call()
	elif event.is_action("ui_cancel"):
		# Godot would stop the editing and leave the box deaf to typing.
		box.accept_event()


func _on_writing_box_key(event: InputEvent, box: TextEdit, send: Callable) -> void:
	var key := event as InputEventKey
	if key != null and key.ctrl_pressed and key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		box.accept_event()
		if key.pressed and not key.echo:
			send.call()
