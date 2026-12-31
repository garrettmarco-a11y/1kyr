extends Control
## The project's main scene. It shows one screen at a time: the start screen, made by
## start_screen.gd, that of creation, made by creation_screen.gd, or the screen of play,
## also at the end, which is made here. That one shows the state, the open request and
## the record of the rules, sends back the player's answers, saves after each one that
## was accepted, and then reads everything again. Creation is saved here in the same
## way. No rule is decided. hub/specs/play-screen.md; saving is in save-and-resume.md.
##
## While the open request belongs to a succession (section 23), the left column holds
## SuccessionArea in place of RollArea, and RequestArea gets most of the height. Which
## of the two is there follows from the open request alone, each time the game is shown,
## so an answer, "Continue" and show_game() all come to the same. SuccessionArea is in
## the tree only then. PromptArea goes to its top when a succession begins and when it is
## over, and is left alone in between. Whether a game has succession data at all is asked
## of the rules, and the words are those of SuccessionWording.
##
## Every screen but the start screen stands in one frame: TopBar, under it SaveLine
## while the last save has failed, and below them the screen itself. To put another
## screen there, as _open_creation() does:
##   _show_top_bar(pack_name, places)  places maps the name of a node to its text, from
##                left to right: {"QuestionNumber": "Question 5 of 17"} for a question.
##                Call it again whenever a text changes
##   _show_in_frame(screen)  puts it in the place of the one shown there, which is
##                freed unless it is that of play. The screen gets all the height
##                that is left, and must ask for no more itself
##   _save(data)  sees to save_error and SaveLine, in or out of the tree. Call it
##                before the result of an action is shown
## A game that has just been saved is then shown with _open_game(), which leaves
## SaveLine as that save made it. show_game() takes the line away.
##
## Before the scene enters the tree, a test gives it a save_folder or a data_folder of
## its own, and may give it the other properties below (section 20). With neither, only
## the scene the program was started with goes on, in the owner's data folder.
##
## Which pack and which save folder are opened is worked out once, in _ready(), by
## launch_options.gd: the real game, or the practice game with its launch option. With an
## option that is not known the scene shows UnknownOption and nothing else, for good
## (section 26, and practice-pack.md, sections 6, 7 and 9).
##
## show_game(new_game, pack, screen_data) shows any other game in place of the one
## on the screen, and play goes on with it. Call it once the scene is in the tree. It
## saves nothing: the next accepted action does.
##   new_game     a Game made by the caller, with any wizard, starting lines and
##                limits, or by Game.from_data(). Give it this scene's rng, so
##                that one generator serves every game of the run
##   pack         the pack the Game was made from
##   screen_data  {} for a game before its first roll. For a later one it holds what
##                the rules do not keep, as in save-and-resume.md, 2.8:
##                  "roll"          the result of the last roll
##                  "visit_events"  every event since that roll, its own included
##                  "last_events"   the events of the last accepted action
##                A game that has been rolled and is not over must have the roll.
##                "last_events" alone is right after a death of age before it
## Starting a new game is the same call. Nothing of the game shown before is left,
## and both columns are at the top, or at the step marked "Now".
##
## After an action everything but sizes and scrolling is up to date when
## the call returns; those follow on the next frame.

const Game := preload("res://scripts/sim/game.gd")

const SMALLEST_WINDOW := Vector2i(1024, 600)
const MARGIN := 10
const PROMPT_SHARE := 45
const REQUEST_SHARE := 55
## The same two while a succession asks its questions.
const SUCCESSION_PROMPT_SHARE := 20
const SUCCESSION_REQUEST_SHARE := 100 - SUCCESSION_PROMPT_SHARE
const BACKGROUND := Color(0.22, 0.22, 0.25)

const NO_ROLL := "No roll yet. You start on prompt 1."
const NO_SAVE_FOLDER := "No save folder was given."

## The pack of the launch option, unless one is given.
var pack_folder := ""
## Made and seeded when the scene starts, unless one is given.
var rng: RandomNumberGenerator = null
## Chosen by the launch option inside data_folder, unless one is given. Then the launch
## option is not looked at.
var save_folder := ""
## The folder in which the save folders of both games stand.
var data_folder := ""
## The given options of practice-pack.md, 6.2. Only the program reads them from Godot.
var launch_options := PackedStringArray()
## The save rules for save_folder. Made from it, unless one is given.
var saves: SaveFiles = null
## "ready_made" or "new_wizard" presses that button of the start screen at once.
var start_with := ""

