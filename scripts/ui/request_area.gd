class_name RequestArea
extends ScrollContainer
## What the last answer changed, the open question, its controls and the error
## line. hub/specs/play-screen.md, sections 3, 5.3, 6, 7 and 8. It checks nothing:
## it sends what was picked or typed, and the play screen asks the rules.
##
## Each show_... call replaces everything in the area and puts the focus on the
## first control. The controls have the names of section 13.1, and the parts above them
## those of 23.4.
##
## In a succession, that is while the open request has the step_kind "succession" (23.4),
## the screen of play must do this after each accepted answer, and after "Continue":
##   1. SuccessionArea.show_succession(), and see that it is visible
##   2. show_request(happened, request, words, limits, text, true), with
##        happened  SuccessionWording.event_lines() of the last action
##        words     SuccessionWording.request_words()
##        text      SuccessionWording.opening_text() of the request and the pack's text
##   3. link Tab through controls() and what follows them
##   4. on the next frame scroll_to_question(), once for each question. Before that
##      frame the sizes are not settled
## After a refused answer only show_error(), and on the next frame scroll_to_error().
## scroll_to_question() would scroll away from what the player was doing.
##
## Such a question also scrolls differently later: a control that gets the focus is
## scrolled into view, or its top if it is taller than the area (23.2). Every other
## question follows the focus as a ScrollContainer does.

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
const OUTLINE_ROOM := 4
## How much of the first option is seen when a question of a succession opens, if the
## option is taller.
const OPTION_TOP := 80.0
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


## words are those of Wording.request_words() or SuccessionWording.request_words(), and
## limits those of the game. succession_text is the pack's text for the first question of
## a succession; "" shows none. has_succession is whether the game has succession data,
## the same as for the words: only then the note about the Heir is named HeirNote.
func show_request(happened: Array[String], request: Dictionary, words: Dictionary,
		limits: Dictionary, succession_text: String = "", has_succession: bool = false) -> void:
	_begin(happened)
	if succession_text != "":
		_add_named(UiParts.line(succession_text), "SuccessionText")
	_add_named(UiParts.heading(words["question"]), "QuestionHeading")
	_add_lines("QuestionNotes", words["lines"])
	if not words["groups"].is_empty():
		_add_options(words["groups"], answered.emit)
	match request["kind"]:
		"create_trait", "create_character":
			_add_new_trait_form(request, words, has_succession)
		"write_entry":
			_add_writing_form(words, limits["ENTRY_TEXT_MAX_LENGTH"])
		"place_entry":
			if words["button"] != "":
				_add_new_container_form(words)
	_finish(request["step_kind"] == "succession")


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


## For a question of a succession that has just opened (23.2): scrolls to the top, and
## then no further than needed to show the first control, a box or an option whole, or
## OPTION_TOP of a taller option. Sizes must be settled: call it on the frame after
## show_request(), when process_frame is emitted, and not in the same call.
func scroll_to_question() -> void:
	if _controls.is_empty():
		return
	var first := _controls[0]
	scroll_vertical = 0
	_scroll_into_view(first, OPTION_TOP if first is Button else INF)


## Shows the error line, if it says anything. Sizes must be settled.
func scroll_to_error() -> void:
	if _error_line != null and _error_line.text != "":
		UiParts.scroll_to(self, _error_line)


## As UiParts.scroll_to(), but with a height only that much of the control's top must be
## seen. It is also right just after the area was scrolled: the content moves later than
## scroll_vertical changes, so the place is measured inside the content.
func _scroll_into_view(shown: Control, height: float = INF) -> void:
	var top := int(shown.global_position.y - get_child(0).global_position.y)
	var bottom := top + int(ceilf(minf(shown.size.y, height)))
	scroll_vertical = mini(maxi(scroll_vertical, bottom - int(size.y)), top)


# --- Building ---


func _begin(happened: Array[String]) -> void:
	clear()
	_add_lines("HappenedLines", happened.map(Wording.text_line))


