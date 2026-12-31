extends RefCounted
## Case 134 of hub/specs/play-screen.md, section 13.2: every question of a succession in the
## main scene, with key presses only, in the smallest window. The table in 23.5 says what
## each key does. The games are those of test_play_screen_succession_sizes_games.gd.
##
## Every question is answered three times, once with each way that 23.5 gives:
##   Space       on an option or SendButton; the names and texts of 23.9
##   Enter       on an option, in NameBox or on SendButton; the longest names and texts
##   Ctrl+Enter  in WritingBox and NameBox and on an option; the names and texts of 23.9
## In the first two everything else that case 134 names is tried before that.
##
## That a key held through the death answers nothing is case 101, in
## test_play_screen_succession_answers.gd.

const Games := preload("res://tests/test_play_screen_succession_sizes_games.gd")
const Shared := Games.Shared
const Line := Games.Line
const CTRL := {"ctrl_pressed": true}
const SPACE := "Space"
const ENTER := "Enter"
const CTRL_ENTER := "Ctrl+Enter"

var _script_errors := Shared.Errors.new()


# --- What 23.5 says ---


## The controls in the order of Tab, by the kind of question and not by asking the screen.
func _order(p: Line) -> Array:
	var order := []
	match p.asked()["kind"]:
		"create_trait":
			order = [p.node("NameBox")]
			if p.node("TypeChoice") != null:
				order += p.node("TypeChoice").get_children()
			order.append(p.node("SendButton"))
		"write_entry":
			order = [p.node("WritingBox"), p.node("SendButton")]
		"place_entry":
			order = p.options() + [p.node("NameBox"), p.node("SendButton")]
		_:
			order = p.options()
	return order + [p.node("PromptArea"), p.node("RecordSheet")]


func _is_box(control: Control) -> bool:
	return control is LineEdit or control is TextEdit


# --- Looking ---


## Whole in view, or its top if it is taller than the area. The areas themselves always are.
func _in_view(p: Line, control: Control, when: String) -> void:
	var area := p.node("RequestArea")
	if not area.is_ancestor_of(control):
		return
	var seen := control.get_global_rect()
	seen.size.y = minf(seen.size.y, area.size.y)
	p.eq("in view%s: %s in %s" % [when, seen, area.get_global_rect()],
			area.get_global_rect().grow(0.5).encloses(seen), true)


func _filled_in(p: Line) -> Array:
	return _order(p).map(func(control: Control) -> Variant:
		return control.text if _is_box(control) else control is Button and control.button_pressed)


## Everything that a key which does nothing must leave as it is.
func _everything(p: Line) -> Array:
	return [p.screen.game.to_data(), p.save_file(), _filled_in(p), p.visible(), p.focus()]


func _press(p: Line, code: Key, more: Dictionary = {}) -> void:
	p.key(code, more)
	await Games.settled(p)


func _type(p: Line, text: String) -> void:
	for letter: String in text:
		if letter == " ":
			p.key(KEY_SPACE, {"unicode": letter.unicode_at(0)})
		else:
			p.key(KEY_NONE, {"unicode": letter.unicode_at(0)})


## Tab until this control has the focus.
func _tab_to(p: Line, wanted: Control) -> void:
	if p.focus() == wanted:
		return
	for i: int in _order(p).size():
		p.key(KEY_TAB)
		if p.focus() == wanted:
			break
	p.eq("Tab reaches %s" % wanted, p.focus(), wanted)
	await Games.settled(p)


# --- The parts of case 134 ---


func _tab_round(p: Line, when: String) -> void:
	var order := _order(p)
	p.eq("focus on opening" + when, p.focus(), order[0])
	for i: int in order.size():
		await _press(p, KEY_TAB)
		p.eq("Tab %d%s" % [i + 1, when], p.focus(), order[(i + 1) % order.size()])
		_in_view(p, p.focus(), " after Tab %d%s" % [i + 1, when])
	for i: int in order.size():
		await _press(p, KEY_TAB, {"shift_pressed": true})
		p.eq("Shift+Tab %d%s" % [i + 1, when], p.focus(), order[-1 - i])
		_in_view(p, p.focus(), " after Shift+Tab %d%s" % [i + 1, when])


