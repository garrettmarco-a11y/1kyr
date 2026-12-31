extends RefCounted
## Making a wizard in the main scene, from NewWizardButton to "Begin", and the saves on
## the way. Case numbers are those of hub/specs/play-screen.md, section 13.2. The other
## files named test_play_screen_creation_... use the helpers here.

const Shared := preload("res://tests/test_play_screen.gd")
const Start := preload("res://tests/test_start_screen.gd")
const Continue := preload("res://tests/test_start_screen_continue.gd")
const Creator := preload("res://tests/test_creation_screen.gd")
const Back := preload("res://tests/test_creation_screen_back.gd")
const Data := preload("res://tests/test_creation_data.gd")
const Show := Creator.Show
const RITUAL := Shared.RITUAL

const NO_RELATIONSHIP := "Not accepted: You cannot begin without a Relationship. Make at least one starting entry an Encounter."

var _script_errors := Shared.Errors.new()


# --- Helpers ---


## A new creation at its first question, in a folder of its own.
static func start(with_seed: int = 1, folder: String = RITUAL) -> Shared.Play:
	return Shared.Play.new(folder, with_seed, "new_wizard")


## The saved creation of Start.creation_saved_at(), gone on with.
static func at(id: String) -> Shared.Play:
	var p := Start.start(Start.creation_saved_at(id))
	p.press("ContinueButton")
	return p


## The controls of the creation screen in the main scene. What goes wrong is told to p,
## which has to be finished. Good until p is reopened or "Begin" is accepted.
static func making(p: Shared.Play) -> Show:
	if p.screen.creation == null or p.node("CreationScreen") == null:
		p.problems.append("no wizard is being made")
		return null
	var session := Data.Session.new(p.screen.creation)
	session.problems = p.problems
	return Show.new(session, {}, Vector2.ZERO, false, p.node("CreationScreen"))


## What game.sav holds, read through the save rules by another program.
static func saved(p: Shared.Play) -> Dictionary:
	var seen := SaveFiles.new(p.disk.path, SaveCheck.fits).look()
	p.eq("the file can be opened", seen["result"], "ready")
	return seen["data"] if seen["result"] == "ready" else {}


## Which of the three screens are in the tree.
static func screens(p: Shared.Play) -> Array:
	return ["StartScreen", "CreationScreen", "RecordSheet"].filter(
			func(screen: String) -> bool: return p.node(screen) != null)


## Answers the open question as Ines does.
static func answer_as_ines(s: Show) -> void:
	s.fill(Data.DRAFT_ROW_22["answers"][s.open()])
	s.send()


## A pack whose entries may all be Experiments, for case 70.
static func pack_with_free_entries() -> String:
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RITUAL + "/creation.json"))
	Data.step(file, "entries")["ask"] = [{"count": 2}]
	return Start.ritual_copy({"creation.json": file})


## The game before its first roll as in case 58, and the file that goes with it.
static func check_begun(p: Shared.Play) -> void:
	p.check_shown("after Begin")
	p.eq("screens after Begin", screens(p), ["RecordSheet"])
	p.eq("creation after Begin", p.screen.creation, null)
	p.eq("wizard", p.screen.game.wizard(), Data.WIZARD)
	p.eq("history", p.screen.game.history(), Data.lines_in_play())
	p.eq("prompt area", p.lines("PromptArea").slice(0, 3), ["Your wizard", "Ines Marlow", Data.CONCEPT])
	var sheet := p.lines("RecordSheet")
	var at_name := sheet.find("Name")
	p.eq("Name before Concept", sheet.slice(at_name, at_name + 4),
			["Name", "Ines Marlow", "Concept", Data.CONCEPT])
	for line: String in ["Tomas Reik - Mundane, friendly", "Widow Halloran - Mundane, hostile",
			"Pim - Magical, neutral, Heir", "The Drowned Clerk - Magical, hostile",
			"4 of 5 slots used"]:
		p.has_line("RecordSheet", line)
	p.eq("focus", p.focus(), p.node("RollButton"))
	p.eq("top bar", p.lines("TopBar"), ["Thousand Year Ritual", "Prompt 1", "Answered: 0 of 12"])
	var data := saved(p)
	p.eq("phase", data["phase"], "game")
	p.eq("draft", data["draft"], null)
	p.eq("saved wizard", data["wizard"], Data.WIZARD)
	p.eq("saved lines", data["game"]["history"], Data.lines_in_play())
	p.eq("saved screen", data["screen"], {"roll": {}, "visit_events": [], "last_events": []})


