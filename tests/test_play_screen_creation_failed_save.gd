extends RefCounted
## What the player sees when saving fails while a wizard is being made: case 82 of
## hub/specs/play-screen.md, section 13.2, in creation. Every failure is a real one, as
## in test_play_screen_failed_save.gd. A first save that fails is in
## test_start_screen_new_wizard.gd.

const Shared := preload("res://tests/test_play_screen.gd")
const Start := preload("res://tests/test_start_screen.gd")
const Failed := preload("res://tests/test_play_screen_failed_save.gd")
const Creating := preload("res://tests/test_play_screen_creation.gd")
const Data := preload("res://tests/test_creation_data.gd")
const IN_THE_WAY := Failed.IN_THE_WAY

var _script_errors := Shared.Errors.new()


## The line is under TopBar, above both columns and in the window.
func _check_place(p: Shared.Play, columns: Array, when: String) -> void:
	p.screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.screen.size = Vector2(1024, 600)
	await p.frame()
	await p.frame()
	var line := p.node("SaveLine").get_global_rect()
	p.eq("in the window " + when, p.screen.get_global_rect().encloses(line), true)
	p.eq("under TopBar " + when, line.position.y >= p.node("TopBar").get_global_rect().end.y, true)
	for column: String in columns:
		p.eq("above %s %s" % [column, when],
				line.end.y <= p.node(column).get_global_rect().position.y, true)


func test_case_82_at_an_answer_at_back_and_at_begin() -> String:
	var p := Creating.at("entry_3")
	var s := Creating.making(p)
	p.eq("saving works", p.node("SaveLine"), null)
	var file: PackedByteArray = p.disk.files()["game.sav"]
	p.disk.make_folder(IN_THE_WAY)

	Creating.answer_as_ines(s)
	p.eq("the answer stands", s.open(), "entry_4")
	p.eq("the next question is shown", s.text("QuestionHeading"), "Starting entry 4 of 4")
	p.eq("line after an answer", Start.text_of(p, "SaveLine"), Failed.SAVED_BEFORE)
	p.eq("focus", p.focus(), s.node("KindChoice").get_child(0))
	var line := p.node("SaveLine")
	await _check_place(p, ["LeftColumn", "RightColumn"], "in creation")

	s.press(s.node("BackButton"))
	p.eq("Back stands", [s.open(), s.text("QuestionHeading")], ["entry_3", "Starting entry 3 of 4"])
	p.eq("line after Back", Start.text_of(p, "SaveLine"), Failed.SAVED_BEFORE)
	s.retype("NameBox", "")
	s.refused("Not accepted: Name the Project or Relationship first.")
	p.eq("line after a refusal", Start.text_of(p, "SaveLine"), Failed.SAVED_BEFORE)
	s.press(s.row("entry_4"))
	Creating.answer_as_ines(s)
	s.press(s.row("entry_3"))
	Creating.answer_as_ines(s)
	p.eq("the look over", s.open(), "review")
	p.eq("the same node all the time", p.node("SaveLine"), line)
	p.eq("the file is the old one", p.disk.files()["game.sav"], file)

	s.send()
	p.check_shown("after Begin")
	p.eq("Begin stands", p.screen.game.wizard(), Data.WIZARD)
	p.eq("the same node in play", p.node("SaveLine"), line)
	p.eq("line after Begin", Start.text_of(p, "SaveLine"), Failed.SAVED_BEFORE)
	p.eq("error", p.screen.save_error, "save_failed")
	p.eq("SaveNote", p.node("SaveNote"), null)
	p.eq("focus after Begin", p.focus(), p.node("RollButton"))
	p.eq("still the old file", p.disk.files()["game.sav"], file)
	await _check_place(p, ["RollArea", "RecordSheet"], "in play")

	p.disk.remove(IN_THE_WAY)
	p.eq("nothing tries by itself", p.node("SaveLine"), line)
	p.press("RollButton")
	p.eq("it goes with a save that works", p.node("SaveLine"), null)
	p.eq("phase", Creating.saved(p)["phase"], "game")
	var before := p.visible()
	p = p.reopen()
	p.press("ContinueButton")
	p.eq("the save holds all", p.visible(), before)
	return p.finish()


func test_the_line_goes_in_creation_too() -> String:
	var p := Creating.start()
	var s := Creating.making(p)
	p.disk.make_folder(IN_THE_WAY)
	Creating.answer_as_ines(s)
	p.eq("line", Start.text_of(p, "SaveLine"), Failed.SAVED_BEFORE)
	p.disk.remove(IN_THE_WAY)
	Creating.answer_as_ines(s)
	p.eq("no line", p.node("SaveLine"), null)
	p.eq("both answers are in the file", Creating.saved(p)["draft"], p.screen.creation.draft())
	p.disk.make_folder(IN_THE_WAY)
	s.press(s.node("BackButton"))
	p.eq("line again", Start.text_of(p, "SaveLine"), Failed.SAVED_BEFORE)
	# What could not be saved is missing, and "Continue" has no line.
	p = p.reopen()
	p.press("ContinueButton")
	p.has_line("TopBar", "Question 3 of 17")
	p.eq("not after Continue", p.node("SaveLine"), null)
	return p.finish()


## Another window has changed the file. Creation and the game go on without it.
func test_two_scenes_on_one_creation() -> String:
	var a := Creating.at("entry_4")
	var b := Start.start(a.disk)
	b.press("ContinueButton")
	Creating.answer_as_ines(Creating.making(a))
	var files := a.disk.files()
	Creating.answer_as_ines(Creating.making(b))
	b.eq("line", Start.text_of(b, "SaveLine"), Failed.CHANGED)
	Creating.making(b).send()
	b.check_shown("after Begin")
	b.eq("line in play", Start.text_of(b, "SaveLine"), Failed.CHANGED)
	b.eq("the file is A's", b.disk.files(), files)
	return a.finish() + b.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
