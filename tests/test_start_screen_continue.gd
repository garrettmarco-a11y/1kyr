extends RefCounted
## Saving after every action, and coming back with "Continue". Case numbers are those of
## hub/specs/play-screen.md, section 13.2. To close and open the program is
## Play.reopen(): a new scene on the same folder, with another seed.
## Coming back to a wizard being made is in test_play_screen_creation_continue.gd.

const Shared := preload("res://tests/test_play_screen.gd")
const Start := preload("res://tests/test_start_screen.gd")
const CHECK := Shared.CHECK
const GAIN := Shared.GAIN
const WRITE_ENCOUNTER := Shared.WRITE_ENCOUNTER
const LOSE_RELATIONSHIP := {"kind": "lose_container", "container_kind": "relationship"}
const LOSE_TRADITION := {"kind": "lose_tradition"}

var _script_errors := Shared.Errors.new()


## Closes, opens and continues, and says that all looks as it did in want, and that
## "Continue" writes nothing. Without want, that is what is on the screen now.
func _come_back(p: Shared.Play, want: Array = []) -> Shared.Play:
	if want.is_empty():
		want = p.visible()
	var files := p.disk.files()
	p = p.reopen()
	p.press("ContinueButton")
	p.eq("everything on the screen", p.visible(), want)
	p.eq("files", p.disk.files(), files)
	p.eq("no start screen", p.node("StartScreen"), null)
	p.eq("focus is on the first control", p.focus(), p.node("HistoryList") \
			if p.screen.game.state() == "game_over" else p.screen._request_area.controls()[0])
	p.eq("sheet is at its top", p.node("RecordSheet").scroll_vertical, 0)
	p.check_shown("after coming back")
	return p


# --- A whole game ---


## One action, always the same in the same place. false once the game is over.
func _act(p: Shared.Play) -> bool:
	match p.screen.game.state():
		"game_over":
			return false
		"ready_to_roll":
			p.press("RollButton")
		_:
			p.answer_any()
	return true


## Also case 78: the screen is compared after each action, and in some of those places
## a step has been skipped in the middle of a prompt.
func test_a_whole_game_closed_after_every_action() -> String:
	var open := Shared.Play.new(Shared.RITUAL, 5)
	var screens := [open.visible()]
	var rolls := [open.screen._roll]
	while _act(open) and open.problems.is_empty() and screens.size() < 400:
		screens.append(open.visible())
		rolls.append(open.screen._roll)
	var summary: Dictionary = open.screen.game.summary()
	var saved := open.disk.files()
	open.eq("it is a long game", screens.size() > 20, true)
	var problem := open.finish()

	var p := Shared.Play.new(Shared.RITUAL, 5)
	var skipped := 0
	for i: int in screens.size():
		if i > 0:
			_act(p)
		if p.screen.game.state() == "answering" and "Skipped" in " ".join(p.statuses()):
			skipped += 1
		p = _come_back(p, screens[i])
		p.eq("roll", p.screen._roll, rolls[i])
		if not p.problems.is_empty():
			return "after action %d: %s" % [i, p.finish()]
	p.eq("the ending, the history and the record", p.screen.game.summary(), summary)
	p.eq("the file", p.disk.files(), saved)
	p.eq("places with a skipped step", skipped > 0, true)
	return problem + p.finish()


# --- Coming back to each place ---


func test_case_78_marks_and_reasons() -> String:
	var p := Shared.rolled([LOSE_TRADITION, LOSE_TRADITION, CHECK, GAIN])
	p.pick("patient_book_magic")
	p.eq("marks", p.statuses(),
			["Done", "Skipped: you have no Tradition to lose.", "Now", "Waiting"])
	p.has_line("RequestArea", "Skipped: Lose a Tradition.")
	p = _come_back(p)
	return p.finish()


