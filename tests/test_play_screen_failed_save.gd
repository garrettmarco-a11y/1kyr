extends RefCounted
## What the player sees when saving fails: SaveLine, and leaving an end that is not
## saved. Case numbers are those of hub/specs/play-screen.md, section 13.2. Case 90 is
## in test_play_screen_layout.gd, and a game closed after saving works again is in
## test_start_screen_continue.gd.
##
## Every failure is a real one, made as in hub/specs/save-and-resume.md, section 7.
## Case 82 in creation is in test_play_screen_creation_failed_save.gd.

const Shared := preload("res://tests/test_play_screen.gd")
const Start := preload("res://tests/test_start_screen.gd")
const CHECK := Shared.CHECK
const GAIN := Shared.GAIN
const WRITE_ENCOUNTER := Shared.WRITE_ENCOUNTER
## A folder of this name is in the way of every save.
const IN_THE_WAY := "game.sav.new"

const SAVED_BEFORE := "The game could not be saved. You can go on playing, and it tries again after your next answer or roll. If you close it now, it opens again where it was last saved."
const NEVER_SAVED := "The game could not be saved. You can go on playing, and it tries again after your next answer or roll. If you close it now, this game is lost."
const CHANGED := "This window no longer saves, because the saved game was changed by another window or program. You can go on playing here, but it is not kept. To go on with the saved game, close this window and start the game again."
const NOT_SAVED := "The end of this game is not saved. If you leave it now, you cannot read it again."

var _script_errors := Shared.Errors.new()


# --- Helpers ---


## The text of SaveLine, or "" if it is not in the tree.
func _line(p: Shared.Play) -> String:
	return "" if p.node("SaveLine") == null else p.node("SaveLine").text


## A game of two prompts, each only a sentence. It is at its end, and since the roll
## to the second prompt no save has worked.
func _unsaved_end() -> Shared.Play:
	var p := Shared.Play.new(Shared.one_prompt([[WRITE_ENCOUNTER], [WRITE_ENCOUNTER]], {}, 2))
	p.press("RollButton")
	p.write("The first.")
	p.pick("family")
	p.disk.make_folder(IN_THE_WAY)
	p.press("RollButton")
	p.write("The second.")
	p.pick("family")
	p.check("at the end")
	return p


func _is_leave_question(p: Shared.Play, when: String) -> void:
	p.eq("question " + when, p.lines("LeaveQuestion"), [NOT_SAVED, "Go back", "Leave it"])
	p.eq("its text " + when, Start.text_of(p, "QuestionText"), NOT_SAVED)
	p.eq("focus " + when, p.focus(), p.node("GoBackButton"))
	p.eq("EndArea " + when, p.node("EndArea"), null)
	p.eq("the sheet stays " + when, p.lines("RecordSheet")[0], "The record at the end")
	p.eq("line " + when, _line(p), SAVED_BEFORE)


# --- SaveLine ---


func test_case_82_and_83_in_play() -> String:
	var p := Shared.rolled([CHECK, GAIN, CHECK])
	p.eq("saving works", p.node("SaveLine"), null)
	var saved := p.disk.files()
	p.disk.make_folder(IN_THE_WAY)
	p.pick("read_the_room")
	p.check("after a save that failed")
	p.eq("the answer stands", p.statuses(), ["Done", "Now", "Waiting"])
	p.eq("line", _line(p), SAVED_BEFORE)
	p.eq("the file", p.disk.files()["game.sav"], saved["game.sav"])

	# 83: a refused answer leaves it as it is.
	var line := p.node("SaveLine")
	p.type("NameBox", "Hum")
	p.press("SendButton")
	p.has_line("RequestArea", "Not accepted: Choose Mundane or Magical.")
	p.eq("after a refusal", _line(p), SAVED_BEFORE)
	p.disk.remove(IN_THE_WAY)
	p.press("SendButton")
	p.eq("nothing tries by itself, nor after a refusal", _line(p), SAVED_BEFORE)
	p.choose("TypeChoice", "Magical")
	p.press("SendButton")
	p.eq("after a save that worked", p.node("SaveLine"), null)
	p.eq("it is out of the tree", line.is_inside_tree(), false)
	p = p.reopen()
	p.press("ContinueButton")
	p.eq("the save holds all", p.statuses(), ["Done", "Done", "Now"])
	p.has_line("RecordSheet", "[x] Read the Room - Mundane, checked")
	p.has_line("RecordSheet", "[ ] Hum - Magical")
	p.eq("not after Continue", p.node("SaveLine"), null)
	return p.finish()


