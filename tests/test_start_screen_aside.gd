extends RefCounted
## An old game that cannot be put aside: AsideFailed and "Start without saving". Case
## numbers are those of hub/specs/play-screen.md, section 13.2; numbers in brackets those
## of save-and-resume.md, section 12.
## With a new wizard it is in test_start_screen_new_wizard.gd.

const Shared := preload("res://tests/test_play_screen.gd")
const Start := preload("res://tests/test_start_screen.gd")

var _script_errors := Shared.Errors.new()


# --- Helpers ---


## The start screen on a saved game that nobody can rename, or read either.
static func start_refusing(reading_too: bool = false) -> Shared.Play:
	var disk := Start.game_saved()
	var saves := Start.Refusing.new(disk.path, SaveCheck.fits)
	saves.refuses_renaming = true
	saves.refuses_reading = reading_too
	return Start.start(disk, Shared.RITUAL, saves)


## The next action of play, whatever it is.
static func act(p: Shared.Play) -> void:
	if p.screen.game.state() == "ready_to_roll":
		p.press("RollButton")
	else:
		p.answer_any()


## The old file is put aside with these bytes, and the new game is saved and can be
## continued.
func _check_saved(p: Shared.Play, old: PackedByteArray) -> String:
	p.eq("error", p.screen.save_error, "")
	p.eq("files", p.disk.files().keys(), ["game.sav", "old-game-1.sav"])
	p.eq("old file", p.disk.files().get("old-game-1.sav"), old)
	# The next save does not put the new game aside.
	act(p)
	p.eq("error of the next save", p.screen.save_error, "")
	p.eq("files after the next save", p.disk.files().keys(), ["game.sav", "old-game-1.sav"])
	var record: Dictionary = p.screen.game.record()
	p = p.reopen()
	p.press("ContinueButton")
	p.eq("continued", p.screen.game.record(), record)
	p.check_shown("after coming back")
	return p.finish()


# --- The message ---


func test_case_50_the_old_game_cannot_be_put_aside() -> String:
	var p := start_refusing()
	var files := p.disk.files()
	var before := p.everything()
	for back: Callable in [p.press.bind("GoBackButton"), p.key.bind(KEY_ESCAPE)]:
		p.press("ReadyMadeButton")
		p.press("PutAsideButton")
		p.eq("only the message", Start.shown(p), ["AsideFailed"])
		p.eq("names", p.node("AsideFailed").get_children().map(
				func(child: Node) -> String: return child.name),
				["QuestionTitle", "QuestionText", "GoBackButton", "StartUnsavedButton"])
		p.eq("texts", p.lines("AsideFailed"), ["The old game could not be put aside.",
				"Another program may be using the file. If you start another game now, it is not"
				+ " saved until the old file can be moved.",
				"Go back", "Start without saving"])
		p.eq("focus", p.focus(), p.node("GoBackButton"))
		p.eq("files with the message", p.disk.files(), files)
		back.call()
		p.eq("start screen", p.everything(), before)
		p.eq("focus after it", p.focus(), p.node("ContinueButton"))
		p.eq("game", p.screen.game, null)
		p.eq("files", p.disk.files(), files)
	# Once renaming works, the same button puts it aside.
	p.screen.saves.refuses_renaming = false
	p.press("ReadyMadeButton")
	p.press("PutAsideButton")
	p.check_shown("in the new game")
	p.eq("old file", p.disk.files().get("old-game-1.sav"), files["game.sav"])
	return p.finish()


func test_one_key_press_presses_one_button() -> String:
	for code: Key in [KEY_ENTER, KEY_SPACE]:
		var p := start_refusing()
		var files := p.disk.files()
		p.press("ReadyMadeButton")
		p.node("PutAsideButton").grab_focus()
		p.key_down(code)
		for i in 8:
			p.key_down(code, {"echo": true})
		p.eq("held", Start.shown(p), ["AsideFailed"])
		p.key_up(code)
		p.eq("let go", Start.shown(p), ["AsideFailed"])
		p.eq("focus", p.focus(), p.node("GoBackButton"))
		# Nor does "Start without saving" roll.
		p.node("StartUnsavedButton").grab_focus()
		p.key_down(code)
		for i in 8:
			p.key_down(code, {"echo": true})
		p.key_up(code)
		p.eq("not rolled", p.screen.game.state(), "ready_to_roll")
		p.eq("files", p.disk.files(), files)
		var problem := p.finish()
		if problem != "":
			return problem
	return ""


# --- "Start without saving" ---


func test_case_51_start_without_saving() -> String:
	var p := start_refusing()
	var files := p.disk.files()
	p.press("ReadyMadeButton")
	p.press("PutAsideButton")
	p.press("StartUnsavedButton")
	p.check_shown("in the new game")
	p.eq("no start screen", p.node("StartScreen"), null)
	p.eq("focus", p.focus(), p.node("RollButton"))
	p.eq("error at the start", p.screen.save_error, "save_failed")
	p.eq("never saved", p.screen.saves.was_ever_saved(), false)
	p.eq("files at the start", p.disk.files(), files)
	p.press("RollButton")
	p.check_shown("after the roll")
	p.eq("error after the roll", p.screen.save_error, "save_failed")
	p.eq("files after the roll", p.disk.files(), files)
	p.screen.saves.refuses_renaming = false
	act(p)
	return _check_saved(p, files["game.sav"])


## (103 to 105) The file cannot be read when the question is asked.
func test_an_old_file_that_cannot_be_read() -> String:
	var p := start_refusing(true)
	var files := p.disk.files()
	p.eq("no Continue", p.node("ContinueButton"), null)
	p.press("ReadyMadeButton")
	p.eq("question", Start.text_of(p, "QuestionText"),
			"The file that cannot be opened will be put aside.")
	p.press("PutAsideButton")
	p.eq("message", Start.shown(p), ["AsideFailed"])
	p.press("StartUnsavedButton")
	p.check_shown("in the new game")
	p.press("RollButton")
	p.eq("error while it cannot be read", p.screen.save_error, "save_failed")
	p.eq("files while it cannot be read", p.disk.files(), files)
	p.screen.saves.refuses_reading = false
	act(p)
	p.eq("error while it cannot be renamed", p.screen.save_error, "save_failed")
	p.eq("files while it cannot be renamed", p.disk.files(), files)
	p.screen.saves.refuses_renaming = false
	act(p)
	return _check_saved(p, files["game.sav"])


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