## Between the options and between the radio buttons, with a press too many at both ends.
## From any other control the arrows lead nowhere.
func _arrows(p: Line, when: String) -> void:
	var groups := [p.options()]
	if p.node("TypeChoice") != null:
		groups.append(p.node("TypeChoice").get_children())
	var in_groups := []
	for group: Array in groups:
		in_groups += group
		if group.is_empty():
			continue
		await _tab_to(p, group[0])
		for down: bool in [true, false]:
			for i: int in group.size():
				await _press(p, KEY_DOWN if down else KEY_UP)
				var at := mini(i + 1, group.size() - 1) if down else maxi(group.size() - 2 - i, 0)
				p.eq("%s %d%s" % ["Down" if down else "Up", i + 1, when], p.focus(), group[at])
				_in_view(p, p.focus(), " after an arrow" + when)
	for control: Control in _order(p):
		if control in in_groups:
			continue
		await _tab_to(p, control)
		for code: Key in [KEY_UP, KEY_DOWN]:
			p.key(code)
			p.eq("an arrow leaves the focus on %s%s" % [control.name, when], p.focus(), control)
		if control is ScrollContainer:
			# Both are at their tops, and the sheet is always taller than its area.
			var bar: VScrollBar = control.get_v_scroll_bar()
			p.eq("Down scrolls %s%s" % [control.name, when], control.scroll_vertical,
					mini(UiParts.SCROLL_STEP, maxi(int(bar.max_value - bar.page), 0)))
			p.key(KEY_UP)
			p.eq("Up scrolls %s back%s" % [control.name, when], control.scroll_vertical, 0)
	await _tab_to(p, _order(p)[0])


## Types and chooses something by keys, and tries what Enter and Space do there. Nothing of
## it may reach the rules.
func _fill_in_by_keys(p: Line, when: String) -> void:
	var data: Dictionary = p.screen.game.to_data()
	var choice := p.node("TypeChoice")
	if choice != null:
		for i: int in 2:
			await _tab_to(p, choice.get_child(i))
			await _press(p, KEY_ENTER if i == 0 else KEY_SPACE)
			p.eq("chosen with %s%s" % ["Enter" if i == 0 else "Space", when],
					choice.get_children().map(func(button: Button) -> bool: return button.button_pressed),
					[i == 0, i == 1])
			p.eq("the focus stays on the radio button" + when, p.focus(), choice.get_child(i))
	for box: Control in _order(p).filter(_is_box):
		await _tab_to(p, box)
		_type(p, "A b")
		p.eq("Space types a space" + when, box.text, "A b")
		if box is TextEdit:
			await _press(p, KEY_ENTER)
			_type(p, "c")
			p.eq("Enter begins a new line" + when, box.text, "A b\nc")
	p.eq("nothing was answered" + when, p.screen.game.to_data() == data, true)


## An empty form is sent by SendButton and refused, so nothing is answered yet.
func _refused_by_send_button(p: Line, when: String) -> void:
	var button := p.node("SendButton")
	if button == null:
		return
	var data: Dictionary = p.screen.game.to_data()
	for code: Key in [KEY_ENTER, KEY_SPACE]:
		p.node("ErrorLine").text = ""
		await _tab_to(p, button)
		await _press(p, code)
		p.eq("%s sends the empty form%s" % [OS.get_keycode_string(code), when],
				p.text("ErrorLine").begins_with("Not accepted: "), true)
		p.eq("refused" + when, [p.screen.game.to_data() == data, p.focus() == button], [true, true])
		_in_view(p, p.node("ErrorLine"), " after a refusal" + when)


func _escape(p: Line, when: String) -> void:
	for control: Control in _order(p):
		await _tab_to(p, control)
		var before := _everything(p)
		await _press(p, KEY_ESCAPE)
		p.eq("Esc changes nothing on %s%s" % [control.name, when], _everything(p) == before, true)
		if _is_box(control):
			# The box still listens.
			var text: String = control.text
			_type(p, "d")
			p.eq("typing after Esc" + when, control.text.length(), text.length() + 1)