func _finish(in_succession: bool = false) -> void:
	_error_line = UiParts.line("")
	_error_line.name = "ErrorLine"
	_error_line.add_theme_color_override("font_color", ERROR_COLOR)
	_content.add_child(_error_line)
	_controls[0].grab_focus()
	scroll_vertical = 0
	if in_succession:
		# Godot shows the middle or the end of an option taller than the area, if the focus
		# comes to it from below.
		for control: Control in _controls:
			control.focus_entered.connect(_scroll_into_view.bind(control))
	else:
		follow_focus = true


func _add_named(made: Control, node_name: String) -> void:
	made.name = node_name
	_content.add_child(made)


## A holder of lines in the form of Wording.text_line(). An empty one is hidden, because
## the column would leave a gap for it.
func _add_lines(node_name: String, lines: Array) -> void:
	var holder := UiParts.column()
	for line: Dictionary in lines:
		holder.add_child(UiParts.line(line["text"], line["indent"]))
	holder.visible = not lines.is_empty()
	_add_named(holder, node_name)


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


func _add_new_trait_form(request: Dictionary, words: Dictionary, has_succession: bool) -> void:
	var is_character: bool = request["kind"] == "create_character"
	var name_box := _add_name_box()
	var type: ButtonGroup = null
	var disposition: ButtonGroup = null
	# Every Tradition is Magical, so there is nothing to say about its type.
	if request.get("trait_kind", "") != "tradition":
		type = _add_choice("TypeChoice", "Type", _TYPES, request["type"], "FixedType")
	if is_character:
		disposition = _add_choice(
				"DispositionChoice", "Disposition", _DISPOSITIONS, request["disposition"])
	var tick: CheckBox = null
	if words["tick"] != "":
		tick = UiParts.tick_box(words["tick"])
		tick.name = "HeirBox" if is_character else "StationaryBox"
		tick.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_content.add_child(tick)
		UiParts.link_arrows([tick])
		_controls.append(tick)
	if words["tick_note"] != "":
		var note := UiParts.line(words["tick_note"], 1)
		if is_character and has_succession:
			note.name = "HeirNote"
		_content.add_child(note)

	var send := func() -> void:
		var answer := {"name": name_box.text}
		# What was not chosen is left out, and the rules say what is missing.
		if type != null and UiParts.chosen(type) != "":
			answer["type"] = UiParts.chosen(type)
		if disposition != null and UiParts.chosen(disposition) != "":
			answer["disposition"] = UiParts.chosen(disposition)
		if tick != null:
			answer["is_heir" if is_character else "stationary"] = tick.button_pressed
		answered.emit(answer)
	_add_send_button(words["button"], send)
	UiParts.send_from_name_box(name_box, send)


func _add_new_container_form(words: Dictionary) -> void:
	var name_box := _add_name_box()
	var send := func() -> void:
		answered.emit({"option": Containers.NEW, "name": name_box.text})
	_add_send_button(words["button"], send).set_meta("answer", Containers.NEW)
	UiParts.send_from_name_box(name_box, send)


func _add_writing_form(words: Dictionary, longest: int) -> void:
	var box := UiParts.writing_box()
	_content.add_child(UiParts.labelled("Sentence", box))
	_controls.append(box)
	_content.add_child(UiParts.count_row(box, longest, "One sentence is enough."))

	var send := func() -> void: answered.emit(box.text)
	_add_send_button(words["button"], send)
	UiParts.send_from_writing_box(box, send)


func _add_send_button(text: String, action: Callable) -> Button:
	var made := _add_button("SendButton", text, action)
	UiParts.link_arrows([made])
	return made


func _add_name_box() -> LineEdit:
	var box := UiParts.name_box()
	_content.add_child(UiParts.labelled("Name", box))
	_controls.append(box)
	return box


## Radio buttons with none chosen; or only a text, and null, if the step fixes it. That
## text has the name fixed_name, if there is one.
func _add_choice(node_name: String, label: String, choices: Dictionary, fixed: String,
		fixed_name: String = "") -> ButtonGroup:
	if fixed != "":
		var text := UiParts.line(choices[fixed])
		if fixed_name != "":
			text.name = fixed_name
		_content.add_child(UiParts.labelled(label, text))
		return null
	var holder := HFlowContainer.new()
	holder.name = node_name
	_content.add_child(UiParts.labelled(label, holder))
	var group := UiParts.add_radio_buttons(holder, choices)
	_controls.append_array(holder.get_children())
	return group
