extends RefCounted
## A whole succession and the next roll with key presses only, in the smallest window: the
## game of hub/specs/play-screen.md, section 23.9, from the roll of turn 7 to that of turn 8.
## It is the whole path of case 134 of section 13.2; each question by itself is in
## test_play_screen_succession_keys.gd. Nothing here gives a control the focus or changes a
## box but a key press.

const Games := preload("res://tests/test_play_screen_succession_sizes_games.gd")
const Screen := Games.Screen
const Shared := Games.Shared
const States := Games.States
const Line := Games.Line
const CTRL := {"ctrl_pressed": true}

var _script_errors := Shared.Errors.new()
var _presses := 0


## Before the press, some of the control with the focus is in view. Sizes and scrolling have
## settled then, but between two letters nothing is waited for.
func _press(p: Line, code: Key, more: Dictionary = {}) -> void:
	if not more.has("unicode"):
		await Games.settled(p)
	_presses += 1
	var control := p.focus()
	if control == null:
		p.problems.append("nothing has the focus before press %d" % _presses)
		return
	var seen := control.get_global_rect().intersection(Rect2(Vector2.ZERO, p.screen.size))
	for area: String in ["RequestArea", "PromptArea", "RecordSheet"]:
		if p.node(area) != control and p.node(area).is_ancestor_of(control):
			seen = seen.intersection(p.node(area).get_global_rect())
	p.eq("%s is in view before press %d, %s: %s" % [control.name, _presses,
			OS.get_keycode_string(code), seen], seen.size.x >= 1.0 and seen.size.y >= 1.0, true)
	p.key(code, more)


func _type(p: Line, text: String) -> void:
	await Games.settled(p)
	for letter: String in text:
		await _press(p, KEY_SPACE if letter == " " else KEY_NONE, {"unicode": letter.unicode_at(0)})


func _write(p: Line, text: String) -> void:
	await _type(p, text)
	await _press(p, KEY_ENTER, CTRL)


## NameBox, "Mundane", "Magical", SendButton.
func _name_skill(p: Line, skill: Dictionary) -> void:
	await _type(p, skill["name"])
	await _press(p, KEY_TAB)
	if skill["type"] == "magical":
		await _press(p, KEY_DOWN)
	await _press(p, KEY_ENTER)
	await _press(p, KEY_TAB)
	if skill["type"] == "mundane":
		await _press(p, KEY_TAB)
	await _press(p, KEY_ENTER)


## past is how many options stand before NameBox.
func _new_place(p: Line, name: String, past: int) -> void:
	for i: int in past:
		await _press(p, KEY_TAB)
	await _type(p, name)
	await _press(p, KEY_ENTER)


func _choose(p: Line, number: int) -> void:
	for i: int in number - 1:
		await _press(p, KEY_DOWN)
	await _press(p, KEY_ENTER)


func test_case_134_a_whole_succession_and_the_next_roll() -> String:
	var p: Line = await Games.opened(Games.game("ten questions", Games.USUAL), Games.SMALLEST)
	await _press(p, KEY_ENTER)
	p.eq("turn 7", p.asked().get("kind"), "write_entry")
	await _write(p, Screen.TURN_7)
	await _choose(p, p.options().find(p.option("project_1")) + 1)

	var answers := Screen.ANSWERS
	for i: int in answers.size():
		p.eq("question %d" % (i + 1), Games.label(p), Games.in_succession(1, Games.TEN)[i])
		if not p.problems.is_empty():
			return p.finish()
		match i:
			0, 1, 2:
				await _name_skill(p, answers[i])
			3, 5, 8:
				await _write(p, answers[i])
			4, 6, 9:
				await _new_place(p, answers[i]["name"], p.options().size())
			7:
				await _choose(p, 2)
		p.check_shown("after question %d" % (i + 1))

	var by_hand := States.section_11()
	p.eq("history", p.screen.game.history(), by_hand.state["history"])
	p.eq("line", p.screen.game.line(), by_hand.state["line"])
	p.eq("it is over", [p.screen.game.state(), p.text("SuccessionArea"), p.focus()],
			["ready_to_roll", null, p.node("RollButton")])
	var roll := p.lines("RollArea")
	await _press(p, KEY_ENTER)
	p.check_shown("after the next roll")
	p.eq("the next roll", [p.lines("RollArea") == roll, p.asked().is_empty()], [false, false])
	await Games.settled(p)
	p.eq("every letter was a press", _presses > 300, true)
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
