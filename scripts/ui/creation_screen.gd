class_name CreationScreen
extends Control
## The questions of creation, one at a time, up to the look over and "Begin", as in
## hub/specs/play-screen.md, section 18. It decides no rule: it sends what the form
## holds to a Creation, and shows what that has open next.
##
## For the caller:
##
##   CreationScreen.new(creation, limits)
##       creation  the Creation to go on with, at any question or at the look over.
##                 The caller may read it, and open another question in it
##       limits    those that creation was made with
##   Connect the signals, then add it to the tree: it shows the open question as soon
##   as it is there. It fills whatever size it is given, has no smallest size of its
##   own, and takes its text size from the theme around it.
##
##   answer_accepted(result)  once for each accepted answer, with what
##       Creation.answer() gave. The draft holds the answer already, and the screen
##       still shows the old question: save here
##   begun(result)  after an accepted "Begin", with what Creation.begin() gave:
##       "wizard" and "history". The screen then does nothing more. Take it away
##   question_shown(number_text)  each time a question or the look over is shown, the
##       first time included. number_text is that of question_number()
##   A refused answer or "Begin" emits none of these. It is shown in ErrorLine.
##
##   question_number()     "Question 5 of 17" for the top bar, "" at the look over
##   show_open_question()  shows the question that creation has open now. Call it
##       after opening another one. What was typed and not accepted is dropped
##   right_column          the empty right half of the width, to be filled
##
## It opens no file, saves nothing and makes no Game. The outline of a control that
## was clicked is left to the main scene, which sees to it for every screen.
##
## After an action everything but sizes and scrolling is up to date when the call
## returns; those follow on the next frame.

signal answer_accepted(result: Dictionary)
signal begun(result: Dictionary)
signal question_shown(number_text: String)

## The errors that the player can mend in the form as it stands. After any other the
## form is made again (18.7).
const _MENDABLE := ["empty_name", "name_too_long", "empty_text", "text_too_long",
		"incomplete", "no_relationship"]
const _MENDABLE_FIELDS := ["kind", "type", "disposition"]
## The headings over the traits at the look over, in the words of the record sheet.
const _TRAIT_HEADINGS := {
	"skill": "Skills",
	"resource": "Resources",
	"tradition": "Traditions (all Magical)",
	"character": "Characters",
}
const _CONTAINERS := {"encounter": "Relationship: %s", "experiment": "Project: %s"}

var right_column := UiParts.column()

var _creation: Creation
var _limits: Dictionary
## True from an action until the next key goes down.
var _key_is_used := false

var _left := UiParts.column()
## These are made anew for each question. _form is null at the look over.
var _question_area: ScrollContainer = null
var _form: CreationForm = null
var _error_line: Label = null
var _send_button: Button = null


func _init(creation: Creation, limits: Dictionary) -> void:
	name = "CreationScreen"
	_creation = creation
	_limits = limits
	# Names and entries are the player's own words, never keys to translate.
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left.name = "LeftColumn"
	right_column.name = "RightColumn"
	var columns := HBoxContainer.new()
	columns.set_anchors_preset(Control.PRESET_FULL_RECT)
	for part: Control in [_left, VSeparator.new(), right_column]:
		columns.add_child(part)
	add_child(columns)
	# New text has no width yet, so for a moment the columns are very tall. As in
	# play_screen.gd, they are fitted to the screen once more after that.
	columns.resized.connect(func() -> void:
		columns.set_anchors_and_offsets_preset.call_deferred(Control.PRESET_FULL_RECT))


func _ready() -> void:
	show_open_question()


func question_number() -> String:
	var question := _creation.current_question()
	return "" if question.is_empty() else CreationWording.question_number(question)


func show_open_question() -> void:
	var question := _creation.current_question()
	if question.is_empty():
		return  # "Begin" was accepted, and nothing is open any more
	UiParts.clear(_left)
	_form = null
	var heading := UiParts.heading(CreationWording.heading(question, _tradition_name()))
	heading.name = "QuestionHeading"
	_left.add_child(heading)
	if question["kind"] == Creation.REVIEW:
		_add_question_area(_review_text())
		var note := UiParts.line(CreationWording.BEGIN_NOTE)
		note.name = "BeginNote"
		_left.add_child(note)
	else:
		_form = CreationForm.new(question, _limits)
		_form.send_pressed.connect(_send)
		_form.kind_changed.connect(_on_kind_changed)
		_add_question_area(_form)
	_error_line = UiParts.line("")
	_error_line.name = "ErrorLine"
	_error_line.add_theme_color_override("font_color", RequestArea.ERROR_COLOR)
	_left.add_child(_error_line)
	_send_button = UiParts.button("", _send)
	_send_button.name = "SendButton"
	UiParts.link_arrows([_send_button])
	_left.add_child(_send_button)
	_on_kind_changed()

	# The repeats of the key that led here must not reach the new controls.
	_key_is_used = true
	if _form == null:
		_question_area.grab_focus()
	else:
		_form.controls()[0].grab_focus()
	question_shown.emit(question_number())


