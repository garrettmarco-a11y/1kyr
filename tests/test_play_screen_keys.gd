extends RefCounted
## The play screen by keyboard: every row of hub/specs/play-screen.md, section 11,
## with cases 27 and 28 of section 13.2. Also a mouse click.

const Shared := preload("res://tests/test_play_screen.gd")
const GAIN := Shared.GAIN
const CHECK := Shared.CHECK
const WRITE_ENCOUNTER := Shared.WRITE_ENCOUNTER
const SIZE := Vector2(1024, 600)

var _script_errors := Shared.Errors.new()


## Tab must go through these controls in order and end at the first, and
## Shift+Tab the other way.
func _tab_round(p: Shared.Play, controls: Array) -> void:
	controls[0].grab_focus()
	for i: int in controls.size():
		p.eq("Tab %d" % i, p.focus(), controls[i])
		p.key(KEY_TAB)
	p.eq("round again", p.focus(), controls[0])
	for i: int in controls.size():
		p.key(KEY_TAB, {"shift_pressed": true})
		p.eq("Shift+Tab %d" % i, p.focus(), controls[-1 - i])


func test_tab_goes_round_the_whole_screen() -> String:
	var p := Shared.Play.new(Shared.one_prompt(
			[[CHECK, {"kind": "create_character"}, WRITE_ENCOUNTER]]))
	var areas := [p.node("PromptArea"), p.node("RecordSheet")]
	_tab_round(p, [p.node("RollButton"), p.node("AgeButton")] + areas)
	p.press("RollButton")
	_tab_round(p, p.options() + areas)
	p.pick("read_the_room")
	_tab_round(p, [p.node("NameBox")] + p.node("TypeChoice").get_children()
			+ p.node("DispositionChoice").get_children()
			+ [p.node("HeirBox"), p.node("SendButton")] + areas)
	p.answer_any()
	_tab_round(p, [p.node("WritingBox"), p.node("SendButton")] + areas)
	p.answer_any()
	_tab_round(p, p.options() + [p.node("NameBox"), p.node("SendButton")] + areas)
	p.answer_any()
	p.press("RollButton")
	_tab_round(p, [p.node("HistoryList"), p.node("StartOverButton"), p.node("RecordSheet")])
	return p.finish()


func test_up_and_down_between_options() -> String:
	var p := Shared.rolled([CHECK, GAIN])
	var options := p.options()
	for i: int in options.size():
		p.eq("option %d" % i, p.focus(), options[i])
		p.key(KEY_DOWN)
	p.eq("stays at the last", p.focus(), options[-1])
	for i: int in range(options.size() - 1, -1, -1):
		p.eq("option %d" % i, p.focus(), options[i])
		p.key(KEY_UP)
	p.eq("stays at the first", p.focus(), options[0])
	p.key(KEY_DOWN)
	p.key(KEY_SPACE)
	p.has_line("RequestArea", "Work Through the Night is checked.")

	var radios := p.node("TypeChoice").get_children()
	radios[0].grab_focus()
	p.key(KEY_DOWN)
	p.eq("radio", p.focus(), radios[1])
	p.key(KEY_SPACE)
	p.eq("chosen", [radios[0].button_pressed, radios[1].button_pressed], [false, true])
	p.key(KEY_UP)
	p.key(KEY_ENTER)
	p.eq("chosen", [radios[0].button_pressed, radios[1].button_pressed], [true, false])
	return p.finish()


func test_enter_and_space_tick_a_box() -> String:
	var p := Shared.rolled([{"kind": "gain_resource"}])
	var box: CheckBox = p.node("StationaryBox")
	box.grab_focus()
	p.key(KEY_SPACE)
	p.eq("Space", box.button_pressed, true)
	p.key(KEY_ENTER)
	p.eq("Enter", box.button_pressed, false)
	return p.finish()


func test_enter_in_a_name_box() -> String:
	var p := Shared.rolled([GAIN, WRITE_ENCOUNTER])
	p.type("NameBox", "Hum")
	p.key(KEY_ENTER)
	p.eq("refused", p.node("ErrorLine").text, "Not accepted: Choose Mundane or Magical.")
	p.eq("focus stays", p.focus(), p.node("NameBox"))
	p.key(KEY_NONE, {"unicode": "s".unicode_at(0)})
	p.eq("typing goes on", p.node("NameBox").text, "Hums")
	p.choose("TypeChoice", "Magical")
	p.type("NameBox", "")
	p.key(KEY_ENTER)
	p.has_line("RequestArea", "Hums is gained.")
	p.write(Shared.SENTENCE)
	p.type("NameBox", "Elsewhere")
	p.key(KEY_KP_ENTER)
	p.has_line("RequestArea", "Your Encounter is in Elsewhere.")
	return p.finish()


func test_esc_does_nothing_in_a_form() -> String:
	var p := Shared.rolled([GAIN])
	p.type("NameBox", "Hu")
	p.key(KEY_ESCAPE)
	p.key(KEY_NONE, {"unicode": "m".unicode_at(0)})
	p.eq("typing goes on", p.node("NameBox").text, "Hum")
	p.has_line("RequestArea", "Name your new Skill")
	return p.finish()