## For reading: the game being played and the wizard being made. Each is null while
## there is none.
var game: Game = null
var creation: Creation = null
## For reading: why the last save of that game or creation failed, save_failed or
## save_changed; "" if it worked, or none has been tried since "Continue". SaveLine is
## there exactly while this is not "".
var save_error := ""

var _is_practice := false  # by the launch option, whatever the pack is
var _pack := {}  # of the game or the creation
var _limits := {}  # of the creation, for the game that it begins
var _roll := {}  # the last roll, or {} before the first
var _visit_events := []  # since the last roll
var _last_events := []  # of the last action
## True from an action until the next key goes down.
var _key_is_used := false
var _can_go_back := Callable()  # what Esc does, if anything

## Holds the start screen or _frame.
var _page := VBoxContainer.new()
## The three that are kept while they are not shown, outside the tree: the frame, the
## screen of play and the line about a failed save.
var _frame := VBoxContainer.new()
var _play := HBoxContainer.new()
var _save_line := UiParts.line("")
## Holds the screen that stands in the frame.
var _framed := VBoxContainer.new()
var _top_bar := HBoxContainer.new()
var _pack_name := UiParts.line("")
var _places := HBoxContainer.new()
var _left := VBoxContainer.new()
var _playing := VBoxContainer.new()
## At the top of _playing during a succession, and otherwise null.
var _succession_area: SuccessionArea = null
## True from a question of a succession being shown until it has been scrolled to.
var _question_is_new := false
var _roll_area := VBoxContainer.new()
## Under RollArea. SuccessionArea has a border of its own.
var _roll_line := HSeparator.new()
var _prompt_area := PromptArea.new()
var _request_area := RequestArea.new()
var _record_sheet := RecordSheet.new()
## EndArea or LeaveQuestion in the left column, or null during play.
var _end_part: Control = null


func _init() -> void:
	_build()


func _ready() -> void:
	get_window().min_size = SMALLEST_WINDOW
	# Names and entries are the player's own words, never keys to translate.
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	theme = Theme.new()
	theme.default_font_size = RecordSheet.TEXT_SIZE
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	get_viewport().gui_focus_changed.connect(_outline_focus, CONNECT_DEFERRED)

	var opens := _what_opens()
	if opens.is_empty():
		_show_only_text("NoSaveFolder", NO_SAVE_FOLDER)
		return
	if opens.has("unknown"):
		_show_only_text("UnknownOption", StartWording.unknown_option_text(opens["unknown"]))
		return
	_is_practice = opens["practice"]
	save_folder = opens["save_folder"]
	if pack_folder == "":
		pack_folder = opens["pack_folder"]
	if saves == null:
		saves = SaveFiles.new(save_folder, SaveCheck.fits)
	_show_start_screen().press(start_with)


## What LaunchOptions.what_opens() says, or {} if there is no folder to open anything in.
func _what_opens() -> Dictionary:
	if save_folder != "":
		return {"practice": false, "pack_folder": LaunchOptions.REAL_PACK, "save_folder": save_folder}
	if get_tree().current_scene == self:
		if data_folder == "":
			data_folder = LaunchOptions.OWNERS_DATA
		if launch_options.is_empty():
			launch_options = LaunchOptions.given_options(
					OS.get_cmdline_args(), OS.get_cmdline_user_args())
	if data_folder == "":
		return {}
	return LaunchOptions.what_opens(launch_options, data_folder)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		# The frame first: what is in it goes with it.
		for kept: Variant in [_frame, _play, _save_line]:
			if is_instance_valid(kept) and kept.get_parent() == null:
				kept.free()


# --- Building ---


func _build() -> void:
	var background := ColorRect.new()
	background.color = BACKGROUND
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, MARGIN)
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	# New text has no width yet, so for a moment it is wrapped into a very tall
	# column. If the window changes size just then, the page grows to fit it and
	# Godot does not shrink it again, so it is fitted to the window once more.
	margin.resized.connect(func() -> void:
		margin.set_anchors_and_offsets_preset.call_deferred(Control.PRESET_FULL_RECT))
	margin.add_child(_page)
	_build_frame()
	_build_play()


