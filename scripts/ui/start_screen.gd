class_name StartScreen
extends VBoxContainer
## The start screen, its question "Start another game?", and the one that follows if the
## old game could not be put aside.
## hub/specs/play-screen.md, section 17, and save-and-resume.md, 8.4 and 9. All its
## words are in start_wording.gd.
##
## It looks at the save folder and reads the pack from the disk each time open() is
## called, which it does itself when it enters the tree. It opens no game: it says
## which one was chosen, after the old one has been put aside, or after the save rules
## were told to try that again at each save.
##
## In the practice game PracticeLine says so on the start screen and first in both
## questions (section 26.1). The caller knows it from the launch option, so the line is
## there whatever is wrong with the pack.
##
## When any button, or Esc, finds that the saved game is not the one that was seen,
## nothing is done but showing the start screen as it is now, with ChangedLine.

## "Continue". saved is the data of the saved game, for SavedGame.go_on().
signal continued(saved: Dictionary)
## A new game with this pack: with a wizard to be made, or with the ready-made one. The
## save rules know what to do with the old game.
signal new_wizard_chosen(pack: Dictionary)
signal ready_made_chosen(pack: Dictionary)

const COLUMN_WIDTH := 700

## The button that each value of the main scene's start_with presses.
const _START_BUTTONS := {"ready_made": "ReadyMadeButton", "new_wizard": "NewWizardButton"}

var _saves: SaveFiles
var _save_folder: String
var _pack_folder: String
var _is_practice: bool

var _seen := {}  # what SaveFiles.look() returned when the start screen was last shown
var _pack := {}
var _is_asking := false  # one of the two questions is shown
var _chosen := Signal()  # of the new game that was asked for last


func _init(saves: SaveFiles, save_folder: String, pack_folder: String, is_practice: bool) -> void:
	_saves = saves
	_save_folder = save_folder
	_pack_folder = pack_folder
	_is_practice = is_practice
	custom_minimum_size.x = COLUMN_WIDTH
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", UiParts.GAP)


func _ready() -> void:
	open()


## Shows what there is now, and puts the focus on the first control.
func open() -> void:
	_show(_saves.look(), false)


## Does what pressing the button for this value of start_with does, if it is there.
func press(start_with: String) -> void:
	var button: Button = get_node_or_null(_START_BUTTONS.get(start_with, "NoButton"))
	if button != null:
		button.pressed.emit()


# --- The buttons ---


func _on_continue() -> void:
	var opened := _saves.continue_game(_seen["sha256"])
	if opened["error"] == "":
		continued.emit(opened["data"])
	else:
		_show_changed()


## Either button for a new game. chosen is the signal to send once it can start.
func _on_new_game(chosen: Signal) -> void:
	_chosen = chosen
	if not _saves.is_still(_seen["sha256"]):
		_show_changed()
	elif _seen["result"] == "no_save":
		_put_aside_and_start()
	else:
		_ask()


## With no saved game nothing is moved, but the save rules want to be told all the same.
func _put_aside_and_start() -> void:
	match _saves.set_aside(_seen["sha256"])["error"]:
		"":
			_chosen.emit(_pack)
		"set_aside_failed":
			_say_aside_failed()
		_:
			_show_changed()


func _start_unsaved() -> void:
	if _saves.is_still(_seen["sha256"]):
		_saves.start_without_saving(_seen["sha256"])
		_chosen.emit(_pack)
	else:
		_show_changed()


## To the start screen. It looks only once, so that no change goes by without the line.
func _go_back() -> void:
	var now := _saves.look()
	_show(now, now["sha256"] != _seen["sha256"])


func _show_changed() -> void:
	_show(_saves.look(), true)


func _unhandled_input(event: InputEvent) -> void:
	if _is_asking and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()


# --- Building ---