func test_esc_leaves_the_list_of_the_old() -> String:
	var p := Shared.Play.new()
	var record: Dictionary = p.screen.game.record()
	p.press("AgeButton")
	p.key(KEY_ESCAPE)
	p.eq("focus", p.focus(), p.node("RollButton"))
	p.press("AgeButton")
	p.node("RecordSheet").grab_focus()
	p.key(KEY_ESCAPE)
	p.eq("from the sheet", p.focus(), p.node("RollButton"))
	p.eq("record", p.screen.game.record(), record)
	p.key(KEY_ESCAPE)
	p.check_shown("after one more Esc")
	return p.finish()


func test_case_27_holding_enter() -> String:
	var p := Shared.Play.new()
	p.key_down(KEY_ENTER)
	var request: Dictionary = p.screen.game.request()
	var shown := p.everything()
	for i in 8:
		p.key_down(KEY_ENTER, {"echo": true})
	p.key_up(KEY_ENTER)
	p.has_line("RollArea", "d10: 8   d6: 1")
	p.eq("request", p.screen.game.request(), request)
	p.eq("screen", p.everything(), shown)
	return p.finish()


func test_holding_enter_types_nothing_and_sends_nothing() -> String:
	var p := Shared.rolled([CHECK, WRITE_ENCOUNTER, GAIN, GAIN])
	var hold := func(more: Dictionary) -> void:
		p.key_down(KEY_ENTER, more)
		for i in 8:
			p.key_down(KEY_ENTER, more.merged({"echo": true}))
		p.key_up(KEY_ENTER)
	hold.call({})
	p.eq("no empty lines", p.node("WritingBox").text, "")
	p.type("WritingBox", "One line.")
	hold.call({"ctrl_pressed": true})
	p.has_line("RequestArea", "Which Relationship does this go in?")
	hold.call({})
	p.has_line("RequestArea", "Your Encounter is in Family.")
	p.choose("TypeChoice", "Magical")
	p.type("NameBox", "Hum")
	hold.call({})
	p.eq("second name", [p.node("NameBox").text, p.node("ErrorLine").text], ["", ""])
	p.eq("step", p.statuses(), ["Done", "Done", "Done", "Now"])
	return p.finish()


func test_case_28_the_writing_box() -> String:
	var p := Shared.rolled([WRITE_ENCOUNTER])
	p.type("WritingBox", "One line,\nanother.")
	p.key(KEY_TAB)
	p.eq("text", p.node("WritingBox").text, "One line,\nanother.")
	p.eq("focus", p.focus(), p.node("SendButton"))
	p.node("WritingBox").grab_focus()
	p.key(KEY_ENTER, {"ctrl_pressed": true})
	p.eq("accepted", p.screen.game.history()[0]["text"], "One line,\nanother.")
	return p.finish()


# --- Scrolling ---


## Every key on an area that has the focus. Its content must be taller than it.
func _scrolls(p: Shared.Play, area: ScrollContainer) -> void:
	area.grab_focus()
	var bar := area.get_v_scroll_bar()
	var bottom := int(bar.max_value - bar.page)
	p.eq("%s has more than it shows" % area.name, bottom > 0, true)
	p.key(KEY_HOME)
	p.eq("Home", area.scroll_vertical, 0)
	p.key(KEY_UP)
	p.eq("Up at the top", [area.scroll_vertical, p.focus()], [0, area])
	p.key(KEY_DOWN)
	var one := area.scroll_vertical
	p.eq("Down", one > 0, true)
	p.key(KEY_UP)
	p.eq("Up", area.scroll_vertical, 0)
	p.key(KEY_PAGEDOWN)
	p.eq("Page Down", area.scroll_vertical >= mini(one, bottom), true)
	p.key(KEY_PAGEUP)
	p.eq("Page Up", area.scroll_vertical, 0)
	p.key(KEY_END)
	p.eq("End", area.scroll_vertical, bottom)
	p.key(KEY_DOWN)
	p.eq("Down at the bottom", [area.scroll_vertical, p.focus()], [bottom, area])


func _resize(p: Shared.Play) -> void:
	p.screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.screen.size = SIZE
	await p.frame()
	await p.frame()


func test_keys_scroll_the_area_with_the_focus() -> String:
	var steps := []
	for i in 12:
		steps.append(WRITE_ENCOUNTER)
	var p := Shared.Play.new(Shared.one_prompt([steps], {}, 1))
	await _resize(p)
	p.press("RollButton")
	await p.frame()
	_scrolls(p, p.node("PromptArea"))
	_scrolls(p, p.node("RecordSheet"))
	while p.screen.game.state() == "answering" and p.problems.is_empty():
		p.answer_any()
	await p.frame()
	_scrolls(p, p.node("HistoryList"))
	return p.finish()


