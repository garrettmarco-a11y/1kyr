extends RefCounted
## NewWizardButton of the start screen, up to the first question. Case numbers are those
## of hub/specs/play-screen.md, section 13.2. A changed file is found by this button in
## test_start_screen_aside_changed.gd too, with every other button.

const Shared := preload("res://tests/test_play_screen.gd")
const Start := preload("res://tests/test_start_screen.gd")
const Creating := preload("res://tests/test_play_screen_creation.gd")
const NEVER_SAVED := "The game could not be saved. You can go on playing, and it tries again after your next answer or roll. If you close it now, this game is lost."

var _script_errors := Shared.Errors.new()


## The first question as in case 56, and nothing of the start screen.
func _is_first_question(p: Shared.Play, when: String) -> void:
	p.eq("screen " + when, Creating.screens(p), ["CreationScreen"])
	Creating.Creator.check_new_question(Creating.making(p), "name")
	p.has_line("TopBar", "Question 1 of 17")
	p.eq("game " + when, p.screen.game, null)
	p.eq("creation " + when, p.screen.creation != null, true)


func test_an_empty_folder_asks_nothing() -> String:
	var p := Start.start()
	p.press("NewWizardButton")
	_is_first_question(p, "after the button")
	p.eq("files", p.disk.files().keys(), ["game.sav"])
	var saved := Creating.saved(p)
	p.eq("phase", saved["phase"], "creation")
	p.eq("draft", saved["draft"], {"open": "name", "answers": {}})
	p.eq("game and wizard", [saved["game"], saved["wizard"]], [null, null])
	p.eq("screen", saved["screen"], {"reread_entries": false})
	p.eq("limits", saved["limits"], SavedGame.new_limits())
	p.eq("pack", saved["pack"], PackLoader.new().load_pack(Shared.RITUAL)["pack"])
	p.eq("no line", p.node("SaveLine"), null)
	return p.finish()


func test_case_49_another_game_is_put_aside() -> String:
	var finished := Shared.Play.new(Shared.one_prompt([[Shared.WRITE_ENCOUNTER]], {}, 1))
	finished.press("RollButton")
	finished.answer_all()
	var finished_disk := finished.disk
	var problem := finished.finish()
	for row: Array in [
		[Start.creation_saved_at("character_3"), "The wizard you are making will be put aside,"
				+ " and you can no longer go on with it from here."],
		[Start.game_saved(), "Your game will be put aside, and you can no longer go on with it"
				+ " from here."],
		[finished_disk, "Your finished game will be put aside, and you can no longer read it"
				+ " from here."],
	]:
		var p := Start.start(row[0])
		var old: PackedByteArray = p.disk.files()["game.sav"]
		p.press("NewWizardButton")
		p.eq("question", Start.text_of(p, "QuestionText"), row[1])
		p.eq("focus", p.focus(), p.node("GoBackButton"))
		p.eq("nothing yet", [p.disk.files(), p.screen.creation], [{"game.sav": old}, null])
		p.press("PutAsideButton")
		_is_first_question(p, "after the question")
		p.eq("old game", p.disk.files().get("old-game-1.sav"), old)
		p.eq("new one", Creating.saved(p)["draft"], {"open": "name", "answers": {}})
		problem += p.finish()
	return problem


## The button pressed last decides, also after the first of them was gone back from.
func test_going_back_and_choosing_the_other() -> String:
	var problem := ""
	for back: String in ["GoBackButton", "Esc", "after the refused rename"]:
		for last: String in ["NewWizardButton", "ReadyMadeButton"]:
			var disk := Start.game_saved()
			var saves := Start.Refusing.new(disk.path, SaveCheck.fits)
			var p := Start.start(disk, Shared.RITUAL, saves)
			p.press("ReadyMadeButton" if last == "NewWizardButton" else "NewWizardButton")
			if back == "Esc":
				p.key(KEY_ESCAPE)
			else:
				if back != "GoBackButton":
					saves.refuses_renaming = true
					p.press("PutAsideButton")
					p.eq("refused", Start.shown(p), ["AsideFailed"])
				p.press("GoBackButton")
			p.eq("back", Creating.screens(p), ["StartScreen"])
			saves.refuses_renaming = false
			p.press(last)
			p.press("PutAsideButton")
			if last == "NewWizardButton":
				_is_first_question(p, "after " + back)
			else:
				p.check_shown("after " + back)
				p.eq("creation", p.screen.creation, null)
			p.eq("phase", Creating.saved(p)["phase"],
					"creation" if last == "NewWizardButton" else "game")
			problem += p.finish()
	return problem


## Row 13 of 16.2.
func test_a_changed_file_starts_nothing() -> String:
	var a := Start.start()
	var b := Start.start(a.disk)
	a.press("NewWizardButton")
	var files := a.disk.files()
	b.press("NewWizardButton")
	b.eq("in B", Start.shown(b), ["StartHeading", "ChangedLine", "ContinueButton", "ContinueLine",
			"NewWizardButton", "ReadyMadeButton"])
	b.eq("line", Start.text_of(b, "ContinueLine"), "A wizard you are making. Question 1 of 17.")
	b.eq("focus", b.focus(), b.node("ContinueButton"))
	b.eq("creation", b.screen.creation, null)
	b.eq("files", b.disk.files(), files)
	return a.finish() + b.finish()


## Case 51 with a wizard to be made.
func test_start_without_saving() -> String:
	var disk := Start.game_saved()
	var old := disk.files()
	var saves := Start.Refusing.new(disk.path, SaveCheck.fits)
	saves.refuses_renaming = true
	var p := Start.start(disk, Shared.RITUAL, saves)
	p.press("NewWizardButton")
	p.press("PutAsideButton")
	p.eq("message", Start.shown(p), ["AsideFailed"])
	p.press("StartUnsavedButton")
	_is_first_question(p, "without saving")
	p.eq("line", Start.text_of(p, "SaveLine"), NEVER_SAVED)
	p.eq("files", disk.files(), old)
	var s := Creating.making(p)
	s.fill({"name": "Ines"})
	s.send()
	p.eq("line after an answer", Start.text_of(p, "SaveLine"), NEVER_SAVED)
	p.eq("files after an answer", disk.files(), old)
	saves.refuses_renaming = false
	s.fill({"text": "Who she is"})
	s.send()
	p.eq("no line", p.node("SaveLine"), null)
	p.eq("files at the end", disk.files().keys(), ["game.sav", "old-game-1.sav"])
	p.eq("old game", disk.files()["old-game-1.sav"], old["game.sav"])
	p.eq("saved", Creating.saved(p)["draft"], {"open": "character_1", "answers": {
			"name": {"name": "Ines"}, "concept": {"text": "Who she is"}}})
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