## The start screen for what look() returned now.
func _show(now: Dictionary, has_changed: bool) -> void:
	_is_asking = false
	_seen = now
	var loaded := PackLoader.new().load_pack(_pack_folder)
	var errors: Array = loaded["errors"]
	_pack = loaded["pack"] if errors.is_empty() else {}

	UiParts.clear(self)
	var buttons: Array[Control] = []
	if errors.is_empty():
		_add(self, "StartHeading", UiParts.heading(_pack["name"]))
	_add_practice_line(self)
	if has_changed:
		_add(self, "ChangedLine", UiParts.line(StartWording.CHANGED))
	match _seen["result"]:
		"no_save":
			pass
		"ready":
			buttons.append(_add(self, "ContinueButton",
					UiParts.button(StartWording.CONTINUE, _on_continue)))
			_add(self, "ContinueLine", UiParts.line(
					StartWording.continue_line(SavedGame.about(_seen["data"]))))
		_:
			_add(self, "SaveProblem", UiParts.line(StartWording.problem_line(_seen["result"])))
			_add(self, "SavePath", UiParts.line(StartWording.problem_path_line(
					ProjectSettings.globalize_path(_seen["path"]), OS.get_name())))
			_add(self, "SaveAdvice", UiParts.line(StartWording.PROBLEM_ADVICE))
	if errors.is_empty():
		if _pack["creation"] != null:
			buttons.append(_add(self, "NewWizardButton", UiParts.button(
					StartWording.NEW_WIZARD, _on_new_game.bind(new_wizard_chosen))))
		buttons.append(_add(self, "ReadyMadeButton", UiParts.button(
				StartWording.READY_MADE, _on_new_game.bind(ready_made_chosen))))
	UiParts.link_arrows(buttons)

	var controls := buttons.duplicate()
	if not errors.is_empty():
		controls.append(_add_pack_errors(errors))
	UiParts.link_tab(controls)
	controls[0].grab_focus()


## "Start another game?"
func _ask() -> void:
	var saved := {}
	if _seen["result"] == "ready":
		saved = SavedGame.about(_seen["data"])
	_show_question("StartQuestion", StartWording.ASIDE_TITLE, {
		"QuestionText": StartWording.aside_text(saved),
		"KeptLine": StartWording.kept_line(_saves.next_aside_name(),
				ProjectSettings.globalize_path(_save_folder), OS.get_name()),
	}, "PutAsideButton", UiParts.button(StartWording.PUT_ASIDE, _put_aside_and_start))


## "The old game could not be put aside."
func _say_aside_failed() -> void:
	_show_question("AsideFailed", StartWording.ASIDE_FAILED_TITLE,
			{"QuestionText": StartWording.ASIDE_FAILED_TEXT},
			"StartUnsavedButton", UiParts.button(StartWording.START_UNSAVED, _start_unsaved))


## A question in place of everything else. lines maps the name of each line to its text.
## "Go back" comes before the other button and has the focus.
func _show_question(node_name: String, title: String, lines: Dictionary,
		button_name: String, button: Button) -> void:
	_is_asking = true
	UiParts.clear(self)
	var question := UiParts.column()
	_add(self, node_name, question)
	_add_practice_line(question)
	_add(question, "QuestionTitle", UiParts.heading(title))
	for line_name: String in lines:
		_add(question, line_name, UiParts.line(lines[line_name]))
	var buttons: Array[Control] = [
		_add(question, "GoBackButton", UiParts.button(StartWording.GO_BACK, _go_back)),
		_add(question, button_name, button),
	]
	UiParts.link_arrows(buttons)
	UiParts.link_tab(buttons)
	buttons[0].grab_focus()


## Only in the practice game.
func _add_practice_line(parent: Control) -> void:
	if _is_practice:
		var line := UiParts.line(StartWording.PRACTICE_LINE)
		line.focus_mode = Control.FOCUS_NONE
		_add(parent, "PracticeLine", line)


## Returns the list, which takes the height that is left and scrolls.
func _add_pack_errors(errors: Array) -> Control:
	_add(self, "PackErrorsHeading", UiParts.heading(StartWording.PACK_ERRORS_HEADING))
	var list := ScrollContainer.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiParts.scroll_by_keys(list)
	_add(self, "PackErrors", list)
	var lines := UiParts.column()
	list.add_child(lines)
	for error: Dictionary in errors:
		lines.add_child(UiParts.line(PackLoader.describe_error(error)))
	return list


func _add(parent: Control, node_name: String, made: Control) -> Control:
	made.name = node_name
	parent.add_child(made)
	return made
