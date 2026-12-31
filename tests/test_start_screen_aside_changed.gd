extends RefCounted
## A button of the start screen, or of one of its questions, finds that the saved game is
## not the one that was seen: ChangedLine, and nothing else happens. Case numbers are
## those of hub/specs/play-screen.md, section 13.2; numbers in brackets those of
## save-and-resume.md, section 12.

const Shared := preload("res://tests/test_play_screen.gd")
const Start := preload("res://tests/test_start_screen.gd")
const Files := preload("res://tests/test_save_files.gd")

const CHANGED := "The saved game has changed. This is how it is now."

## What the start screen shows below ChangedLine, by the state of the saved game.
const SHOWN := {
	"ready": ["ContinueButton", "ContinueLine", "NewWizardButton", "ReadyMadeButton"],
	"none": ["NewWizardButton", "ReadyMadeButton"],
	"problem": ["SaveProblem", "SavePath", "SaveAdvice", "NewWizardButton", "ReadyMadeButton"],
}
const FIRST := {"ready": "ContinueButton", "none": "NewWizardButton", "problem": "NewWizardButton"}

## Each button that can find a changed file, or Esc, after the buttons that lead to it.
const WAYS := [
	["ContinueButton"],
	["NewWizardButton"],
	["NewWizardButton", "GoBackButton"],
	["NewWizardButton", "PutAsideButton"],
	["NewWizardButton", "PutAsideButton", "StartUnsavedButton"],
	["ReadyMadeButton"],
	["ReadyMadeButton", "GoBackButton"],
	["ReadyMadeButton", "Esc"],
	["ReadyMadeButton", "PutAsideButton"],
	["ReadyMadeButton", "PutAsideButton", "GoBackButton"],
	["ReadyMadeButton", "PutAsideButton", "Esc"],
	["ReadyMadeButton", "PutAsideButton", "StartUnsavedButton"],
]

var _script_errors := Shared.Errors.new()


# --- Helpers ---


static func use(p: Shared.Play, way: String) -> void:
	if way == "Esc":
		p.key(KEY_ESCAPE)
	else:
		p.press(way)


## The start screen as it is now, with the line, and nothing has been done.
func _check_changed(p: Shared.Play, state: String, files: Dictionary, when: String) -> void:
	p.eq("screen " + when, Start.shown(p), ["StartHeading", "ChangedLine"] + SHOWN[state])
	p.eq("line " + when, Start.text_of(p, "ChangedLine"), CHANGED)
	p.eq("focus " + when, p.focus(), p.node(FIRST[state]))
	p.eq("game and creation " + when, [p.screen.game, p.screen.creation], [null, null])
	p.eq("files " + when, p.disk.files(), files)


## Both must go on without problems.
func _finish_both(a: Shared.Play, b: Shared.Play) -> String:
	return a.finish() + b.finish()


# --- Every button ---


func test_every_button_finds_every_change() -> String:
	var saved: PackedByteArray = Start.game_saved().files()["game.sav"]
	var other_game := Shared.Play.new(Shared.RITUAL, 5)
	var other: PackedByteArray = other_game.disk.files()["game.sav"]
	var problem := other_game.finish()
	for way: Array in WAYS:
		for change: String in ["another game", "gone", "damaged", "cannot be read"]:
			var disk := Shared.Folder.new()
			disk.write("game.sav", saved)
			var saves := Start.Refusing.new(disk.path, SaveCheck.fits)
			saves.refuses_renaming = true
			var p := Start.start(disk, Shared.RITUAL, saves)
			for button: String in way.slice(0, -1):
				p.press(button)
			p.eq("no line yet", p.node("ChangedLine"), null)
			# From here on nothing but the change stands in the way of a mistake.
			saves.refuses_renaming = false
			var state := "problem"
			match change:
				"another game":
					disk.write("game.sav", other)
					state = "ready"
				"gone":
					disk.remove("game.sav")
					state = "none"
				"damaged":
					disk.write("game.sav", Files.with_changed_letter(saved))
				"cannot be read":
					saves.refuses_reading = true
			var files := disk.files()
			use(p, way.back())
			_check_changed(p, state, files, "after it")
			p.key(KEY_ESCAPE)
			_check_changed(p, state, files, "after Esc, which does nothing there")
			# The next button finds no change.
			p.press("ReadyMadeButton")
			p.eq("the line is gone", p.node("ChangedLine"), null)
			if state == "none":
				p.check_shown("in the new game")
			else:
				p.eq("asked", Start.shown(p), ["StartQuestion"])
				p.press("GoBackButton")
				p.eq("back", Start.shown(p), ["StartHeading"] + SHOWN[state])
				p.eq("files at the end", disk.files(), files)
			problem += p.finish()
			if problem != "":
				return "%s, %s: %s" % [way, change, problem]
	return problem


