class_name AnswerList
extends ScrollContainer
## "Your answers so far": one row for each question of creation, as in
## hub/specs/play-screen.md, section 18.4. It opens nothing itself: it says which row
## was pressed, and the caller decides what that means.
##
## The heading, CreationWording.ANSWERS_HEADING, is not in here, because it must stay
## visible while the list scrolls. The caller puts it above.
##
## The rows are up to date when show_answers() returns, but their sizes are settled
## only after the next frames. Wait for that before scroll_to_open().

## A row was pressed: the id of its question, also when that is the open one.
signal answer_pressed(id: String)

const BORDER := PromptArea.BORDER
const BORDER_COLOR := PromptArea.BORDER_COLOR

const _LINKED_KINDS := {
	"character": "a Character",
	"skill": "a Skill",
	"resource": "a Resource",
}
## A starting entry, up to the name of its container.
const _ENTRY_KINDS := {
	"experiment": "an Experiment in ",
	"encounter": "an Encounter in ",
}

var _rows := UiParts.column()
var _buttons: Array[Control] = []
var _open_row: Control = null


func _init() -> void:
	name = "AnswerList"
	# Names and entries are the player's own words, never keys to translate.
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	UiParts.scroll_by_keys(self)
	_rows.add_theme_constant_override("separation", 0)
	add_child(_rows)


## Shows these rows in place of those shown before. All of it is as Creation hands
## it out: questions(), the "answers" of draft(), wizard(), and the "open" of draft(),
## which is Creation.REVIEW at the look over.
func show_answers(
		questions: Array, answers: Dictionary, wizard: Dictionary, open_id: String) -> void:
	_buttons.clear()
	_open_row = null
	UiParts.clear(_rows)
	for question: Dictionary in questions:
		var id: String = question["id"]
		var row := _row(question, row_text(question, answers, wizard), id == open_id)
		_rows.add_child(row)
		if id == open_id:
			_open_row = row
	UiParts.link_arrows(_buttons)


## The controls in the order Tab goes through them: the list itself, so that it can
## be scrolled with the keys, then its buttons from top to bottom.
func controls() -> Array[Control]:
	var found: Array[Control] = [self]
	found.append_array(_buttons)
	return found


## Scrolls no further than needed to show the row of the open question; at the look
## over not at all. Sizes must be settled.
func scroll_to_open() -> void:
	if _open_row != null:
		UiParts.scroll_to(self, _open_row)


# --- Wording ---


## A whole row: "Skill 3: Call Fog - Magical", or "Skill 3: not answered yet".
static func row_text(question: Dictionary, answers: Dictionary, wizard: Dictionary) -> String:
	var said := "not answered yet"
	if question["answered"]:
		var is_heir := false
		if question["kind"] == "character":
			# Only the wizard says who the Heir is. The Characters asked for come first
			# in its list, in the order of their numbers.
			is_heir = wizard["characters"][question["number"] - 1]["is_heir"]
		said = answer_text(question["kind"], answers[question["id"]], is_heir)
	return "%s: %s" % [CreationWording.label(question["kind"], question["number"]), said]


## What follows the label. answer is an accepted one, so it has every field.
static func answer_text(question_kind: String, answer: Dictionary, is_heir: bool) -> String:
	match question_kind:
		"concept":
			return answer["text"]
		"character", "skill", "resource":
			return _trait_text(answer, is_heir)
		"linked":
			return "%s, %s" % [_LINKED_KINDS[answer["kind"]], _trait_text(answer, false)]
		"entry":
			return _ENTRY_KINDS[answer["kind"]] + answer["container_name"] + "\n" + answer["text"]
	return answer["name"]


## "The Ferry Office - Mundane, stationary".
static func _trait_text(answer: Dictionary, is_heir: bool) -> String:
	var signs: Array[String] = [CreationWording.TYPES[answer["type"]]]
	if answer.has("disposition"):
		signs.append(answer["disposition"])
	if answer.get("stationary", false):
		signs.append("stationary")
	if is_heir:
		signs.append("Heir")
	return "%s - %s" % [answer["name"], ", ".join(signs)]


# --- Building ---


func _row(question: Dictionary, text: String, is_open: bool) -> Control:
	# Every row has room for the border, so that nothing moves when it appears.
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = BORDER_COLOR if is_open else Color.TRANSPARENT
	box.set_border_width_all(BORDER)
	box.set_content_margin_all(BORDER * 2)
	var framed := PanelContainer.new()
	framed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	framed.mouse_filter = Control.MOUSE_FILTER_PASS
	framed.add_theme_stylebox_override("panel", box)
	if not question["can_open"]:
		framed.add_child(UiParts.line(text))
		return framed

	var button := UiParts.button(text, answer_pressed.emit.bind(question["id"]))
	button.set_meta("answer", question["id"])
	# A click gives the focus first, and that may scroll the row away from under the
	# mouse. So the mouse button going down presses, and not its coming up again.
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	button.focus_entered.connect(UiParts.scroll_to.bind(self, framed))
	framed.add_child(button)
	_buttons.append(button)
	return framed