func test_case_82_at_the_last_answer() -> String:
	var p := Shared.Play.new(Shared.one_prompt([[WRITE_ENCOUNTER]], {}, 1))
	p.press("RollButton")
	p.write("The only one.")
	p.disk.make_folder(IN_THE_WAY)
	p.pick("family")
	p.check("at the end")
	p.has_line("HistoryList", "The only one.")
	p.eq("focus", p.focus(), p.node("HistoryList"))
	p.eq("line", _line(p), SAVED_BEFORE)
	return p.finish()


## The folder's path runs through a file, so not even the first save works.
func test_a_game_that_was_never_saved() -> String:
	var disk := Shared.Folder.new()
	disk.write("file", PackedByteArray([1]))
	var whole := disk.path
	disk.path = whole.path_join("file/saves")
	var p := Shared.Play.new(Shared.RITUAL, 1, "ready_made", disk)
	p.check_shown("before the first roll")
	p.eq("line", _line(p), NEVER_SAVED)
	p.eq("SaveNote", p.node("SaveNote"), null)
	p.press("RollButton")
	p.eq("after a roll", _line(p), NEVER_SAVED)
	disk.path = whole
	disk.remove("file")
	p.answer_any()
	p.eq("after a save that worked", p.node("SaveLine"), null)
	return p.finish()


## The note that the game saves and the line that it does not are never both there.
func test_save_note_gives_way_to_the_line() -> String:
	var p := Shared.Play.new()
	p.eq("note at first", p.node("SaveNote") != null, true)
	p.disk.make_folder(IN_THE_WAY)
	p.press("AgeButton")
	p.pick("dana")
	p.eq("line", _line(p), SAVED_BEFORE)
	p.eq("no note", p.node("SaveNote"), null)
	p.press("AgeButton")
	p.pick("none")
	p.eq("line after Nobody", _line(p), SAVED_BEFORE)
	p.eq("no note after Nobody", p.node("SaveNote"), null)
	p.disk.remove(IN_THE_WAY)
	p.press("AgeButton")
	p.pick("marcus")
	p.eq("no line", p.node("SaveLine"), null)
	p.eq("the note is back", p.node("SaveNote") != null, true)
	return p.finish()


## Also the text of one failure in place of that of another.
func test_case_84_two_scenes_on_one_file() -> String:
	var a := Shared.rolled([CHECK, CHECK, CHECK, CHECK])
	var b := Shared.Play.new(a.pack_folder, 2, "", a.disk)
	b.press("ContinueButton")
	b.disk.make_folder(IN_THE_WAY)
	b.pick("read_the_room")
	b.eq("the first failure", _line(b), SAVED_BEFORE)
	var line := b.node("SaveLine")
	b.disk.remove(IN_THE_WAY)

	a.pick("draw_a_warding_circle")
	a.eq("A saves", a.node("SaveLine"), null)
	var files := a.disk.files()
	b.pick("work_through_the_night")
	b.eq("replaced", _line(b), CHANGED)
	b.eq("in the same node", b.node("SaveLine"), line)
	b.pick("draw_a_warding_circle")
	b.eq("still", _line(b), CHANGED)
	b.check("although it is not saved")
	b.eq("B goes on", b.statuses(), ["Done", "Done", "Done", "Now"])
	b.eq("the file is A's", b.disk.files(), files)
	return a.finish() + b.finish()


func test_save_line_takes_no_focus() -> String:
	var p := Shared.rolled([CHECK, CHECK])
	p.disk.make_folder(IN_THE_WAY)
	p.pick("read_the_room")
	await p.frame()
	await p.frame()
	var line := p.node("SaveLine")
	p.eq("focus mode", line.focus_mode, Control.FOCUS_NONE)
	var first := p.focus()
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = line.get_global_rect().get_center()
		click.global_position = click.position
		Shared.Play.root().push_input(click)
	p.eq("focus after a click", p.focus(), first)
	for i in 20:
		p.key(KEY_TAB)
		p.eq("Tab %d" % i, p.focus() == null or p.focus() == line, false)
		if p.focus() == first:
			break
	p.eq("round again", p.focus(), first)
	return p.finish()


# --- A whole game without a save ---