func _build_frame() -> void:
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_top_bar.name = "TopBar"
	for bar: HBoxContainer in [_top_bar, _places]:
		bar.add_theme_constant_override("separation", MARGIN * 3)
	_top_bar.add_child(_pack_name)
	_top_bar.add_child(_places)
	_save_line.name = "SaveLine"
	_save_line.focus_mode = Control.FOCUS_NONE
	_framed.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for part: Control in [_top_bar, HSeparator.new(), _framed]:
		_frame.add_child(part)


func _build_play() -> void:
	_play.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play.add_child(_left)
	_play.add_child(VSeparator.new())
	_record_sheet.name = "RecordSheet"
	_record_sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiParts.scroll_by_keys(_record_sheet)
	_play.add_child(_record_sheet)

	_playing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left.add_child(_playing)
	_roll_area.name = "RollArea"
	_roll_area.add_theme_constant_override("separation", 0)
	_prompt_area.name = "PromptArea"
	_prompt_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_request_area.name = "RequestArea"
	_request_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_share_height(PROMPT_SHARE, REQUEST_SHARE)
	for part: Control in [
			_roll_area, _roll_line, _prompt_area, HSeparator.new(), _request_area]:
		_playing.add_child(part)

	_request_area.roll_pressed.connect(_on_roll)
	_request_area.age_pressed.connect(_show_age_list)
	_request_area.age_answered.connect(_on_age_answered)
	_request_area.answered.connect(_on_answered)
	_request_area.went_back.connect(_show_request_area)
	_request_area.end_confirmed.connect(_send)


func _share_height(prompt_share: int, request_share: int) -> void:
	_prompt_area.size_flags_stretch_ratio = prompt_share
	_request_area.size_flags_stretch_ratio = request_share


# --- The screens ---


## In place of every screen, when nothing is opened.
func _show_only_text(node_name: String, text: String) -> void:
	var line := UiParts.line(text)
	line.name = node_name
	line.focus_mode = Control.FOCUS_NONE
	_page.add_child(line)


## Reads the pack and the save folder again. Writes nothing.
func _show_start_screen() -> StartScreen:
	game = null
	creation = null
	_can_go_back = Callable()
	var start := StartScreen.new(saves, save_folder, pack_folder, _is_practice)
	start.name = "StartScreen"
	start.continued.connect(_go_on)
	start.new_wizard_chosen.connect(_start_new_wizard)
	start.ready_made_chosen.connect(_start_ready_made)
	_show_only(_page, start)
	return start


## Shows a screen under TopBar and SaveLine. See the top of this file.
func _show_in_frame(screen: Control) -> void:
	_show_only(_framed, screen)
	_show_only(_page, _frame)


## Exactly one screen is in each of the two holders.
func _show_only(holder: Container, screen: Control) -> void:
	for other: Node in holder.get_children():
		if other != screen:
			holder.remove_child(other)
			if other != _play and other != _frame:
				other.queue_free()
	if screen.get_parent() == null:
		holder.add_child(screen)


## See the top of this file.
func _show_top_bar(pack_name: String, places: Dictionary) -> void:
	_pack_name.text = pack_name
	for old: Node in _places.get_children():
		_places.remove_child(old)
		old.free()
	for node_name: String in places:
		var label := Label.new()
		label.name = node_name
		label.text = places[node_name]
		_places.add_child(label)


## Under TopBar while the last save has failed, and otherwise not in the tree.
func _show_save_line() -> void:
	_save_line.text = StartWording.save_failure_line(save_error, saves.was_ever_saved()) \
			if save_error != "" else ""
	var is_there := _save_line.get_parent() != null
	if save_error != "" and not is_there:
		_top_bar.add_sibling(_save_line)
	elif save_error == "" and is_there:
		_frame.remove_child(_save_line)


func _start_ready_made(pack: Dictionary) -> void:
	_start_game(Game.new(pack, rng, {}, [], SavedGame.new_limits()), pack)


