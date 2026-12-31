extends RefCounted
## Answers that are refused in a succession, and a key held through the death: cases 101
## and 113 to 115 of hub/specs/play-screen.md, section 13.2. The class Line is explained in
## test_play_screen_succession.gd.

const Screen := preload("res://tests/test_play_screen_succession.gd")
const Shared := Screen.Shared
const Lines := Screen.Lines
const Line := Screen.Line
const DIE := Screen.DIE
const CTRL := {"ctrl_pressed": true}
const NO_NAME := "Give it a name first."
const LONG_NAME := "That name is too long. The limit is 80 characters."
const NO_TEXT := "Write something first."
const LONG_TEXT := "That is too long. The limit is 500 characters."

var _script_errors := Shared.Errors.new()


# --- Case 101 ---


## Holds a key on what has the focus: one press and eight repeats. Then the press must have
## led to the death and nothing more, and the next new press sends the empty form. Space
## types a letter where it can, so its repeats would fill NameBox.
func _hold(p: Line, code: Key) -> String:
	var more := {"unicode": 32} if code == KEY_SPACE else {}
	p.eq("alive before", p.node("SuccessionArea"), null)
	p.key_down(code, more)
	var data: Dictionary = p.screen.game.to_data()
	var file := p.save_file()
	p.check_shown("after the press")
	for i: int in 8:
		p.key_down(code, more.merged({"echo": true}))
	p.check_shown("after the holding")
	p.eq("StepLine", p.text("StepLine"), Screen.STEPS[2])
	p.eq("first question", p.text("QuestionHeading"), "Name your new Skill: 1 of 3")
	p.eq("NameBox and ErrorLine", [p.text("NameBox"), p.text("ErrorLine")], ["", ""])
	p.eq("chosen", p.node("TypeChoice").get_children().any(
			func(button: Button) -> bool: return button.button_pressed), false)
	p.eq("the rules got no answer", [p.screen.game.to_data() == data, p.save_file() == file], [true, true])
	p.key_up(code)
	p.eq("letting go does nothing", p.text("ErrorLine"), "")
	p.key(KEY_ENTER)
	p.eq("a new press sends", p.text("ErrorLine"), "Not accepted: " + NO_NAME)
	return p.finish()


func test_case_101_holding_a_key_on_roll() -> String:
	var problems := ""
	for code: Key in [KEY_ENTER, KEY_SPACE]:
		problems += _hold(Screen.opened([[DIE]]), code)
	return problems


func test_case_101_holding_enter_in_a_name_box() -> String:
	var p := Screen.rolled([Shared.WRITE_EXPERIMENT, Shared.CHECK], Lines.bare())
	p.say(Screen.TEXT)
	p.type("NameBox", "A Name")
	return _hold(p, KEY_ENTER)


func test_case_101_holding_a_key_on_an_option() -> String:
	var problems := ""
	for code: Key in [KEY_ENTER, KEY_SPACE]:
		var p := Screen.rolled([Shared.WRITE_EXPERIMENT, Shared.CHECK], Lines.bare())
		p.say(Screen.TEXT)
		p.options()[0].grab_focus()
		problems += _hold(p, code)
	return problems


## By the rules a sentence always waits for its place, so no Ctrl+Enter leads straight to
## a death. Held before the death and in the succession, it answers only its own question.
func test_case_101_holding_ctrl_enter_in_the_writing_box() -> String:
	var p := Screen.rolled([Shared.WRITE_EXPERIMENT, Shared.CHECK], Lines.bare())
	for when: String in ["before the death", "in the succession"]:
		if when == "in the succession":
			p.pick("prove_it_was_real")
			p.succeed("write_entry", 2)
		p.type("WritingBox", "A bell.")
		p.key_down(KEY_ENTER, CTRL)
		var data: Dictionary = p.screen.game.to_data()
		p.eq("the next question " + when, p.asked()["kind"], "place_entry")
		for i: int in 8:
			p.key_down(KEY_ENTER, CTRL.merged({"echo": true}))
		p.check_shown("after the holding " + when)
		p.eq("the rules got no answer " + when, p.screen.game.to_data(), data)
		p.eq("ErrorLine " + when, p.text("ErrorLine"), "")
		p.key_up(KEY_ENTER)
	return p.finish()


# --- Refused answers ---


## What is typed, chosen and in focus.
func _form(p: Line) -> Array:
	var typed := []
	for box: String in ["NameBox", "WritingBox"]:
		typed.append(p.text(box))
	var radios: Array = [] if p.node("TypeChoice") == null else p.node("TypeChoice").get_children()
	return typed + [radios.map(func(button: Button) -> bool: return button.button_pressed), p.focus()]