## Gives this answer, and sees that it is what reached the rules.
func _answer(p: Line, value: Variant, how: String, when: String) -> void:
	var sent := []
	var listen := func(answer: Variant) -> void: sent.append(answer)
	var area: RequestArea = p.node("RequestArea")
	var want: Variant = value
	var data: Dictionary = p.screen.game.to_data()
	var code := KEY_SPACE if how == SPACE else KEY_ENTER
	var more := CTRL if how == CTRL_ENTER else {}
	var kind: String = p.asked()["kind"]
	if value is Dictionary:
		if value.has("type"):
			await _tab_to(p, p.node("TypeChoice").get_child(0 if value["type"] == "mundane" else 1))
			await _press(p, KEY_ENTER)
		await _tab_to(p, p.node("NameBox"))
		await _fill_box(p, value["name"])
		if kind == "place_entry":
			want = {"option": "new"}.merged(value)
		if how == SPACE:
			await _tab_to(p, p.node("SendButton"))
	elif kind == "write_entry":
		await _tab_to(p, p.node("WritingBox"))
		await _fill_box(p, value)
		if how != CTRL_ENTER:
			await _tab_to(p, p.node("SendButton"))
	else:
		await _tab_to(p, p.options()[0])
		for i: int in p.options().find(p.option(value)):
			await _press(p, KEY_DOWN)
		p.eq("the option" + when, p.focus(), p.option(value))
	area.answered.connect(listen)
	p.key(code, more)
	area.answered.disconnect(listen)
	p.eq("%s sent%s" % [how, when], sent, [want])
	p.eq("accepted" + when, p.screen.game.to_data() == data, false)
	p.eq("focus on what opens next" + when, p.focus(), p.first_control())


## Clears the box with the keys and types into it. Only the first letters of a long text are
## typed one by one.
func _fill_box(p: Line, text: String) -> void:
	var box := p.focus()
	p.key(KEY_A, CTRL)
	p.key(KEY_BACKSPACE)
	p.eq("the box is empty", box.text, "")
	if text.length() > 100:
		box.text = text
	else:
		_type(p, text)
	p.eq("typed", box.text, text)


# --- Case 134 ---


func _case_134(style: String, how: String, tries_all: bool, names: Array[String]) -> String:
	var problems := ""
	for name: String in names:
		var of := Games.game(name, style)
		var p: Line = await Games.opened(of, Games.SMALLEST)
		Games.lead(p, of)
		for i: int in of["answers"].size():
			await Games.settled(p)
			var when := ", %s, %s, %s" % [of["asks"][i], style, how]
			p.eq("question" + when, Games.label(p), of["asks"][i])
			if tries_all and p.problems.is_empty():
				await _tab_round(p, when)
				await _arrows(p, when)
				await _refused_by_send_button(p, when)
				await _fill_in_by_keys(p, when)
				await _escape(p, when)
			if not p.problems.is_empty():
				break
			await _answer(p, of["answers"][i], how, when)
		problems += p.finish()
		if problems != "":
			break
	return problems


func test_case_134_with_space() -> String:
	return await _case_134(Games.USUAL, SPACE, true, Games.names_of_games())


## With options that are taller than the area.
func test_case_134_with_enter() -> String:
	return await _case_134(Games.LONG, ENTER, true, Games.names_of_games())


func test_case_134_with_ctrl_enter() -> String:
	return await _case_134(Games.USUAL, CTRL_ENTER, false, Games.names_of_games())


## The row on FixedType in 23.5: the two radio buttons are left out. The pack is that of
## case 102.
func test_case_134_a_skill_whose_type_is_fixed() -> String:
	var p := Games.Screen.rolled([Games.DIE], {}, null, {
		"skills": {"ask": [{"count": 1, "type": "magical"}, {"count": 1}]},
		"encounters": [{"text": "About a bell."}], "experiment": {},
	})
	p.screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.screen.size = Games.SMALLEST
	await Games.settled(p)
	p.eq("FixedType", p.text("FixedType"), "Magical")
	p.eq("controls", _order(p).size(), 4)
	await _tab_round(p, ", FixedType")
	await _arrows(p, ", FixedType")
	await _refused_by_send_button(p, ", FixedType")
	await _fill_in_by_keys(p, ", FixedType")
	await _escape(p, ", FixedType")
	await _answer(p, {"name": "Hum"}, ENTER, ", FixedType")
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