# --- Building ---


func _add_question_area(content: Control) -> void:
	_question_area = ScrollContainer.new()
	_question_area.name = "QuestionArea"
	_question_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Room for the outline of the control that has the focus.
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, RequestArea.OUTLINE_ROOM)
	margin.add_child(content)
	_question_area.add_child(margin)
	_left.add_child(_question_area)
	UiParts.scroll_by_keys(_question_area)
	# Godot would also outline the area while a control inside it has the focus. The
	# room for the outline stays, so that nothing moves.
	var outline := _question_area.get_theme_stylebox("focus")
	var no_outline := StyleBoxEmpty.new()
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		no_outline.set_content_margin(side, outline.get_margin(side))
	var set_outline := _question_area.add_theme_stylebox_override
	set_outline.call("focus", no_outline)
	_question_area.focus_entered.connect(set_outline.bind("focus", outline))
	_question_area.focus_exited.connect(set_outline.bind("focus", no_outline))
	_question_area.resized.connect(_scroll_later)


## Sees to what depends on the kind chosen in the form, and on its controls.
func _on_kind_changed() -> void:
	var chosen := "" if _form == null else _form.chosen_kind()
	_send_button.text = CreationWording.send_button(_creation.current_question(), chosen)
	var controls: Array[Control] = [_send_button, _question_area]
	if _form == null:
		controls.reverse()
	else:
		for control: Control in _form.controls():
			if not control.focus_entered.is_connected(_scroll_later):
				control.focus_entered.connect(_scroll_later)
		controls = _form.controls() + controls
	UiParts.link_tab(controls)


func _tradition_name() -> String:
	var traditions: Array = _creation.wizard()["traditions"]
	return "" if traditions.is_empty() else traditions[0]["name"]


# --- The look over (18.6) ---


func _review_text() -> VBoxContainer:
	var wizard := _creation.wizard()
	var text := UiParts.column()
	text.name = "ReviewText"
	_add_section(text, "Name", [wizard["name"]])
	_add_section(text, "Concept", [wizard["concept"]])

	var traits := Traits.new(_limits, wizard).all_traits()
	var names := {}
	for item: Dictionary in traits:
		names[item["id"]] = item["name"]
	for kind: String in _TRAIT_HEADINGS:
		_add_section(text, _TRAIT_HEADINGS[kind], traits.filter(
				func(item: Dictionary) -> bool: return item["kind"] == kind).map(
				func(item: Dictionary) -> String: return Wording.trait_line(item, names)))

	text.add_child(UiParts.heading("Starting entries"))
	var answers: Dictionary = _creation.draft()["answers"]
	for question: Dictionary in _creation.questions():
		if question["kind"] == "entry":
			var entry: Dictionary = answers[question["id"]]
			text.add_child(UiParts.line(_CONTAINERS[entry["kind"]] % entry["container_name"]))
			text.add_child(UiParts.line(entry["text"], 1))
	return text


func _add_section(text: VBoxContainer, title: String, lines: Array) -> void:
	text.add_child(UiParts.heading(title))
	for line: String in lines if not lines.is_empty() else [RecordSheet.NOTHING]:
		text.add_child(UiParts.line(line))


# --- Sending ---


func _send() -> void:
	_key_is_used = true
	var question := _creation.current_question()
	if question.is_empty():
		return
	var is_begin := _form == null
	var result := _creation.begin() if is_begin else _creation.answer(_form.answer())
	if result["error"] != "":
		_show_refusal(result, question)
	elif is_begin:
		_error_line.text = ""
		begun.emit(result)
	else:
		answer_accepted.emit(result)
		show_open_question()


func _show_refusal(result: Dictionary, question: Dictionary) -> void:
	var can_be_mended: bool = result["error"] in _MENDABLE \
			or (result["error"] == "bad_value" and result["field"] in _MENDABLE_FIELDS)
	if not can_be_mended:
		show_open_question()
	_error_line.text = CreationWording.refusal_line(
			result, question, _creation.questions(), _limits)


# --- Keys and scrolling ---


## One key press gives at most one answer: the repeats of a key that has done
## something never reach the controls that are shown next. As in play_screen.gd.
func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	if not event.echo:
		_key_is_used = false
	elif _key_is_used:
		get_viewport().set_input_as_handled()


## Sizes are settled on the next frame, and only then can anything be scrolled to.
func _scroll_later() -> void:
	if is_inside_tree() and not get_tree().process_frame.is_connected(_scroll):
		get_tree().process_frame.connect(_scroll, CONNECT_ONE_SHOT)


## Shows the control of the form that has the focus, if one has.
func _scroll() -> void:
	if not is_inside_tree() or _form == null:
		return
	var control := get_viewport().gui_get_focus_owner()
	if control in _form.controls():
		UiParts.scroll_to(_question_area, _form.part_to_show(control))
