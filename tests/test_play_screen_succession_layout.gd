extends RefCounted
## The areas of the play screen in a succession, and what is scrolled: sections 23.1, 23.2
## and 23.7 of hub/specs/play-screen.md, at two questions of case 94. Case 133 has the
## other questions, the longest names and SaveLine, and is not here. The class Line is
## explained in test_play_screen_succession.gd.

const Screen := preload("res://tests/test_play_screen_succession.gd")
const Shared := Screen.Shared
const Layout := preload("res://tests/test_play_screen_layout.gd")
const Line := Screen.Line
const AREAS := ["TopBar", "SuccessionArea", "PromptArea", "RequestArea", "RecordSheet"]
## The heights measured in 23.2, with usual names: SuccessionArea, PromptArea, RequestArea.
const HEIGHTS := {Vector2(1024, 600): [131, 79, 319], Vector2(1280, 720): [131, 103, 415]}
const SMALLEST := Vector2(1024, 600)
const FITS := {"kind": "create_character", "type": "mundane", "if_none_fits": true}

var _script_errors := Shared.Errors.new()
var _layout := Layout.new()


# --- Helpers ---


func _resize(p: Line, size: Vector2) -> void:
	p.screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.screen.size = size
	await _settle(p)


func _settle(p: Line) -> void:
	await p.frame()
	await p.frame()


func _scrolled(p: Line, area: String) -> int:
	return p.node(area).scroll_vertical


## Whether all of this is inside the area.
func _in_view(p: Line, area: String, shown: Control) -> bool:
	return p.node(area).get_global_rect().grow(0.5).encloses(shown.get_global_rect())


func _is_at_the_top(p: Line, when: String) -> void:
	p.eq("PromptArea is at its top " + when, _scrolled(p, "PromptArea"), 0)


# --- Sizes ---


func test_two_questions_of_case_94_at_both_sizes() -> String:
	var problems := ""
	for size: Vector2 in HEIGHTS:
		var p := Screen.before_turn_7()
		await _resize(p, size)
		p.roll()
		p.say_all([Screen.TURN_7, "project_1"])
		for question: String in ["first question", "Experiment"]:
			if question == "Experiment":
				p.say_all(Screen.ANSWERS.slice(0, 8))
				p.eq("question", p.text("QuestionHeading"), "Write one sentence: an Experiment")
			await _settle(p)
			var when := "%s at %s" % [question, size]
			p.eq("heights, " + when, ["SuccessionArea", "PromptArea", "RequestArea"].map(
					func(area: String) -> int: return roundi(p.node(area).size.y)), HEIGHTS[size])
			var window := Rect2(Vector2.ZERO, size)
			for i: int in AREAS.size():
				var rect := p.node(AREAS[i]).get_global_rect()
				p.eq("%s is in the window, %s" % [AREAS[i], when], window.encloses(rect), true)
				for other: String in AREAS.slice(i + 1):
					p.eq("%s overlaps %s, %s" % [AREAS[i], other, when],
							rect.intersects(p.node(other).get_global_rect()), false)
				_layout._measure_inside(p, p.node(AREAS[i]), rect, when)
			for line: String in ["WhoLine", "HowLine", "NowLine", "StepLine"]:
				var label: Label = p.node(line)
				p.eq("%s is whole, %s" % [line, when], [_in_view(p, "SuccessionArea", label),
						label.get_visible_line_count()], [true, label.get_line_count()])
			p.eq("the first box is in view, " + when, _in_view(p, "RequestArea", p.focus()), true)
			p.eq("nothing is above the edge, " + when, _scrolled(p, "RequestArea"), 0)
		problems += p.finish()
	return problems


## The window may also change its size while a question is open.
func test_the_areas_when_the_window_changes() -> String:
	var p := Screen.at_the_death()
	await _layout._measure(p, AREAS, "in a succession")
	p.succeed()
	await _layout._measure(p, ["TopBar", "RollArea", "PromptArea", "RequestArea", "RecordSheet"],
			"after it")
	var shares := p.node("PromptArea").size.y / p.node("RequestArea").size.y
	p.eq("45 to 55 again: %s" % shares, absf(shares - 45.0 / 55.0) < 0.01, true)
	return p.finish()