func test_case_79_what_was_not_sent_is_gone() -> String:
	var typed := "Half a sentence nobody has sent"
	var steps := [GAIN, {"kind": "gain_resource"}, {"kind": "gain_tradition"},
			{"kind": "create_character"}, WRITE_ENCOUNTER]
	var p := Shared.rolled(steps)
	var forms := 0
	while p.screen.game.state() == "answering" and p.problems.is_empty():
		var opened := p.everything()
		forms += 1
		for box: String in ["NameBox", "WritingBox"]:
			if p.node(box) != null:
				p.type(box, typed)
		for box: String in ["StationaryBox", "HeirBox"]:
			if p.node(box) != null:
				p.press_button(p.node(box))
		for choice: String in ["TypeChoice", "DispositionChoice"]:
			if p.node(choice) != null:
				p.press_button(p.node(choice).get_child(1))
		p.eq("something is typed", p.everything() == opened, false)
		p.eq("the typed text is not in the file",
				p.disk.files()["game.sav"].get_string_from_utf8().contains(typed), false)
		p = _come_back(p, opened)
		p.answer_any()
	p.eq("forms", forms, 6)
	return p.finish()


func test_case_80_before_a_roll() -> String:
	var p := Shared.Play.new()
	p = _come_back(p)
	p.eq("focus", p.focus(), p.node("RollButton"))
	p.eq("roll", p.lines("RollArea"), ["No roll yet. You start on prompt 1."])
	p.has_line("PromptArea", "Your wizard")
	p.eq("SaveNote", Start.text_of(p, "SaveNote"), StartWording.SAVE_NOTE)
	# A death of age before the first roll is saved too.
	p.press("AgeButton")
	p.pick("dana")
	p = _come_back(p)
	p.has_line("RequestArea", "Dana is dead.")
	p.has_line("RecordSheet", "DEAD Dana, a sister - Mundane, friendly, of age")
	p.press("RollButton")
	p.answer_all()
	p.eq("between two prompts", p.screen.game.state(), "ready_to_roll")
	p = _come_back(p)
	p.eq("focus after a prompt", p.focus(), p.node("RollButton"))
	p.eq("no SaveNote", p.node("SaveNote"), null)
	for status: String in p.statuses():
		p.eq("a finished step: " + status,
				status.begins_with("Done") or status.begins_with("Skipped"), true)
	return p.finish()


func test_case_81_the_list_and_the_warning() -> String:
	var p := Shared.Play.new()
	var before := p.everything()
	p.press("AgeButton")
	p = _come_back(p, before)
	p.eq("request area", p.lines("RequestArea").slice(0, 2), ["Roll", "Someone has died of age"])
	var problem := p.finish()

	p = Shared.rolled([LOSE_RELATIONSHIP], Shared.wizard_with({"ra": 1, "pa": 1}))
	before = p.everything()
	p.pick("ra")
	p.has_line("RequestArea", "This ends the game.")
	p = _come_back(p, before)
	p.eq("focus", p.focus(), p.option("ra"))
	p.key(KEY_ESCAPE)
	p.eq("Esc does nothing", p.everything(), before)
	return problem + p.finish()


# --- The end ---


## A finished game for each reason, by the reason.
func _finished() -> Dictionary:
	var poor := Shared.ritual_wizard()
	for list: String in ["skills", "resources", "traditions"]:
		poor[list] = []
	var games := {}
	games["unpaid_cost"] = Shared.rolled([CHECK], poor)
	games["last_relationship_lost"] = Shared.rolled([LOSE_RELATIONSHIP],
			Shared.wizard_with({"ra": 1, "pa": 1}))
	games["last_relationship_lost"].answer_all()
	games["prompt_limit"] = Shared.Play.new(Shared.one_prompt([[WRITE_ENCOUNTER]], {}, 1))
	games["prompt_limit"].press("RollButton")
	games["prompt_limit"].answer_all()
	games["no_entries_left"] = Shared.rolled([WRITE_ENCOUNTER])
	games["no_entries_left"].answer_all()
	games["no_entries_left"].press("RollButton")
	return games


func test_case_87_and_88_the_end() -> String:
	var games := _finished()
	var problem := ""
	for reason: String in games:
		var p: Shared.Play = games[reason]
		p.eq("reason", p.screen.game.summary()["reason"], reason)
		var before := p.visible()
		var files := p.disk.files()
		p = p.reopen()
		p.eq("line", Start.text_of(p, "ContinueLine"),
				"The ready-made wizard. This game is over. Open it to read what you wrote.")
		p.press("ContinueButton")
		p.eq("the end", p.visible(), before)
		p.eq("focus", p.focus(), p.node("HistoryList"))
		p.press("StartOverButton")
		p.eq("start screen", Start.shown(p),
				["StartHeading", "ContinueButton", "ContinueLine", "ReadyMadeButton"])
		p.eq("focus on the start screen", p.focus(), p.node("ContinueButton"))
		p.eq("files", p.disk.files(), files)
		p.press("ContinueButton")
		p.eq("the same end", p.visible(), before)
		p.eq("files at the end", p.disk.files(), files)
		p.press("StartOverButton")
		p.press("ReadyMadeButton")
		p.eq("question", Start.text_of(p, "QuestionText"), "Your finished game will be put aside,"
				+ " and you can no longer read it from here.")
		problem += p.finish()
	return problem