## A game before its first roll, saved and then shown.
func _start_game(new_game: Game, pack: Dictionary) -> void:
	_save(SavedGame.of_game(pack, new_game, rng,
			{"roll": {}, "visit_events": [], "last_events": []}))
	_open_game(new_game, pack, {})


## "Continue". saved is the data of a game or of a wizard being made.
func _go_on(saved: Dictionary) -> void:
	var opened := SavedGame.go_on(saved, rng)
	if opened["phase"] == SavedGame.GAME:
		show_game(opened["game"], opened["pack"], opened["screen"])
		return
	save_error = ""
	_show_save_line()
	_hold_creation(opened["creation"], opened["pack"], opened["limits"])
	_open_creation(opened["screen"]["reread_entries"])


# --- Creation ---


func _start_new_wizard(pack: Dictionary) -> void:
	var limits := SavedGame.new_limits()
	_hold_creation(Creation.new(pack["creation"], limits), pack, limits)
	_save_creation(false)
	_open_creation(false)


func _hold_creation(new_creation: Creation, pack: Dictionary, limits: Dictionary) -> void:
	creation = new_creation
	_pack = pack
	_limits = limits


## Shows the question that is open. The signals about an answer and about another
## question come before the screen shows the result, so it is saved then.
func _open_creation(reread_entries: bool) -> void:
	var screen := CreationScreen.new(creation, _limits, reread_entries)
	var save := func(_told: Variant) -> void: _save_creation(screen.reread_entries)
	screen.answer_accepted.connect(save)
	screen.question_opened.connect(save)
	screen.question_shown.connect(_show_question_number)
	screen.begun.connect(_on_begun)
	_show_in_frame(screen)


## number_text is "" at the look over, which has no number.
func _show_question_number(number_text: String) -> void:
	_show_top_bar(_pack["name"], {"QuestionNumber": number_text} if number_text != "" else {})


func _save_creation(reread_entries: bool) -> void:
	_save(SavedGame.of_creation(_pack, _limits, creation, rng, {"reread_entries": reread_entries}))


## "Begin" was accepted.
func _on_begun(result: Dictionary) -> void:
	_start_game(Game.new(_pack, rng, result["wizard"], result["history"], _limits), _pack)


# --- Actions ---


## Shows a game and goes on with it. See the top of this file.
func show_game(new_game: Game, pack: Dictionary, screen_data: Dictionary = {}) -> void:
	save_error = ""
	_show_save_line()
	_open_game(new_game, pack, screen_data)


func _open_game(new_game: Game, pack: Dictionary, screen_data: Dictionary) -> void:
	game = new_game
	creation = null
	_pack = pack
	_roll = screen_data.get("roll", {})
	# _after() adds to this list, and the caller's must stay as it is.
	_visit_events = screen_data.get("visit_events", []).duplicate()
	_last_events = screen_data.get("last_events", [])
	_show_in_frame(_play)
	_show_all()
	_prompt_area.scroll_vertical = 0
	_record_sheet.scroll_to_top()


func _on_roll() -> void:
	var result := game.roll()
	if result["error"] == "":
		_roll = result["roll"]
		_visit_events = []
		_prompt_area.scroll_vertical = 0
	_after(result)


func _on_age_answered(answer: String) -> void:
	if answer == RequestArea.NOBODY:
		_show_request_area()
	else:
		_after(game.declare_dead_of_age(answer))


func _on_answered(answer: Variant) -> void:
	var request := game.request()
	if request["kind"] == "give_up_container":
		for option: Dictionary in request["options"]:
			if option["id"] == answer and option["ends_game"]:
				_show_end_warning(answer)
				return
	_send(answer)


func _send(answer: Variant) -> void:
	_after(game.answer(answer))


func _after(result: Dictionary) -> void:
	if result["error"] != "":
		_show_refusal(result["error"])
		return
	_last_events = result["events"]
	_visit_events.append_array(_last_events)
	_save_game()
	_show_all()


## The game that is shown, whole.
func _save_game() -> void:
	_save(SavedGame.of_game(_pack, game, rng,
			{"roll": _roll, "visit_events": _visit_events, "last_events": _last_events}))


## After every accepted action, before its result is shown. If it fails, SaveLine says
## so, play goes on and the next action tries again. data is as SavedGame makes it.
func _save(data: Dictionary) -> void:
	save_error = saves.save(data)["error"]
	_show_save_line()


