class_name StartScreen
extends VBoxContainer
## The start screen and its question "Start another game?".
## hub/specs/play-screen.md, section 17, and save-and-resume.md, 8.4 and 9. All its
## words are in start_wording.gd.
##
## It looks at the save folder and reads the pack from the disk each time open() is
## called, which it does itself when it enters the tree. It opens no game: it says
## which one was chosen, after the old one has been put aside.
##
## When a button finds that the saved game has changed, or the old one cannot be put
## aside, nothing is done but showing the screen again as it is now.

## "Continue". saved is the data of the saved game, for SavedGame.go_on().
signal continued(saved: Dictionary)
## A new game with the ready-made wizard of this pack. Nothing is in its way.
signal ready_made_chosen(pack: Dictionary)

const COLUMN_WIDTH := 700

## The button that each value of the main scene's start_with presses.
const _START_BUTTONS := {"ready_made": "ReadyMadeButton", "new_wizard": "NewWizardButton"}

var _saves: SaveFiles
var _save_folder: String
var _pack_folder: String

var _seen := {}  # what SaveFiles.look() returned when the screen was opened
var _pack := {}
var _is_asking := false


func _init(saves: SaveFiles, save_folder: String, pack_folder: String) -> void:
	_saves = saves
	_save_folder = save_folder
	_pack_folder = pack_folder
	custom_minimum_size.x = COLUMN_WIDTH
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", UiParts.GAP)


func _ready() -> void:
	open()


## Shows what there is now, and puts the focus on the first control.
func open() -> void:
	_is_asking = false
	_seen = _saves.look()
	var loaded := PackLoader.new().load_pack(_pack_folder)
	var errors: Array = loaded["errors"]
	_pack = loaded["pack"] if errors.is_empty() else {}

	UiParts.clear(self)
	var buttons: Array[Control] = []
	if errors.is_empty():
		_add(self, "StartHeading", UiParts.heading(_pack["name"]))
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
		buttons.append(_add(self, "ReadyMadeButton",
				UiParts.button(StartWording.READY_MADE, _on_ready_made)))
	UiParts.link_arrows(buttons)

	var controls := buttons.duplicate()
	if not errors.is_empty():
		controls.append(_add_pack_errors(errors))
	UiParts.link_tab(controls)
	controls[0].grab_focus()


## Does what pressing the button for this value of start_with does, if it is there.
func press(start_with: String) -> void:
	var button: Button = get_node_or_null(_START_BUTTONS.get(start_with, "NoButton"))
	if button != null:
		button.pressed.emit()


# --- The buttons ---


func _on_continue() -> void:
	# This version cannot make a wizard yet, so there is nothing to go on with.
	if _seen["data"]["phase"] == SavedGame.CREATION:
		open()
		return
	var opened := _saves.continue_game(_seen["sha256"])
	if opened["error"] == "":
		continued.emit(opened["data"])
	else:
		open()


func _on_ready_made() -> void:
	if not _saves.is_still(_seen["sha256"]):
		open()
	elif _seen["result"] == "no_save":
		_put_aside_and_start()
	else:
		_ask()


## With no saved game nothing is moved, but the save rules want to be told all the same.
func _put_aside_and_start() -> void:
	if _saves.set_aside(_seen["sha256"])["error"] == "":
		ready_made_chosen.emit(_pack)
	else:
		open()


func _unhandled_input(event: InputEvent) -> void:
	if _is_asking and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		open()


# --- Building ---


## "Start another game?" in place of everything else.
func _ask() -> void:
	_is_asking = true
	UiParts.clear(self)
	var question := UiParts.column()
	_add(self, "StartQuestion", question)
	var saved := {}
	if _seen["result"] == "ready":
		saved = SavedGame.about(_seen["data"])
	_add(question, "QuestionTitle", UiParts.heading(StartWording.ASIDE_TITLE))
	_add(question, "QuestionText", UiParts.line(StartWording.aside_text(saved)))
	_add(question, "KeptLine", UiParts.line(StartWording.kept_line(_saves.next_aside_name(),
			ProjectSettings.globalize_path(_save_folder), OS.get_name())))
	var buttons: Array[Control] = [
		_add(question, "GoBackButton", UiParts.button(StartWording.GO_BACK, open)),
		_add(question, "PutAsideButton",
				UiParts.button(StartWording.PUT_ASIDE, _put_aside_and_start)),
	]
	UiParts.link_arrows(buttons)
	UiParts.link_tab(buttons)
	buttons[0].grab_focus()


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