# --- From start to finish ---


## Case 58 follows at the end, with a wizard made without going back.
func test_case_56_every_question() -> String:
	var p := Start.start()
	p.press("NewWizardButton")
	var s := making(p)
	for i: int in Data.IDS.size():
		var id: String = Data.IDS[i]
		Creator.check_new_question(s, id)
		p.eq("top bar at " + id, p.lines("TopBar"),
				["Thousand Year Ritual", "Question %d of 17" % (i + 1)])
		p.eq("QuestionNumber at " + id, Start.text_of(p, "QuestionNumber"),
				"Question %d of 17" % (i + 1))
		p.eq("screens at " + id, screens(p), ["CreationScreen"])
		p.eq("the open question in the file", saved(p)["draft"]["open"], id)
		p.eq("game at " + id, p.screen.game, null)
		answer_as_ines(s)
	p.eq("the look over", s.text("QuestionHeading"), "Your wizard")
	p.eq("top bar at the look over", p.lines("TopBar"), ["Thousand Year Ritual"])
	p.eq("QuestionNumber at the look over", p.node("QuestionNumber"), null)
	p.eq("focus", p.focus(), p.node("QuestionArea"))
	s.send()
	check_begun(p)
	return p.finish()


func test_cases_57_and_58_the_rows_of_section_12() -> String:
	var p := start()
	var s := making(p)
	Back.carry_out_rows(s, func(number: int) -> void:
		var data := saved(p)
		p.eq("phase after row %d" % number, data["phase"], "creation")
		p.eq("draft in the file after row %d" % number, data["draft"], p.screen.creation.draft())
		p.eq("reread_entries in the file after row %d" % number, data["screen"],
				{"reread_entries": number in [20, 21]})
		if number in [8, 22]:
			p.eq("the draft shown after row %d" % number, data["draft"],
					Data.DRAFT_ROW_8 if number == 8 else Data.DRAFT_ROW_22))
	p.eq("the button", s.text("SendButton"), "Begin")
	s.send()
	check_begun(p)
	# It is a game like any other.
	p.press("RollButton")
	p.answer_all()
	p.eq("played on", p.screen.game.count(), 1)
	return p.finish()


## The game takes over the generator, and nothing was drawn before it.
func test_the_first_roll_is_that_of_the_seed() -> String:
	var want := Shared.Play.new(RITUAL, 7)
	want.press("RollButton")
	var p := start(7)
	var s := making(p)
	while s.open() != "review" and p.problems.is_empty():
		answer_as_ines(s)
	s.send()
	p.press("RollButton")
	p.eq("roll", p.lines("RollArea"), want.lines("RollArea"))
	p.eq("generator", p.rng.state, want.rng.state)
	return want.finish() + p.finish()


# --- One save for one action ---


## What was on the screen at each save, without what is typed.
func _watching(p: Shared.Play) -> Continue.Watching:
	var saves: Continue.Watching = p.screen.saves
	saves.look_at = p._lines_of.bind(p.screen)
	return saves


## The action saves once, while the screen shows what it showed before.
func _saves_once(p: Shared.Play, what: String, action: Callable) -> void:
	var saves := _watching(p)
	var before := p._lines_of(p.screen)
	var count := saves.shown.size()
	var file: Variant = p.disk.files().get("game.sav")
	action.call()
	p.eq("saves for " + what, saves.shown.size(), count + 1)
	p.eq("on the screen while saving " + what, saves.shown.back(), before)
	p.eq("the screen has changed after " + what, p._lines_of(p.screen) == before, false)
	p.eq("the file has changed after " + what, p.disk.files().get("game.sav") == file, false)


func _saves_nothing(p: Shared.Play, what: String, action: Callable) -> void:
	var saves := _watching(p)
	var count := saves.shown.size()
	var files := p.disk.files()
	action.call()
	p.eq("saves for " + what, saves.shown.size(), count)
	p.eq("files after " + what, p.disk.files(), files)