## send presses something with the form filled in. The answer must be refused, and nothing
## else may change.
func _refused(p: Line, what: String, line: String, send: Callable) -> void:
	var question := [p.asked(), p.text("QuestionHeading"), p.lines("QuestionNotes"), p.happened(),
			p.shown_answers()]
	var standing := p.standing()
	var data: Dictionary = p.screen.game.to_data()
	var file := p.save_file()
	var generator := p.rng.state
	var form := send.call() as Array
	p.eq("ErrorLine, " + what, p.text("ErrorLine"), "Not accepted: " + line)
	p.eq("question, " + what, [p.asked(), p.text("QuestionHeading"), p.lines("QuestionNotes"),
			p.happened(), p.shown_answers()], question)
	p.eq("SuccessionArea, " + what, p.standing(), standing)
	p.eq("the form and the focus, " + what, _form(p), form)
	p.eq("the state of the rules, " + what, p.screen.game.to_data(), data)
	p.eq("the save file, " + what, p.save_file() == file, true)
	p.eq("the generator, " + what, p.rng.state, generator)


## Presses SendButton, and returns the form as it was just before.
func _press_send(p: Line) -> Array:
	p.node("SendButton").grab_focus()
	var form := _form(p)
	p.key(KEY_ENTER)
	return form


func _ctrl_enter(p: Line) -> Array:
	p.node("WritingBox").grab_focus()
	var form := _form(p)
	p.key(KEY_ENTER, CTRL)
	return form


func _start() -> Line:
	return Screen.rolled([DIE], Lines.wizard({"ra": 1, "pa": 1}))


func test_case_113_a_skill() -> String:
	var p := _start()
	_refused(p, "nothing", NO_NAME, _press_send.bind(p))
	p.retype("NameBox", "   ")
	_refused(p, "three spaces", NO_NAME, _press_send.bind(p))
	p.retype("NameBox", "A Name")
	_refused(p, "no type", "Choose Mundane or Magical.", _press_send.bind(p))
	p.retype("NameBox", "n".repeat(81))
	p.choose("TypeChoice", "Magical")
	_refused(p, "81 letters", LONG_NAME, _press_send.bind(p))
	p.eq("all 81 are there", p.text("NameBox").length(), 81)
	p.retype("NameBox", "n".repeat(80))
	p.press("SendButton")
	p.check_shown("80 letters are accepted")
	p.eq("next", p.text("QuestionHeading"), "Name your new Skill: 2 of 3")
	return p.finish()


func test_case_114_every_sentence() -> String:
	var p := _start()
	for question: Array in [["write_entry", 1], ["write_entry", 2], ["experiment", 1]]:
		if question[0] == "experiment":
			p.succeed("keep_project")
			p.say("pa")
		else:
			p.succeed(question[0], question[1])
		var which := ", " + p.text("QuestionHeading") as String
		_refused(p, "nothing" + which, NO_TEXT, _press_send.bind(p))
		p.type("WritingBox", "   ")
		_refused(p, "three spaces" + which, NO_TEXT, _press_send.bind(p))
		p.node("WritingBox").text = "t".repeat(501)
		_refused(p, "501 letters" + which, LONG_TEXT, _press_send.bind(p))
		p.node("ErrorLine").text = ""
		_refused(p, "501 letters, Ctrl+Enter" + which, LONG_TEXT, _ctrl_enter.bind(p))
		p.eq("all 501 are there" + which, p.text("WritingBox").length(), 501)
		p.node("WritingBox").text = ""
		p.say(Screen.TEXT)
	return p.finish()


func test_case_115_every_place() -> String:
	var p := _start()
	for number: int in [1, 2, 3]:
		if number < 3:
			p.succeed("place_entry", number)
		else:
			p.succeed("keep_project")
			p.say_all(["pa", Screen.TEXT])
		var which := ", place %d" % number
		_refused(p, "nothing" + which, NO_NAME, _press_send.bind(p))
		p.type("NameBox", "n".repeat(81))
		_refused(p, "81 letters" + which, LONG_NAME, _press_send.bind(p))
		p.eq("all 81 are there" + which, p.text("NameBox").length(), 81)
		p.node("NameBox").text = ""
		p.say({"name": "n".repeat(80)})
	p.eq("it is over", p.happened().back(), Screen.OVER)
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