func test_a_new_request_scrolls_the_left_column_only() -> String:
	var steps := []
	for i in 12:
		steps.append(CHECK if i % 2 == 0 else {"kind": "uncheck", "traits": ["skill"]})
	var p := Shared.Play.new(Shared.one_prompt([steps]))
	await _resize(p)
	p.press("RollButton")
	await p.frame()
	await p.frame()
	var prompt: ScrollContainer = p.node("PromptArea")
	var sheet: ScrollContainer = p.node("RecordSheet")
	sheet.scroll_vertical = 77
	for i in 12:
		var now := p.node("Step%d" % (i + 1)).get_global_rect()
		p.eq("step %d is Now" % (i + 1), p.statuses()[i], "Now")
		p.eq("step %d is in view" % (i + 1), prompt.get_global_rect().encloses(now), true)
		p.eq("request area", p.node("RequestArea").scroll_vertical, 0)
		p.eq("record sheet", sheet.scroll_vertical, 77)
		p.pick(p.options()[0].get_meta("answer"))
		await p.frame()
		await p.frame()
	return p.finish()


func test_the_error_line_comes_into_view() -> String:
	var p := Shared.rolled([{"kind": "create_character"}])
	await _resize(p)
	p.key(KEY_ENTER)
	await p.frame()
	await p.frame()
	p.eq("in view", p.node("RequestArea").get_global_rect().encloses(
			p.node("ErrorLine").get_global_rect()), true)
	return p.finish()


# --- The mouse ---


func _click(control: Control) -> void:
	var place := control.get_global_rect().get_center()
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = place
		click.global_position = place
		Shared.Play.root().push_input(click, true)


func test_a_click_answers_once() -> String:
	var p := Shared.rolled([CHECK, CHECK])
	await _resize(p)
	_click(p.option("work_through_the_night"))
	p.has_line("RequestArea", "Work Through the Night is checked.")
	p.eq("marks", p.statuses(), ["Done", "Now"])
	return p.finish()


func test_the_focus_is_outlined_after_a_click_too() -> String:
	var p := Shared.rolled([{"kind": "gain_resource"}])
	await _resize(p)
	# NameBox has the focus already.
	for part: String in ["NameBox", "StationaryBox", "PromptArea", "RecordSheet", "SendButton"]:
		_click(p.node(part))
		await p.frame()
		p.eq("focus on " + part, p.focus(), p.node(part))
		_outlined(p)
	p.eq("ticked", p.node("StationaryBox").button_pressed, true)
	return p.finish()


# --- The outline of the focus ---


## Godot must draw the outline of the control with the focus, and it must be seen:
## neither an area around it nor the control itself may cut it off. One side may
## be missing, where the request area has scrolled just far enough.
func _outlined(p: Shared.Play) -> void:
	var control := p.focus()
	p.eq("Godot draws the outline of %s" % control.name, control.has_focus(true), true)
	if control is ScrollContainer:
		p.eq("%s has an outline" % control.name, control.draw_focus_border, true)
	var style: StyleBoxFlat = control.get_theme_stylebox("focus")
	p.eq("the outline of %s has a colour" % control.name, style.border_color.a > 0.5, true)
	var outline := control.get_global_rect()
	var cut := {}
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		p.eq("the outline of %s has side %d" % [control.name, side],
				style.get_border_width(side) > 0, true)
		outline = outline.grow_side(side, style.get_expand_margin(side))
	var around: Node = control
	while around is Control:
		if around.clip_contents or around == p.screen:
			var seen: Rect2 = around.get_global_rect()
			for side: Side in [SIDE_LEFT, SIDE_TOP]:
				if outline.position[side] < seen.position[side]:
					cut[side] = true
				if outline.end[side] > seen.end[side]:
					cut[side + SIDE_RIGHT] = true
		around = around.get_parent()
	p.eq("sides cut off the outline of %s: %s" % [control.name, cut.keys()], cut.size() <= 1, true)


## Goes once round the screen with Tab, and looks at every control on the way.
func _outlined_all_round(p: Shared.Play) -> void:
	await p.frame()
	await p.frame()
	var first := p.focus()
	var seen := 0
	while seen == 0 or p.focus() != first and seen < 50:
		_outlined(p)
		p.key(KEY_TAB)
		await p.frame()
		seen += 1
	p.eq("back at the first control", p.focus(), first)


func test_every_control_with_the_focus_is_outlined() -> String:
	var steps := [CHECK, {"kind": "create_character"}, {"kind": "gain_resource"}, WRITE_ENCOUNTER]
	var p := Shared.Play.new(Shared.one_prompt([steps], {}, 1))
	await _resize(p)
	await _outlined_all_round(p)
	p.press("RollButton")
	while p.screen.game.state() == "answering" and p.problems.is_empty():
		await _outlined_all_round(p)
		p.answer_any()
	p.eq("HistoryList has the focus", p.focus(), p.node("HistoryList"))
	await _outlined_all_round(p)
	return p.finish()


func test_the_list_of_pack_mistakes_is_outlined() -> String:
	var p := Shared.Play.new("user://no_such_pack")
	await _resize(p)
	p.eq("focus", p.focus(), p.node("PackErrors"))
	_outlined(p)
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