## Also cases 59, 67 and 70, as far as they read the file.
func test_one_save_for_one_action() -> String:
	var disk := Shared.Folder.new()
	var folder := pack_with_free_entries()
	var p := Start.start(disk, folder, Continue.Watching.new(disk.path, SaveCheck.fits))
	_saves_once(p, "the start", p.press.bind("NewWizardButton"))
	var s := making(p)
	_saves_nothing(p, "a refused name", func() -> void:
		s.refused("Not accepted: Give your wizard a name first."))
	for id: String in Data.IDS.slice(0, 15):
		var answer: Dictionary = Data.DRAFT_ROW_22["answers"][id].duplicate()
		if id == "entry_1":
			answer["kind"] = "experiment"
		s.fill(answer)
		_saves_once(p, "the answer to " + id, s.send)
	_saves_nothing(p, "a refused Begin", func() -> void: s.refused(NO_RELATIONSHIP))
	_saves_once(p, "Back", func() -> void: s.press(s.node("BackButton")))
	p.eq("open", saved(p)["draft"]["open"], "entry_2")
	s.type("NameBox", "!")
	_saves_nothing(p, "the row of the open question", func() -> void: s.press(s.row("entry_2")))
	_saves_once(p, "a row", func() -> void: s.press(s.row("skill_1")))
	p.eq("open", saved(p)["draft"]["open"], "skill_1")
	s.press(s.row("entry_2"))
	s.choose("KindChoice", "encounter")
	s.send()
	_saves_once(p, "Begin", s.send)
	p.check_shown("after Begin")

	p.screen.saves.look_at = Callable()
	return p.finish()


func test_continue_saves_nothing() -> String:
	var problem := ""
	for id: String in ["name", "entry_2", "review"]:
		var disk := Start.creation_saved_at(id)
		var p := Start.start(disk, RITUAL, Continue.Watching.new(disk.path, SaveCheck.fits))
		_saves_nothing(p, "Continue at " + id, p.press.bind("ContinueButton"))
		p.eq("open", p.screen.creation.draft()["open"], id)
		p.eq("game", p.screen.game, null)
		_saves_once(p, "the next action", func() -> void:
			if id == "name":
				answer_as_ines(making(p))
			else:
				p.press("BackButton"))
		p.screen.saves.look_at = Callable()
		problem += p.finish()
	return problem


# --- The screens ---


## 16.1. The third screen, and both questions of the start screen, are in between.
func test_exactly_one_screen_is_in_the_tree() -> String:
	var folder := pack_with_free_entries()
	var disk := Start.game_saved()
	var saves := Start.Refusing.new(disk.path, SaveCheck.fits)
	saves.refuses_renaming = true
	var p := Start.start(disk, folder, saves)
	p.eq("start screen", screens(p), ["StartScreen"])
	p.press("NewWizardButton")
	p.eq("question", screens(p), ["StartScreen"])
	p.press("PutAsideButton")
	p.eq("not put aside", screens(p), ["StartScreen"])
	p.press("GoBackButton")
	saves.refuses_renaming = false
	p.press("NewWizardButton")
	p.press("PutAsideButton")
	var s := making(p)
	s.send()
	p.eq("after a refusal", screens(p), ["CreationScreen"])
	while s.open() != "review" and p.problems.is_empty():
		p.eq("at " + s.open(), screens(p), ["CreationScreen"])
		answer_as_ines(s)
	p.eq("at the look over", screens(p), ["CreationScreen"])
	var bar := p.node("TopBar")
	s.send()
	p.eq("in play", screens(p), ["RecordSheet"])
	p.eq("the same TopBar", p.node("TopBar"), bar)
	Start.play(p, 12)
	p.eq("over", p.screen.game.state(), "game_over")
	p.eq("at the end", screens(p), ["RecordSheet"])
	p.press("StartOverButton")
	p.eq("start screen again", screens(p), ["StartScreen"])
	p.eq("no TopBar", p.node("TopBar"), null)
	p.eq("game and creation", [p.screen.game, p.screen.creation], [null, null])
	# And from there to another wizard, with nothing left of the first.
	p.press("NewWizardButton")
	p.press("PutAsideButton")
	p.eq("another creation", screens(p), ["CreationScreen"])
	p.eq("it is empty", p.screen.creation.draft(), {"open": "name", "answers": {}})
	return p.finish()


func test_a_game_shown_by_a_caller_takes_the_place_of_a_creation() -> String:
	var p := start()
	var pack: Dictionary = PackLoader.new().load_pack(RITUAL)["pack"]
	p.screen.show_game(Start.Game.new(pack, p.rng, {}, [], SavedGame.new_limits()), pack)
	p.check_shown("in the game")
	p.eq("screens", screens(p), ["RecordSheet"])
	p.eq("creation", p.screen.creation, null)
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