func test_the_line_goes_with_continue() -> String:
	var p := Start.start(Start.game_saved())
	var other := Shared.Play.new(Shared.RITUAL, 5)
	p.disk.write("game.sav", other.disk.files()["game.sav"])
	p.press("ContinueButton")
	_check_changed(p, "ready", p.disk.files(), "after the first press")
	p.press("ContinueButton")
	p.eq("the line is gone", p.node("ChangedLine"), null)
	p.eq("the game that is there now", p.screen.game.record(), other.screen.game.record())
	p.check_shown("in the game")
	return _finish_both(p, other)


## Two changes one after the other: the line is there both times.
func test_changed_again() -> String:
	var p := Start.start(Start.game_saved())
	var saved := p.disk.files()
	p.disk.remove("game.sav")
	p.press("ContinueButton")
	_check_changed(p, "none", {}, "when it is gone")
	p.disk.write("game.sav", saved["game.sav"])
	p.press("ReadyMadeButton")
	_check_changed(p, "ready", saved, "when it is back")
	return p.finish()


func test_continue_on_a_creation_that_has_changed() -> String:
	var p := Start.start(Start.creation_saved_at("character_3"))
	p.disk.write("game.sav", Start.creation_saved_at("review").files()["game.sav"])
	var files := p.disk.files()
	p.press("ContinueButton")
	_check_changed(p, "ready", files, "after the change")
	p.press("ContinueButton")
	p.eq("the line is gone", p.node("ChangedLine"), null)
	p.eq("what is there now", Start.text_of(p, "QuestionHeading"), "Your wizard")
	return p.finish()


func test_changed_while_the_pack_has_mistakes() -> String:
	var p := Start.start(Start.game_saved(), Start.broken_ritual())
	p.disk.remove("game.sav")
	p.press("ContinueButton")
	p.eq("screen", Start.shown(p), ["ChangedLine", "PackErrorsHeading", "PackErrors"])
	p.eq("focus", p.focus(), p.node("PackErrors"))
	p.eq("files", p.disk.files(), {})
	return p.finish()


## A file that cannot be read counts as the same while it cannot be read (106).
func test_a_file_that_cannot_be_read() -> String:
	var disk := Start.game_saved()
	var saves := Start.Refusing.new(disk.path, SaveCheck.fits)
	saves.refuses_reading = true
	var p := Start.start(disk, Shared.RITUAL, saves)
	p.press("ReadyMadeButton")
	p.press("GoBackButton")
	p.eq("no line", Start.shown(p), ["StartHeading"] + SHOWN["problem"])
	p.press("ReadyMadeButton")
	saves.refuses_reading = false
	var files := disk.files()
	p.press("PutAsideButton")
	_check_changed(p, "ready", files, "when it can be read again")
	return p.finish()


# --- Two scenes on one folder ---


func test_case_52_both_start_on_an_empty_folder() -> String:
	var a := Start.start()
	var b := Start.start(a.disk)
	a.press("ReadyMadeButton")
	var files := a.disk.files()
	b.press("ReadyMadeButton")
	_check_changed(b, "ready", files, "in B")
	return _finish_both(a, b)


func test_case_53_a_has_played_on() -> String:
	var a := Start.start(Start.game_saved())
	var b := Start.start(a.disk)
	var line := Start.text_of(b, "ContinueLine")
	a.press("ContinueButton")
	a.answer_all()
	var files := a.disk.files()
	b.press("ContinueButton")
	_check_changed(b, "ready", files, "in B")
	b.eq("ContinueLine is new", Start.text_of(b, "ContinueLine") == line, false)
	# Now B has seen the file, and can go on with it.
	b.press("ContinueButton")
	b.eq("the same game", b.everything(), a.everything())
	return _finish_both(a, b)


func test_case_54_a_plays_on_while_b_is_asked() -> String:
	var a := Start.start(Start.game_saved())
	a.press("ContinueButton")
	var b := Start.start(a.disk)
	b.press("ReadyMadeButton")
	b.eq("asked", Start.shown(b), ["StartQuestion"])
	a.answer_any()
	var files := a.disk.files()
	b.press("PutAsideButton")
	_check_changed(b, "ready", files, "in B")
	return _finish_both(a, b)


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
