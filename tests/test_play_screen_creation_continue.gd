extends RefCounted
## Coming back to a wizard being made, and a created wizard's game that is closed again
## and again. Case numbers are those of hub/specs/play-screen.md, section 13.2. To close
## and open the program is Play.reopen(): a new scene on the same folder, with another
## seed.

const Shared := preload("res://tests/test_play_screen.gd")
const Start := preload("res://tests/test_start_screen.gd")
const Creating := preload("res://tests/test_play_screen_creation.gd")
const Back := preload("res://tests/test_creation_screen_back.gd")
const Data := preload("res://tests/test_creation_data.gd")

var _script_errors := Shared.Errors.new()


# --- Helpers ---


## Everything on the creation screen and above it, with what is typed and chosen, the
## row with the border, the place of the focus, and the generator.
func _all_of(p: Shared.Play) -> Dictionary:
	var s := Creating.making(p)
	return {
		"shown": p.visible(), "top bar": p.lines("TopBar"), "form": s.held(),
		"bordered": Back._bordered(s), "focus": p.screen.get_path_to(p.focus()).get_name_count(),
		"focused": [p.focus().get_class(), p.focus().get("text"), p.focus().get_index()],
		"reread": [p.node("RereadLine") != null, s.screen.reread_entries],
		"draft": p.screen.creation.draft(), "seed": p.rng.seed, "state": p.rng.state,
	}


## Closes, opens and continues. The screen must be as in want, or as it is now.
func _come_back(p: Shared.Play, when: String, want: Dictionary = {}) -> Shared.Play:
	if want.is_empty():
		want = _all_of(p)
	var files := p.disk.files()
	p = p.reopen()
	p.press("ContinueButton")
	var got := _all_of(p)
	for part: String in want:
		p.eq("%s after coming back %s" % [part, when], got[part], want[part])
	p.eq("files " + when, p.disk.files(), files)
	p.eq("screens " + when, Creating.screens(p), ["CreationScreen"])
	p.eq("game " + when, p.screen.game, null)
	p.eq("SaveLine " + when, p.node("SaveLine"), null)
	return p


# --- Each question ---


func test_case_72_every_question() -> String:
	var problem := ""
	for reread: bool in [false, true]:
		var p := Creating.start(3)
		var s := Creating.making(p)
		while s.open() != "review" and p.problems.is_empty():
			# Before the question has an answer.
			if not reread:
				p = _come_back(p, "at %s, not answered" % s.open())
				s = Creating.making(p)
			# So that the state is more than what the seed alone gives.
			p.rng.randi()
			Creating.answer_as_ines(s)
		if reread:
			s.press(s.row("character_3"))
			s.retype("NameBox", "Oona")
			s.send()
		for id: String in ["review"] + Data.IDS:
			if id != "review":
				p.rng.randi()
				s.press(s.row(id))
			p.eq("open", p.screen.creation.draft()["open"], id)
			Back._has_reread_line(s, "at " + id, reread)
			p = _come_back(p, "at %s, %s" % [id, reread])
			s = Creating.making(p)
			Back._has_reread_line(s, "after coming back at " + id, reread)
		p.eq("the seed is that of the first scene", p.rng.seed, 3)
		if reread:
			# The line goes with the next accepted answer, as if never closed.
			s.send()
			Back._has_reread_line(s, "after an answer", false)
			p = _come_back(p, "without the line again")
		problem += p.finish()
	return problem


func test_case_79_what_was_not_sent_is_gone() -> String:
	var typed := "Half a sentence nobody has sent"
	var p := Creating.start()
	var forms := 0
	for id: String in Data.IDS:
		var s := Creating.making(p)
		var opened := _all_of(p)
		if s.node("KindChoice") != null:
			s.press(s.node("KindChoice").get_children().back())
		for box: String in ["NameBox", "WritingBox"]:
			if s.node(box) != null:
				s.type(box, typed)
		if s.node("StationaryBox") != null:
			s.press(s.node("StationaryBox"))
		for choice: String in ["TypeChoice", "DispositionChoice"]:
			if s.node(choice) != null:
				s.press(s.node(choice).get_child(1))
		p.eq("something is typed at " + id, s.held() == opened["form"], false)
		p.eq("the typed text is not in the file",
				p.disk.files()["game.sav"].get_string_from_utf8().contains(typed), false)
		p = _come_back(p, "at " + id, opened)
		Creating.answer_as_ines(Creating.making(p))
		forms += 1
	p.eq("the look over", p.screen.creation.draft(), Data.DRAFT_ROW_22)
	p.eq("forms", forms, 17)
	return p.finish()