## Every text that is shown but SaveLine and SaveNote.
func _without_messages(p: Shared.Play) -> Array:
	return p.visible().filter(func(shown: Array) -> bool:
		return not shown[1] in [SAVED_BEFORE, NEVER_SAVED, CHANGED, StartWording.SAVE_NOTE])


func test_a_whole_game_with_every_save_failing() -> String:
	var good := Shared.Play.new(Shared.RITUAL, 5)
	var disk := Shared.Folder.new()
	disk.make_folder(IN_THE_WAY)
	var bad := Shared.Play.new(Shared.RITUAL, 5, "ready_made", disk)
	var actions := 0
	while actions < 400 and good.problems.is_empty() and bad.problems.is_empty():
		var when := "after action %d" % actions
		bad.eq("screen " + when, _without_messages(bad), _without_messages(good))
		bad.eq("line " + when, _line(bad), NEVER_SAVED)
		bad.check_shown(when)
		if good.screen.game.state() == "game_over":
			break
		for p: Shared.Play in [good, bad]:
			if p.screen.game.state() == "ready_to_roll":
				p.press("RollButton")
			else:
				p.answer_any()
		actions += 1
	bad.eq("it is a long game", actions > 20, true)
	bad.eq("state", bad.screen.game.state(), "game_over")
	bad.eq("history, ending and record", bad.screen.game.summary(), good.screen.game.summary())
	bad.eq("list", bad.lines("HistoryList"), good.lines("HistoryList"))
	bad.eq("sheet", bad.lines("RecordSheet"), good.lines("RecordSheet"))
	bad.eq("generator", bad.rng.state, good.rng.state)
	bad.eq("files", disk.files(), {IN_THE_WAY: "folder"})
	return good.finish() + bad.finish()


# --- "Start over" ---


func test_case_85_an_end_that_is_not_saved() -> String:
	var p := _unsaved_end()
	var end := p.visible()
	var files := p.disk.files()
	p.press("StartOverButton")
	_is_leave_question(p, "at first")
	p.press("GoBackButton")
	p.eq("the ending again", p.visible(), end)
	p.eq("focus", p.focus(), p.node("HistoryList"))
	p.eq("no question", p.node("LeaveQuestion"), null)
	p.key(KEY_ESCAPE)
	p.eq("Esc does nothing at the end", p.visible(), end)

	p.press("StartOverButton")
	_is_leave_question(p, "again")
	p.key(KEY_ESCAPE)
	p.eq("the ending after Esc", p.visible(), end)
	p.eq("focus after Esc", p.focus(), p.node("HistoryList"))

	p.press("StartOverButton")
	p.press("LeaveButton")
	p.eq("start screen", Start.shown(p),
			["StartHeading", "ContinueButton", "ContinueLine", "ReadyMadeButton"])
	p.eq("what the file holds", Start.text_of(p, "ContinueLine"),
			"The ready-made wizard. Prompts answered: 1 of 2.")
	p.eq("focus on the start screen", p.focus(), p.node("ContinueButton"))
	for node_name: String in ["TopBar", "SaveLine", "LeaveQuestion", "RecordSheet"]:
		p.eq(node_name, p.node(node_name), null)
	p.eq("game", p.screen.game, null)
	p.eq("files", p.disk.files(), files)
	p.key(KEY_ESCAPE)
	p.eq("Esc does not lead back", p.node("EndArea"), null)

	p.press("ContinueButton")
	p.eq("not after Continue", p.node("SaveLine"), null)
	p.eq("error", p.screen.save_error, "")
	return p.finish()


func test_case_86_start_over_saves_after_all() -> String:
	var p := _unsaved_end()
	var end := _without_messages(p)
	p.press("StartOverButton")
	p.press("GoBackButton")
	p.disk.remove(IN_THE_WAY)
	p.press("StartOverButton")
	p.eq("no question", p.node("LeaveQuestion"), null)
	p.eq("line", Start.text_of(p, "ContinueLine"),
			"The ready-made wizard. This game is over. Open it to read what you wrote.")
	p.eq("SaveLine", p.node("SaveLine"), null)
	p.press("ContinueButton")
	p.eq("the whole ending was saved", p.visible(), end)
	return p.finish()