## An ending that is not in the file would be lost, so it is saved once more, and if
## that fails the player is asked.
func _on_start_over() -> void:
	if save_error != "":
		_save_game()
	if save_error == "":
		_show_start_screen()
	else:
		_show_leave_question()


# --- Showing ---


func _show_all() -> void:
	var is_over := game.state() == Game.GAME_OVER
	var limit: Variant = _pack["prompt_limit"]
	var answered := "Answered: %d" % game.count()
	if limit != null:
		answered += " of %d" % limit
	_show_top_bar(_pack["name"],
			{"PromptNumber": "Prompt %d" % game.marker(), "AnsweredCount": answered})

	var record: Dictionary = game.summary()["record"] if is_over else game.record()
	_record_sheet.show_record(record, game.wizard(), game.limits(), is_over, game.line(),
			game.has_succession_data())

	_show_end_part(null)
	_playing.visible = not is_over
	_show_succession()
	if is_over:
		_show_end()
	else:
		_show_roll()
		_show_prompt()
		_show_request_area()


func _show_end() -> void:
	_can_go_back = Callable()
	_request_area.clear()
	var end := EndArea.new(game.summary(), game.limits(), _pack["prompt_limit"],
			game.has_succession_data())
	end.name = "EndArea"
	end.start_over_pressed.connect(_on_start_over)
	_show_end_part(end)
	_focus_end_part(end.controls())


func _show_leave_question() -> void:
	var question := LeaveQuestion.new()
	question.name = "LeaveQuestion"
	question.went_back.connect(_show_end)
	question.left.connect(_show_start_screen)
	_show_end_part(question)
	_focus_end_part(question.controls())
	_can_go_back = _show_end


## Puts this in the left column in place of the one there, or nothing if it is null.
func _show_end_part(part: Control) -> void:
	if _end_part != null:
		_left.remove_child(_end_part)
		# One of its buttons may be the one that is being pressed.
		_end_part.queue_free()
	_end_part = part
	if part != null:
		part.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_left.add_child(part)


func _focus_end_part(controls: Array[Control]) -> void:
	controls[0].grab_focus()
	_link_tab(controls + ([_record_sheet] as Array[Control]))


## SuccessionArea in place of RollArea while a succession asks, and RollArea otherwise.
func _show_succession() -> void:
	var is_on := _is_succession()
	if is_on != (_succession_area != null):
		if is_on:
			_succession_area = SuccessionArea.new()
			_succession_area.name = "SuccessionArea"
			_playing.add_child(_succession_area)
			_playing.move_child(_succession_area, 0)
			_share_height(SUCCESSION_PROMPT_SHARE, SUCCESSION_REQUEST_SHARE)
		else:
			_succession_area.free()
			_succession_area = null
			_share_height(PROMPT_SHARE, REQUEST_SHARE)
		_roll_area.visible = not is_on
		_roll_line.visible = not is_on
		_prompt_area.scroll_vertical = 0
	if is_on:
		_succession_area.show_succession(game.line(), game.request())


func _is_succession() -> bool:
	return game.request().get("step_kind", "") == "succession"


func _show_roll() -> void:
	UiParts.clear(_roll_area)
	var lines: Array[String] = [NO_ROLL]
	if not _roll.is_empty():
		lines = Wording.roll_lines(_roll, _pack["wraps"])
	for line: String in lines:
		_roll_area.add_child(UiParts.line(line))


func _show_prompt() -> void:
	if _roll.is_empty():
		var wizard := game.wizard()
		_prompt_area.show_start(wizard.get("name", ""), wizard["concept"])
		return
	var entry := _prompt_entry()
	_prompt_area.show_prompt(
			Wording.prompt_heading(_roll["prompt"], _roll["entry"]), entry["text"],
			Wording.step_rows(entry["steps"], _visit_events, game.request()))