# --- Scrolling ---


## Long enough to scroll: the step that is "Now" is out of view when PromptArea is at its
## top.
func _long_prompt(last_steps: Array) -> Line:
	var steps := [Shared.WRITE_ENCOUNTER, FITS, FITS, FITS, FITS, FITS, FITS, FITS, FITS]
	return Screen.opened([steps + last_steps])


func test_prompt_area_stays_where_the_player_left_it() -> String:
	var p := _long_prompt([Screen.DIE, {"kind": "gain_resource"}])
	await _resize(p, SMALLEST)
	p.roll()
	p.say(Screen.TEXT)
	await _settle(p)
	p.node("PromptArea").scroll_vertical = 60
	p.say("family")
	await _settle(p)
	_is_at_the_top(p, "when it begins")
	p.eq("the step is out of view", _in_view(p, "PromptArea", p.node("Step10")), false)
	# With the keys, as the player does it.
	p.node("PromptArea").grab_focus()
	p.key(KEY_DOWN)
	var left_at := _scrolled(p, "PromptArea")
	p.node("RecordSheet").scroll_vertical = 150
	p.eq("scrolled", left_at > 0, true)
	p.node("SendButton").grab_focus()
	p.key(KEY_ENTER)
	await _settle(p)
	p.eq("after a refused answer", _scrolled(p, "PromptArea"), left_at)
	p.eq("ErrorLine is in view", _in_view(p, "RequestArea", p.node("ErrorLine")), true)
	while p.asked().get("step_kind") == "succession" and p.problems.is_empty():
		var kind: String = p.asked()["kind"]
		p.eq("before %s" % kind, _scrolled(p, "PromptArea"), left_at)
		p.say(p.usual_answer())
		if p.asked().get("step_kind") == "succession":
			await _settle(p)
			p.eq("the first control after %s is in view" % kind,
					_in_view(p, "RequestArea", p.focus()) or p.focus() is Button, true)
	await _settle(p)
	p.eq("RecordSheet", _scrolled(p, "RecordSheet"), 150)
	p.eq("marks", p.statuses().slice(-2), ["Done", "Now"])
	p.eq("the step marked Now is in view", _in_view(p, "PromptArea", p.node("Step11")), true)
	return p.finish()


func test_prompt_area_is_at_its_top_when_nothing_more_is_asked() -> String:
	var p := _long_prompt([Screen.DIE])
	await _resize(p, SMALLEST)
	p.roll()
	p.say_all([Screen.TEXT, "family"])
	await _settle(p)
	p.node("PromptArea").scroll_vertical = 60
	p.succeed()
	await _settle(p)
	p.eq("state", p.screen.game.state(), "ready_to_roll")
	_is_at_the_top(p, "when it is over")
	return p.finish()


func test_continue_opens_at_the_top() -> String:
	var p := _long_prompt([Screen.DIE])
	await _resize(p, SMALLEST)
	p.roll()
	p.say_all([Screen.TEXT, "family"])
	p.succeed("write_entry")
	await _settle(p)
	p.node("PromptArea").scroll_vertical = 60
	p = p.closed()
	await _resize(p, SMALLEST)
	p.go_on()
	await _settle(p)
	for area: String in ["PromptArea", "RequestArea", "RecordSheet"]:
		p.eq(area, _scrolled(p, area), 0)
	return p.finish()


## Tab in a succession, with a form and with options: 23.5. Every other question is left to
## case 134.
func test_tab_goes_round() -> String:
	var p := Screen.at_the_death()
	for question: String in ["create_trait", "keep_project"]:
		p.succeed(question)
		var order: Array = p.options()
		if question == "create_trait":
			order = [p.node("NameBox")] + p.node("TypeChoice").get_children() + [p.node("SendButton")]
		order += [p.node("PromptArea"), p.node("RecordSheet")]
		for control: Control in order + [order[0]]:
			p.eq("Tab, " + question, p.focus(), control)
			p.key(KEY_TAB)
		order[0].grab_focus()
		var data: Dictionary = p.screen.game.to_data()
		p.key(KEY_ESCAPE)
		p.eq("Esc does nothing, " + question, [p.screen.game.to_data() == data, p.focus() == order[0]],
				[true, true])
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