# --- The pack and the limits of the save ---


## Save rules: a saved game keeps the pack it began with.
func test_another_number_of_skills_in_the_folder() -> String:
	var p := Creating.start(1, Start.ritual_copy())
	for i in 5:
		Creating.answer_as_ines(Creating.making(p))
	var file: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string(Shared.RITUAL + "/creation.json"))
	Data.step(file, "skills")["ask"] = [{"count": 4}]
	Start.ritual_copy({"creation.json": file})
	for number: int in [6, 7, 8]:
		p = p.reopen()
		p.eq("ContinueLine", Start.text_of(p, "ContinueLine"),
				"A wizard you are making. Question %d of 17." % number)
		p.press("ContinueButton")
		p.has_line("TopBar", "Question %d of 17" % number)
		p.eq("heading", Start.text_of(p, "QuestionHeading"), "Skill %d of 3" % (number - 5))
		Creating.answer_as_ines(Creating.making(p))
	var s := Creating.making(p)
	while s.open() != "review" and p.problems.is_empty():
		Creating.answer_as_ines(s)
	s.send()
	Creating.check_begun(p)
	p.eq("the pack of the game", Creating.saved(p)["pack"]["creation"], Creating.Creator.real_pack())
	# A new wizard is asked for four.
	p = p.reopen()
	p.press("NewWizardButton")
	p.press("PutAsideButton")
	p.has_line("TopBar", "Question 1 of 18")
	return p.finish()


func test_the_limits_of_the_save_stay() -> String:
	var limits := SavedGame.new_limits()
	limits["ENTRY_TEXT_MAX_LENGTH"] = 123
	limits["MAX_ACTIVE_CONTAINERS"] = 6
	var disk := Shared.Folder.new()
	SaveFiles.new(disk.path).save(SavedGame.of_creation(
			PackLoader.new().load_pack(Shared.RITUAL)["pack"], limits, Data.at("entry_3").c,
			RandomNumberGenerator.new(), {"reread_entries": false}))
	var p := Start.start(disk)
	p.press("ContinueButton")
	for id: String in ["entry_3", "entry_4"]:
		p.has_line("QuestionArea", "0 of 123 characters")
		Creating.answer_as_ines(Creating.making(p))
		p.eq("limits in the file after " + id, Creating.saved(p)["limits"], limits)
	Creating.making(p).send()
	p.check_shown("after Begin")
	p.has_line("RecordSheet", "4 of 6 slots used")
	p.eq("limits of the game", p.screen.game.limits(), limits)
	p.eq("limits in its file", Creating.saved(p)["limits"], limits)
	return p.finish()


# --- A whole game ---


## The next action of a whole game, always the same in the same place: the rows of
## wizard-creation.md, section 12, then "Begin", then play. action counts from 0.
## false once the game is over.
func _act(p: Shared.Play, action: int) -> bool:
	if p.screen.creation != null:
		var s := Creating.making(p)
		if action >= Data.ROWS.size():
			s.send()
		elif Data.ROWS[action].has("to"):
			s.press(s.row(Data.ROWS[action]["to"]))
		else:
			s.fill(Data.ROWS[action]["say"])
			s.send()
		return true
	match p.screen.game.state():
		"game_over":
			return false
		"ready_to_roll":
			p.press("RollButton")
		_:
			p.answer_any()
	return true