func _show_request_area() -> void:
	_can_go_back = Callable()
	var happened := _happened()
	var request := game.request()
	if request.is_empty():
		var says_it_saves := _roll.is_empty() and save_error == ""
		_request_area.show_ready(happened, not game.can_die_of_age().is_empty(),
				StartWording.SAVE_NOTE if says_it_saves else "")
		_name_save_note()
	elif _is_succession():
		_show_succession_question(happened, request)
	else:
		# The closing entry has step 0 and is not written in the pack.
		var outer := {}
		if request["step"] > 0:
			outer = _prompt_entry()["steps"][request["step"] - 1]
		var limits := game.limits()
		var has_data := game.has_succession_data()
		_request_area.show_request(happened, request,
				Wording.request_words(request, outer, game.record(), limits, has_data), limits, "",
				has_data)
	_link_request_area()


func _show_succession_question(happened: Array[String], request: Dictionary) -> void:
	var asked_for: Dictionary = _pack["succession"]
	var limits := game.limits()
	_request_area.show_request(happened, request,
			SuccessionWording.request_words(request, game.record(), limits, game.line(),
					game.succession(), asked_for),
			limits, SuccessionWording.opening_text(request, asked_for["text"]), true)
	_question_is_new = true


## What the last action changed, in every game.
func _happened() -> Array[String]:
	return SuccessionWording.event_lines(_last_events, game.record(), game.line())


func _name_save_note() -> void:
	for label: Label in _request_area.find_children("*", "Label", true, false):
		if label.text == StartWording.SAVE_NOTE:
			label.name = "SaveNote"


func _show_age_list() -> void:
	var may_die := game.can_die_of_age()
	var record := game.record()
	_request_area.show_age_list(_happened(),
			record["traits"].filter(func(item: Dictionary) -> bool: return item["id"] in may_die))
	_can_go_back = _show_request_area
	_link_request_area()


func _show_end_warning(container_id: String) -> void:
	for container: Dictionary in game.record()["containers"]:
		if container["id"] == container_id:
			_request_area.show_end_warning(container["name"], container_id)
	_can_go_back = _show_request_area
	_link_request_area()


func _show_refusal(error: String) -> void:
	var kind: String = game.request().get("kind", "")
	var can_be_mended := error in ["empty_text", "text_too_long", "empty_name", "name_too_long"] \
			or (error == "bad_value" and kind in ["create_trait", "create_character"])
	if not can_be_mended:
		_show_all()
	if game.state() != Game.GAME_OVER:
		_request_area.show_error(Wording.refusal_line(error, kind, game.limits()))
	_scroll_later()


## The current prompt entry as written in the pack.
func _prompt_entry() -> Dictionary:
	var prompt: Dictionary = _pack["prompts"][_roll["prompt"] - Movement.FIRST_PROMPT]
	return prompt["entries"][_roll["entry"] - 1]


# --- Focus, keys and scrolling ---


func _link_request_area() -> void:
	_link_tab(_request_area.controls() + ([_prompt_area, _record_sheet] as Array[Control]))
	_scroll_later()


## Godot hides the outline of a control that was given the focus with the mouse, and
## that of the control that had it already when it is clicked.
func _outline_focus(control: Control) -> void:
	if is_instance_valid(control) and control.has_focus() and not control.has_focus(true):
		control.grab_focus()


func _link_tab(controls: Array[Control]) -> void:
	_key_is_used = true
	UiParts.link_tab(controls)


## Sizes are settled on the next frame, and only then can anything be scrolled to.
func _scroll_later() -> void:
	if not get_tree().process_frame.is_connected(_scroll):
		get_tree().process_frame.connect(_scroll, CONNECT_ONE_SHOT)


func _scroll() -> void:
	# "Start over" may have come first.
	if not _play.is_inside_tree():
		return
	if _succession_area == null:
		_prompt_area.scroll_to_now()
	elif _question_is_new:
		# Not after a refused answer: that would scroll away from what was being done.
		_request_area.scroll_to_question()
	_question_is_new = false
	_request_area.scroll_to_error()


## One key press gives at most one answer: the repeats of a key that has done
## something never reach the controls that are shown next.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		# Once the click has done its work. No signal tells of the focus if it stays.
		(func() -> void: _outline_focus(get_viewport().gui_get_focus_owner())).call_deferred()
	if not event is InputEventKey or not event.pressed:
		return
	if not event.echo:
		_key_is_used = false
	elif _key_is_used:
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _can_go_back.is_valid() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_can_go_back.call()