# --- When it is saved ---


func test_a_refused_action_saves_nothing() -> String:
	var p := Shared.rolled([GAIN])
	# A save would bring the file back.
	p.disk.remove("game.sav")
	p.type("NameBox", "Hum")
	p.press("SendButton")
	p.has_line("RequestArea", "Not accepted: Choose Mundane or Magical.")
	p.eq("files after a refusal", p.disk.files(), {})
	p.choose("TypeChoice", "Magical")
	p.press("SendButton")
	p.eq("files after the answer", p.disk.files().keys(), ["game.sav"])
	return p.finish()


## The save rules, with a look at the screen at the moment of each save.
class Watching extends SaveFiles:
	var look_at := Callable()
	var shown := []

	func save(data: Dictionary) -> Dictionary:
		shown.append(look_at.call() if look_at.is_valid() else null)
		return super(data)


func test_it_is_saved_before_the_result_is_shown() -> String:
	var disk := Shared.Folder.new()
	var saves := Watching.new(disk.path, SaveCheck.fits)
	var p := Shared.Play.new(Shared.one_prompt([[GAIN]]), 1, "ready_made", disk, saves)
	# Not what is typed: only what the screen says.
	saves.look_at = p._lines_of.bind(p.screen)
	for i in 2:
		var before := p._lines_of(p.screen)
		_act(p)
		p.eq("on the screen while saving", saves.shown.back(), before)
	p.eq("one save for each action", saves.shown.size(), 3)
	saves.look_at = Callable()
	return p.finish()


func test_a_save_that_fails() -> String:
	var p := Shared.rolled([CHECK, CHECK, CHECK])
	var saved: PackedByteArray = p.disk.files()["game.sav"]
	p.disk.make_folder("game.sav.new")
	p.pick("read_the_room")
	p.eq("error", p.screen.save_error, "save_failed")
	p.has_line("RequestArea", "Read the Room is checked.")
	p.eq("the answer stands", p.statuses(), ["Done", "Now", "Waiting"])
	p.has_not("RequestArea", "saved")
	p.check("after a save that failed")
	p.eq("the old save is whole", p.disk.files()["game.sav"], saved)
	p.disk.remove("game.sav.new")
	p.pick("work_through_the_night")
	p.eq("no error", p.screen.save_error, "")
	p.eq("files", p.disk.files().keys(), ["game.sav"])
	p = _come_back(p)
	p.eq("both answers are there", p.statuses(), ["Done", "Done", "Now"])
	return p.finish()


## Saving fails for a while in the middle of a game, and then works again.
func test_a_game_closed_after_saving_works_again() -> String:
	var p := Shared.Play.new(Shared.RITUAL, 5)
	for i in 12:
		if i == 4:
			p.disk.make_folder("game.sav.new")
		elif i == 11:
			p.disk.remove("game.sav.new")
		p.eq("action %d" % i, _act(p), true)
		p.eq("SaveLine after action %d" % i, p.node("SaveLine") != null, i >= 4 and i < 11)
	p = _come_back(p)
	return p.finish()


## The line that promises to save is not shown while that is not true.
func test_the_first_save_fails() -> String:
	var disk := Shared.Folder.new()
	disk.make_folder("game.sav.new")
	var p := Shared.Play.new(Shared.RITUAL, 1, "ready_made", disk)
	p.check_shown("although it is not saved")
	p.eq("error", p.screen.save_error, "save_failed")
	p.eq("SaveNote", p.node("SaveNote"), null)
	disk.remove("game.sav.new")
	p.press("AgeButton")
	p.pick("dana")
	p.eq("SaveNote after a save", Start.text_of(p, "SaveNote"), StartWording.SAVE_NOTE)
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