## The last try can fail in another way than the save before it.
func test_start_over_shows_why_it_failed_now() -> String:
	var p := _unsaved_end()
	p.disk.remove(IN_THE_WAY)
	p.disk.write("game.sav", PackedByteArray([1, 2, 3]))
	p.press("StartOverButton")
	p.eq("question", Start.text_of(p, "QuestionText"), NOT_SAVED)
	p.eq("line", _line(p), CHANGED)
	p.press("GoBackButton")
	p.eq("line at the end", _line(p), CHANGED)
	return p.finish()


class Counting extends SaveFiles:
	var saves := 0

	func save(data: Dictionary) -> Dictionary:
		saves += 1
		return super(data)


## Case 88: not even the same bytes are written once more.
func test_start_over_after_a_good_save_writes_nothing() -> String:
	var disk := Shared.Folder.new()
	var counting := Counting.new(disk.path, SaveCheck.fits)
	var p := Shared.Play.new(Shared.one_prompt([[WRITE_ENCOUNTER]], {}, 1), 1, "ready_made",
			disk, counting)
	p.press("RollButton")
	p.answer_all()
	var files := disk.files()
	var before := counting.saves
	p.press("StartOverButton")
	p.eq("start screen", p.node("StartScreen") != null, true)
	p.eq("saves", counting.saves, before)
	p.eq("files", disk.files(), files)
	return p.finish()


# --- LeaveQuestion by keyboard ---


func test_the_keys_in_the_question() -> String:
	var p := _unsaved_end()
	p.press("StartOverButton")
	var go_back := p.node("GoBackButton")
	var leave := p.node("LeaveButton")
	var round_trip := [go_back, leave, p.node("RecordSheet")]
	for i: int in 3:
		p.eq("Tab %d" % i, p.focus(), round_trip[i])
		p.key(KEY_TAB)
	p.eq("round again", p.focus(), go_back)
	for i: int in 3:
		p.key(KEY_TAB, {"shift_pressed": true})
		p.eq("Shift+Tab %d" % i, p.focus(), round_trip[-1 - i])
	for step: Array in [[KEY_DOWN, leave], [KEY_DOWN, leave], [KEY_UP, go_back], [KEY_UP, go_back]]:
		p.key(step[0])
		p.eq("arrow", p.focus(), step[1])
	p.node("RecordSheet").grab_focus()
	p.key(KEY_ESCAPE)
	p.eq("Esc from the sheet", p.focus(), p.node("HistoryList"))
	return p.finish()


## Presses a button and holds the key.
func _hold_enter(p: Shared.Play, button: String) -> void:
	p.node(button).grab_focus()
	p.key_down(KEY_ENTER)
	for i in 8:
		p.key_down(KEY_ENTER, {"echo": true})
	p.key_up(KEY_ENTER)


func test_a_held_key_presses_nothing_more() -> String:
	var p := _unsaved_end()
	_hold_enter(p, "StartOverButton")
	_is_leave_question(p, "after a held key")
	_hold_enter(p, "GoBackButton")
	p.check("after holding Enter on Go back")
	p.eq("focus", p.focus(), p.node("HistoryList"))
	p.press("StartOverButton")
	_hold_enter(p, "LeaveButton")
	p.eq("start screen", p.node("StartScreen") != null, true)
	p.eq("focus on the start screen", p.focus(), p.node("ContinueButton"))
	return p.finish()


# --- The frame ---


func test_the_same_nodes_on_every_screen() -> String:
	var p := Shared.Play.new(Shared.one_prompt([[WRITE_ENCOUNTER]], {}, 1))
	var bar := p.node("TopBar")
	p.disk.make_folder(IN_THE_WAY)
	p.press("RollButton")
	var line := p.node("SaveLine")
	p.eq("a line in play", line != null, true)
	p.answer_all()
	p.eq("at the end", [p.node("TopBar"), p.node("SaveLine")], [bar, line])
	p.press("StartOverButton")
	p.eq("in the question", [p.node("TopBar"), p.node("SaveLine")], [bar, line])
	p.press("LeaveButton")
	p.eq("start screen", [bar.is_inside_tree(), line.is_inside_tree()], [false, false])
	p.disk.remove(IN_THE_WAY)
	p.press("ReadyMadeButton")
	p.eq("in the question of the start screen", bar.is_inside_tree(), false)
	p.press("PutAsideButton")
	p.check("in the next game")
	p.eq("the next game", p.node("TopBar"), bar)
	p.eq("its first save works", p.node("SaveLine"), null)
	p.disk.make_folder(IN_THE_WAY)
	p.press("RollButton")
	p.eq("a line in the next game", p.node("SaveLine"), line)
	return p.finish()


