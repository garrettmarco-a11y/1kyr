extends RefCounted
## Keys and clicks on the way through creation in the main scene (hub/specs/
## play-screen.md, sections 11 and 18.8). The creation screen by itself is in
## test_creation_screen_keys.gd.

const Shared := preload("res://tests/test_play_screen.gd")
const Start := preload("res://tests/test_start_screen.gd")
const Keys := preload("res://tests/test_play_screen_keys.gd")
const Creating := preload("res://tests/test_play_screen_creation.gd")
const Data := preload("res://tests/test_creation_data.gd")

var _script_errors := Shared.Errors.new()
var _keys := Keys.new()


## Holds a key on a button. Space types a letter where it can.
func _hold(p: Shared.Play, button: String, code: Key) -> void:
	var letter := {"unicode": 32} if code == KEY_SPACE else {}
	if p.node(button) == null:
		p.problems.append("there is no " + button)
		return
	p.node(button).grab_focus()
	p.key_down(code, letter)
	for i in 8:
		p.key_down(code, letter.merged({"echo": true}))
	p.key_up(code)


## The question is as it opened: nothing sent, typed or chosen.
func _is_untouched(p: Shared.Play, id: String, form: Dictionary, when: String) -> void:
	var s := Creating.making(p)
	p.eq("open " + when, s.open(), id)
	p.eq("form " + when, s.held(), form)
	p.eq("error line " + when, s.text("ErrorLine"), "")


func test_holding_a_key_on_the_way_into_creation() -> String:
	var problem := ""
	for code: Key in [KEY_ENTER, KEY_SPACE]:
		var p := Start.start()
		_hold(p, "NewWizardButton", code)
		_is_untouched(p, "name", {"NameBox": ""}, "after NewWizardButton")
		problem += p.finish()

		p = Start.start(Start.game_saved())
		p.press("NewWizardButton")
		_hold(p, "PutAsideButton", code)
		_is_untouched(p, "name", {"NameBox": ""}, "after PutAsideButton")
		problem += p.finish()

		# In the writing box Enter and Space would type, and on a choice they would choose.
		for row: Array in [["name", {"NameBox": ""}], ["concept", {"WritingBox": ""}],
				["linked", {"KindChoice": []}],
				["entry_2", {"NameBox": "", "WritingBox": "", "KindChoice": []}], ["review", {}]]:
			var disk := Start.creation_saved_at(row[0])
			var files := disk.files()
			p = Start.start(disk)
			_hold(p, "ContinueButton", code)
			_is_untouched(p, row[0], row[1], "after ContinueButton")
			p.eq("files", disk.files(), files)
			problem += p.finish()
	return problem


func test_holding_a_key_on_begin_does_not_roll() -> String:
	var problem := ""
	for code: Key in [KEY_ENTER, KEY_SPACE]:
		var p := Creating.at("review")
		_hold(p, "SendButton", code)
		p.check_shown("after Begin")
		p.eq("not rolled", [p.screen.game.state(), p.screen._roll], ["ready_to_roll", {}])
		p.eq("focus", p.focus(), p.node("RollButton"))
		# A press of its own does.
		p.key(KEY_ENTER)
		p.eq("rolled", p.screen._roll.is_empty(), false)
		problem += p.finish()
	return problem


## Also from the areas, and also if Esc led back somewhere on the screen before.
func test_esc_does_nothing_in_creation() -> String:
	var problem := ""
	for id: String in ["name", "entry_2", "review"]:
		var p := Start.start(Start.creation_saved_at(id))
		p.press("NewWizardButton")
		p.key(KEY_ESCAPE)
		p.press("ContinueButton")
		var s := Creating.making(p)
		if id != "review":
			s.type("NameBox", "Hal")
		var files := p.disk.files()
		for part: String in ["NameBox", "WritingBox", "SendButton", "BackButton", "QuestionArea",
				"TraitArea", "AnswerList"]:
			if p.node(part) == null:
				continue
			p.node(part).grab_focus()
			var before := p.everything()
			p.key(KEY_ESCAPE)
			p.eq("the screen after Esc in %s at %s" % [part, id], p.everything(), before)
			p.eq("the focus after Esc at " + id, p.focus(), p.node(part))
		p.eq("files after Esc at " + id, p.disk.files(), files)
		p.eq("screens after Esc at " + id, Creating.screens(p), ["CreationScreen"])
		problem += p.finish()
	return problem


func test_the_focus_is_outlined_after_a_click() -> String:
	var p := Creating.at("resource_2")
	await _keys._resize(p)
	# NameBox has the focus already.
	for part: String in ["NameBox", "StationaryBox", "QuestionArea", "SendButton"]:
		_keys._click(p.node(part))
		await p.frame()
		p.eq("focus on " + part, p.focus(), p.node(part))
		_keys._outlined(p)
	p.eq("the click was refused", Start.text_of(p, "ErrorLine"), "Not accepted: Give it a name first.")
	var s := Creating.making(p)
	_keys._click(s.radio("TypeChoice", "magical"))
	await p.frame()
	p.eq("focus on a radio button", p.focus(), s.radio("TypeChoice", "magical"))
	_keys._outlined(p)
	_keys._click(p.node("BackButton"))
	await p.frame()
	await p.frame()
	p.eq("after Back", [s.open(), p.focus()], ["resource_1", p.node("NameBox")])
	_keys._outlined(p)
	_keys._click(s.row("name"))
	await p.frame()
	await p.frame()
	p.eq("after a row", [s.open(), p.focus()], ["name", p.node("NameBox")])
	_keys._outlined(p)
	return p.finish()


## The start screen's button and "Begin", with the mouse.
func test_clicks_lead_into_creation_and_out_of_it() -> String:
	var p := Start.start()
	await _keys._resize(p)
	_keys._click(p.node("NewWizardButton"))
	await p.frame()
	p.eq("the first question", p.focus(), p.node("NameBox"))
	_keys._outlined(p)
	var problem := p.finish()
	p = Creating.at("review")
	await _keys._resize(p)
	_keys._click(p.node("SendButton"))
	await p.frame()
	p.check_shown("after Begin")
	p.eq("not rolled", p.screen.game.state(), "ready_to_roll")
	p.eq("focus", p.focus(), p.node("RollButton"))
	_keys._outlined(p)
	return problem + p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	_keys._script_errors.finish()
	return _script_errors.finish()
