class_name CreationScreen
extends Control
## The questions of creation, one at a time, up to the look over and "Begin", with the
## answers and the traits so far beside them, as in hub/specs/play-screen.md, section
## 18. It decides no rule: it sends what the form holds to a Creation, or asks it to
## open another question, and shows what that has open next.
##
## For the caller:
##
##   CreationScreen.new(creation, limits, reread_entries = false)
##       creation  the Creation to go on with, at any question or at the look over.
##                 The caller may read it, and open another question in it
##       limits    those that creation was made with
##       reread_entries  whether the line about reading the starting entries again is
##                 showing: after "Continue" the field of that name in the save
##                 (save-and-resume.md, 2.8)
##   Connect the signals, then add it to the tree: it shows the open question as soon
##   as it is there. It fills whatever size it is given, has no smallest size of its
##   own, and takes its text size from the theme around it.
##
##   answer_accepted(result)  once for each accepted answer, with what
##       Creation.answer() gave. The draft holds the answer already, and the screen
##       still shows the old question: save here
##   question_opened(id)  once each time the player has opened another question, by
##       "Back" or by a row of the answers. The draft has it open already, and the
##       screen still shows the old question: save here too. Pressing the row of the
##       question that is open does not emit it, nor does show_open_question()
##   begun(result)  after an accepted "Begin", with what Creation.begin() gave:
##       "wizard" and "history". The screen then does nothing more. Take it away
##   question_shown(number_text)  each time a question or the look over is shown, the
##       first time included. number_text is that of question_number()
##   A refused answer or "Begin" emits none of these. It is shown in ErrorLine.
##
##   question_number()     "Question 5 of 17" for the top bar, "" at the look over
##   show_open_question()  shows the question that creation has open now. Call it
##       after opening another one. What was typed and not accepted is dropped
##   reread_entries        whether that line is showing, for the save. To be read only.
##       It is up to date when answer_accepted or question_opened comes
##
## It opens no file, saves nothing and makes no Game. The outline of a control that
## was clicked is left to the main scene, which sees to it for every screen.
##
## After an action everything but sizes and scrolling is up to date when the call
## returns; those follow on the next frame.

signal answer_accepted(result: Dictionary)
signal question_opened(id: String)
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
## How the traits and the answers share the height that is left: 80 to 20 (18.1).
const _TRAIT_SHARE := 4
const _ANSWER_SHARE := 1
const _CONTAINERS := {"encounter": "Relationship: %s", "experiment": "Project: %s"}

var reread_entries := false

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
## Null at the first question.
var _back_button: Button = null

var _right := UiParts.column()
## Kept from one question to the next, and with it how far it is scrolled.
var _answer_list := AnswerList.new()
## Made anew for each starting entry, and null at any other question.
var _trait_area: TraitArea = null
var _reminder: Label = null
## True from the opening of a question until its row has been scrolled to.
var _row_is_new := false


func _init(creation: Creation, limits: Dictionary, shows_reread_line: bool = false) -> void:
	name = "CreationScreen"
	_creation = creation
	_limits = limits
	reread_entries = shows_reread_line
	# Names and entries are the player's own words, never keys to translate.
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left.name = "LeftColumn"
	_right.name = "RightColumn"
	_right.add_child(UiParts.heading(CreationWording.ANSWERS_HEADING))
	_answer_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_answer_list.size_flags_stretch_ratio = _ANSWER_SHARE
	_answer_list.answer_pressed.connect(_on_answer_pressed)
	_right.add_child(_answer_list)
	var columns := HBoxContainer.new()
	columns.set_anchors_preset(Control.PRESET_FULL_RECT)
	for part: Control in [_left, VSeparator.new(), _right]:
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
	if reread_entries:
		var reread_line := UiParts.line(CreationWording.REREAD)
		reread_line.name = "RereadLine"
		_left.add_child(reread_line)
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
	_add_back()
	_show_traits(question["kind"] == "entry")
	_answer_list.show_answers(_creation.questions(), _creation.draft()["answers"],
			_creation.wizard(), question["id"])
	_row_is_new = true
	_scroll_later()
	_on_kind_changed()

	# The repeats of the key that led here must not reach the new controls.
	_key_is_used = true
	_focus_first()
	question_shown.emit(question_number())