## A game handed over by a caller has nothing to do with the save that failed before.
func test_show_game_takes_the_line_away() -> String:
	var p := Shared.rolled([CHECK, CHECK])
	p.disk.make_folder(IN_THE_WAY)
	p.pick("read_the_room")
	p.eq("line", _line(p), SAVED_BEFORE)
	var pack: Dictionary = PackLoader.new().load_pack(p.pack_folder)["pack"]
	p.screen.show_game(Start.Game.new(pack, p.rng, {}, [], SavedGame.new_limits()), pack)
	p.eq("another game", p.node("SaveLine"), null)
	p.eq("error", p.screen.save_error, "")
	return p.finish()


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func test_freeing_the_scene_leaves_no_node() -> String:
	var tree := Shared.Play.root().get_tree()
	var ways := {
		"start screen": func() -> Shared.Play: return Start.start(),
		"play": func() -> Shared.Play: return Shared.rolled([CHECK]),
		"play with the line": func() -> Shared.Play:
			var p := Shared.rolled([CHECK, CHECK])
			p.disk.make_folder(IN_THE_WAY)
			p.pick("read_the_room")
			return p,
		"play after the line": func() -> Shared.Play:
			var p := Shared.rolled([CHECK, CHECK, CHECK])
			p.disk.make_folder(IN_THE_WAY)
			p.pick("read_the_room")
			p.disk.remove(IN_THE_WAY)
			p.pick("work_through_the_night")
			return p,
		"creation": func() -> Shared.Play: return Shared.Play.new(Shared.RITUAL, 1, "new_wizard"),
		"creation with the line, at its second question": func() -> Shared.Play:
			var p := Shared.Play.new(Shared.RITUAL, 1, "new_wizard")
			p.disk.make_folder(IN_THE_WAY)
			p.type("NameBox", "Ines")
			p.press("SendButton")
			p.eq("line", _line(p), SAVED_BEFORE)
			return p,
		"creation gone on with, at a starting entry": func() -> Shared.Play:
			var p := Start.start(Start.creation_saved_at("entry_2"))
			p.press("ContinueButton")
			return p,
		"play after creation": func() -> Shared.Play:
			var p := Start.start(Start.creation_saved_at("review"))
			p.press("ContinueButton")
			p.press("SendButton")
			p.check_shown("after Begin")
			return p,
		"the end": _unsaved_end,
		"the question": func() -> Shared.Play:
			var p := _unsaved_end()
			p.press("StartOverButton")
			return p,
		"start screen after it": func() -> Shared.Play:
			var p := _unsaved_end()
			p.press("StartOverButton")
			p.press("LeaveButton")
			return p,
	}
	for screen: String in ways:
		await tree.process_frame
		await tree.process_frame
		var before := _orphans()
		var p: Shared.Play = ways[screen].call()
		var problem := p.finish()
		# What was taken out of the tree is freed at the end of the frame.
		await tree.process_frame
		await tree.process_frame
		if problem != "" or _orphans() != before:
			return "%s: %d nodes are left. %s" % [screen, _orphans() - before, problem]
	return ""


## The part of case 82 about its place, and the step marked "Now" is still in view
## although the line has taken some of the height.
func test_the_place_of_the_line() -> String:
	var steps := []
	for i in 12:
		steps.append(GAIN)
	var p := Shared.rolled(steps)
	p.screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.screen.size = Vector2(1024, 600)
	for i in 5:
		p.answer_any()
	await p.frame()
	await p.frame()
	p.disk.make_folder(IN_THE_WAY)
	p.answer_any()
	await p.frame()
	await p.frame()
	var line := p.node("SaveLine").get_global_rect()
	p.eq("under the top bar", line.position.y >= p.node("TopBar").get_global_rect().end.y, true)
	for area: String in ["RollArea", "RecordSheet"]:
		p.eq("above " + area, line.end.y <= p.node(area).get_global_rect().position.y, true)
	p.eq("over the whole width", [line.position.x, line.end.x],
			[p.node("RollArea").get_global_rect().position.x,
			p.node("RecordSheet").get_global_rect().end.x])
	var now := p.node("Step7").get_global_rect()
	p.eq("marks", p.statuses()[6], "Now")
	p.eq("the step is in view: %s" % now,
			p.node("PromptArea").get_global_rect().grow(1).encloses(now), true)
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