func test_the_same_wizard_and_game_closed_after_every_action() -> String:
	var open := Creating.start(5)
	var rolls := []
	var screens := [open.visible()]
	while _act(open, screens.size() - 1) and open.problems.is_empty() and screens.size() < 400:
		# Row 6 is refused, and what is typed there does not come back.
		screens.append(null if screens.size() == 6 else open.visible())
		rolls.append(open.screen._roll)
	open.eq("it is a long game", screens.size() > Data.ROWS.size() + 20, true)
	open.eq("over", open.screen.game.state(), "game_over")
	open.eq("a summary with a history", open.screen.game.summary()["history"].slice(0, 4),
			Data.lines_in_play())
	var lines := open.lines("HistoryList")
	open.eq("What you wrote", lines.filter(
			func(line: String) -> bool: return line.begins_with("Before the first prompt")).size(), 4)
	var at := -1
	for line: Dictionary in Data.STARTING_LINES:
		var next := lines.find(line["text"])
		open.eq("in the order written: " + line["text"], next > at, true)
		at = next
	open.eq("they come first", at < lines.find(Shared.SENTENCE), true)
	var summary: Dictionary = open.screen.game.summary()
	var saved := open.disk.files()
	var state := open.rng.state
	var problem := open.finish()

	var p := Creating.start(5)
	for i: int in screens.size():
		if i > 0:
			_act(p, i - 1)
			p.eq("roll", p.screen._roll, rolls[i - 1])
		p = p.reopen(1000 + i)
		p.press("ContinueButton")
		if screens[i] != null:
			p.eq("screen", p.visible(), screens[i])
		if not p.problems.is_empty():
			return "after action %d: %s" % [i, p.finish()]
	p.eq("the ending, the history and the record", p.screen.game.summary(), summary)
	p.eq("What you wrote", p.lines("HistoryList"), lines)
	p.eq("the generator", p.rng.state, state)
	p.eq("the file", p.disk.files(), saved)
	return problem + p.finish()


# --- In the middle of a third prompt ---


## Makes Ines with the controls and plays to the question of case 77.
func _to_the_third_prompt() -> Shared.Play:
	var p := Creating.start(1)
	Back.carry_out_rows(Creating.making(p))
	Creating.making(p).send()
	Creating.check_begun(p)
	for prompt: int in [8, 5]:
		p.press("RollButton")
		p.has_line("TopBar", "Prompt %d" % prompt)
		while p.screen.game.state() == "answering" and p.problems.is_empty():
			_answer_first(p)
	p.press("RollButton")
	p.eq("roll", p.lines("RollArea").slice(0, 1), ["d10: 10   d6: 6"])
	p.has_line("PromptArea", "Prompt 1, first entry")
	for kind: String in ["choose_entry", "choose_trait"]:
		p.eq("the question", p.screen.game.request()["kind"], kind)
		_answer_first(p)
	return p


## The first option, and "Orla Finch", neutral, for each new Character.
func _answer_first(p: Shared.Play) -> void:
	match p.screen.game.request()["kind"]:
		"create_character":
			p.type("NameBox", "Orla Finch")
			if p.node("TypeChoice") != null:
				p.press_button(p.node("TypeChoice").get_child(0))
			p.choose("DispositionChoice", "Neutral")
			p.press("SendButton")
		"write_entry", "create_trait":
			p.answer_any()
		_:
			p.pick(p.options()[0].get_meta("answer"))


func test_case_77_closed_in_the_middle_of_a_third_prompt() -> String:
	var p := _to_the_third_prompt()
	var before := p.visible()
	p.eq("marks", p.statuses(), ["Done", "Done", "Now", "Waiting"])
	p.has_line("RequestArea", "Tomas Reik is dead.")
	p.has_line("RequestArea", "Name your new Skill")
	p.has_line("TopBar", "Answered: 2 of 12")
	p.type("NameBox", "Half a na")
	p.eq("typed", p.visible() == before, false)
	var files := p.disk.files()

	p = p.reopen(99)
	p.eq("ContinueLine", Start.text_of(p, "ContinueLine"), "Ines Marlow. Prompts answered: 2 of 12.")
	p.eq("focus on the start screen", p.focus(), p.node("ContinueButton"))
	p.press("ContinueButton")
	p.eq("the screen", p.visible(), before)
	p.eq("NameBox", Start.text_of(p, "NameBox"), "")
	p.eq("focus", p.focus(), p.node("NameBox"))
	p.eq("files", p.disk.files(), files)
	p.check_shown("after coming back")

	# Finished with the same answers as a game that was never closed.
	var never := _to_the_third_prompt()
	for q: Shared.Play in [p, never]:
		while q.screen.game.state() == "answering" and q.problems.is_empty():
			_answer_first(q)
		q.eq("answered", q.screen.game.count(), 3)
		q.press("RollButton")
	p.eq("the next roll", p.screen._roll, never.screen._roll)
	p.eq("the screen after it", p.visible(), never.visible())
	return p.finish() + never.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