func _focus_first() -> void:
	var first: Control = _question_area if _form == null else _form.controls()[0]
	first.grab_focus()


# --- Building ---


func _add_back() -> void:
	_back_button = null
	if _question_before() == "":
		return
	_back_button = UiParts.button(CreationWording.BACK, _go_back)
	_back_button.name = "BackButton"
	UiParts.link_arrows([_back_button])
	_left.add_child(_back_button)
	var note := UiParts.line(CreationWording.BACK_NOTE)
	note.name = "BackNote"
	_left.add_child(note)


## The traits and the reminder stand above the answers while a starting entry is
## asked for, and are not there otherwise.
func _show_traits(are_shown: bool) -> void:
	if _trait_area != null:
		for part: Control in [_trait_area, _reminder]:
			_right.remove_child(part)
			part.queue_free()
		_trait_area = null
		_reminder = null
	if not are_shown:
		return
	_trait_area = TraitArea.new()
	_trait_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_trait_area.size_flags_stretch_ratio = _TRAIT_SHARE
	_trait_area.show_traits(_creation.wizard(), _limits)
	_reminder = TraitArea.make_reminder()
	_right.add_child(_trait_area)
	_right.add_child(_reminder)
	_right.move_child(_trait_area, 0)
	_right.move_child(_reminder, 1)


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
	# The order of 18.8.
	var controls: Array[Control] = [_send_button]
	if _back_button != null:
		controls.append(_back_button)
	if _form == null:
		controls.push_front(_question_area)
	else:
		controls.append(_question_area)
		for control: Control in _form.controls():
			if not control.focus_entered.is_connected(_scroll_later):
				control.focus_entered.connect(_scroll_later)
		controls = _form.controls() + controls
	if _trait_area != null:
		controls.append(_trait_area)
	controls.append_array(_answer_list.controls())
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
		reread_entries = result["reread_entries"]
		answer_accepted.emit(result)
		show_open_question()


func _show_refusal(result: Dictionary, question: Dictionary) -> void:
	var can_be_mended: bool = result["error"] in _MENDABLE \
			or (result["error"] == "bad_value" and result["field"] in _MENDABLE_FIELDS)
	if not can_be_mended:
		show_open_question()
	_error_line.text = CreationWording.refusal_line(
			result, question, _creation.questions(), _limits)


# --- Opening another question ---


## The id of the question before the open one, or "" at the first. Before the look
## over comes the last question.
func _question_before() -> String:
	var before := ""
	var open_id: String = _creation.current_question()["id"]
	for question: Dictionary in _creation.questions():
		if question["id"] == open_id:
			break
		before = question["id"]
	return before


func _go_back() -> void:
	if not _creation.current_question().is_empty():
		_open(_question_before())


func _on_answer_pressed(id: String) -> void:
	_key_is_used = true
	if id == _creation.current_question().get("id"):
		_focus_first()
	else:
		_open(id)


func _open(id: String) -> void:
	_key_is_used = true
	if _creation.open_question(id)["error"] == "":
		question_opened.emit(id)
		show_open_question()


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


## Shows the row of a question that was just opened, and the control of the form that
## has the focus, if one has.
func _scroll() -> void:
	if not is_inside_tree():
		return
	if _row_is_new:
		_row_is_new = false
		_answer_list.scroll_to_open()
	if _form == null:
		return
	var control := get_viewport().gui_get_focus_owner()
	if control in _form.controls():
		UiParts.scroll_to(_question_area, _form.part_to_show(control))
