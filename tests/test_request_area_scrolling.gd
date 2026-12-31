extends RefCounted
## How the request area scrolls in a succession, by hub/specs/play-screen.md, section
## 23.2: the parts of cases 133 and 134 of section 13.2 that are about this area. It has
## the widths of the left column and the heights of the table in 23.2.

const Shared := preload("res://tests/test_play_screen.gd")
const Layout := preload("res://tests/test_play_screen_layout.gd")
const Questions := preload("res://tests/test_request_area_succession.gd")
## For each window, the width of the area; its heights with usual, long and wide names; and
## the same three with the longest SaveLine.
const WINDOWS := {
	Vector2(1024, 600): [496.0, [319.0, 273.0, 182.0, 276.0, 231.0, 140.0]],
	Vector2(1280, 720): [624.0, [415.0, 369.0, 324.0, 372.0, 327.0, 281.0]],
}

var _script_errors := Shared.Errors.new()
var _layout := Layout.new()


## The widths above are those of the screen of play.
func test_the_widths_are_those_of_the_play_screen() -> String:
	var p := Shared.Play.new()
	p.screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for window: Vector2 in WINDOWS:
		p.screen.size = window
		await p.frame()
		await p.frame()
		p.eq("width at %s" % window, p.node("RequestArea").size.x, WINDOWS[window][0])
	return p.finish()


## Without a failed save nothing at all is scrolled away.
func test_case_133_usual_names_at_every_question() -> String:
	return await _open_all(Questions.ten(), true)


func test_case_133_the_other_questions() -> String:
	return await _open_all(Questions.others(), false)


## 80 letters and 500 letters without a space.
func test_case_133_the_longest_names_and_entries() -> String:
	return await _open_all(Questions.longest(), false)


## fits is whether all of it is seen in the first height of each window.
func _open_all(questions: Array[Dictionary], fits: bool) -> String:
	var problems := ""
	for window: Vector2 in WINDOWS:
		var width: float = WINDOWS[window][0]
		for height: float in WINDOWS[window][1]:
			var a := Questions.Asked.new(Vector2(width, height))
			for question: Dictionary in questions:
				var when := ", %s, in %s x %s" % [question["name"], width, height]
				a.ask(question)
				await a.scrolled()
				_check_opened(a, when)
				if fits and height == WINDOWS[window][1][0]:
					a.eq("nothing is above the edge" + when, a.area.scroll_vertical, 0)
				var settled := a.area.scroll_vertical
				# Nothing is still moving when the caller scrolls.
				await a.frame()
				a.area.scroll_to_question()
				a.eq("the same a frame later" + when, a.area.scroll_vertical, settled)
				_measure(a, a.area, when)
			problems += a.finish()
			if problems != "":
				return problems
	return problems


## The first box, the first option or 80 pixels of it is in view, and no more than needed
## was scrolled.
func _check_opened(a: Questions.Asked, when: String) -> void:
	var first := a.area.controls()[0]
	var area := a.area.get_global_rect()
	var seen := first.get_global_rect()
	if first is Button:
		seen.size.y = minf(seen.size.y, 80.0)
	a.eq("the first control is in view%s: %s in %s" % [when, seen, area],
			area.grow(0.5).encloses(seen), true)
	if a.area.scroll_vertical > 0:
		a.eq("no further than needed" + when, absf(seen.end.y - area.end.y) <= 1.0, true)
	a.eq("focus" + when, a.focus(), first)


## Nothing sticks out at the sides, and every text is whole.
func _measure(a: Questions.Asked, parent: Control, when: String) -> void:
	var area := a.area.get_global_rect()
	for child: Node in parent.get_children():
		if not child is Control or not child.is_visible_in_tree():
			continue
		var rect: Rect2 = child.get_global_rect()
		if rect.position.x < area.position.x - 0.5 or rect.end.x > area.end.x + 0.5:
			a.problems.append("%s sticks out%s: %s of %s" % [child, when, rect, area])
		if child is Label or child is Button:
			var room: float = child.size.x - child.get_theme_stylebox("normal").get_minimum_size().x
			var needed: float = child.get_combined_minimum_size().x
			if child.autowrap_mode != TextServer.AUTOWRAP_OFF:
				needed = _layout._wrapped_width(child, room)
				a.eq("\"%s\" fits%s" % [child.text.left(20), when], needed <= room + 0.5, true)
			else:
				a.eq("\"%s\" fits%s" % [child.text.left(20), when], needed <= child.size.x + 0.5, true)
		if child is Label:
			a.eq("all of \"%s\"%s" % [child.text.left(20), when],
					child.get_visible_line_count(), child.get_line_count())
		_measure(a, child, when)


## Every option that gets the focus is whole in view, or its top if it is taller than the
## area. This is also so when the keys come faster than the frames.
func test_case_134_an_option_that_gets_the_focus_is_scrolled_into_view() -> String:
	var problems := ""
	var tall := 0
	for size: Vector2 in [Vector2(496, 319), Vector2(496, 140), Vector2(624, 415)]:
		for question: Dictionary in Questions.ten() + Questions.longest():
			var a := Questions.Asked.new(size)
			a.ask(question)
			await a.scrolled()
			var options := a.options()
			for key: Key in [KEY_DOWN, KEY_UP]:
				for i: int in options.size() - 1:
					a.key(key)
					await a.frame()
					tall += int(_check_focused(a, question["name"]))
				for i: int in options.size() - 1:
					a.key(KEY_UP if key == KEY_DOWN else KEY_DOWN)
				await a.frame()
				_check_focused(a, question["name"] + ", quickly")
				for i: int in options.size() - 1:
					a.key(key)
				await a.frame()
				_check_focused(a, question["name"] + ", quickly")
			# The boxes and buttons of a form too.
			for i: int in a.area.controls().size():
				a.key(KEY_TAB)
				await a.frame()
				_check_focused(a, question["name"] + ", with Tab")
			problems += a.finish()
			if problems != "":
				return problems
	return "" if tall > 0 else "no option was taller than the area"


## Returns whether the control is taller than the area.
func _check_focused(a: Questions.Asked, when: String) -> bool:
	var area := a.area.get_global_rect()
	var rect := a.focus().get_global_rect()
	var is_tall := rect.size.y > area.size.y
	if is_tall:
		a.eq("its top is at the edge, %s: %s of %s" % [when, rect, area],
				absf(rect.position.y - area.position.y) <= 1.0, true)
	else:
		a.eq("it is whole in view, %s: %s of %s" % [when, rect, area], area.grow(0.5).encloses(rect), true)
	return is_tall


## The player reads a tall option to its end with the wheel, and the next question is at
## its top again.
func test_the_next_question_starts_at_the_top() -> String:
	var a := Questions.Asked.new()
	a.ask(Questions.longest()[0])
	await a.scrolled()
	a.area.scroll_vertical = 1000
	await a.frame()
	a.eq("scrolled", a.area.scroll_vertical, 1000)
	a.ask(Questions.ten()[7])
	await a.scrolled()
	a.eq("the next question", a.area.scroll_vertical, 0)
	_check_opened(a, "")
	a.ask(Questions.longest()[0])
	a.area.clear()
	a.area.scroll_to_question()
	a.eq("without a question", a.area.controls().size(), 0)
	return a.finish()


## Outside a succession the area follows the focus as a ScrollContainer does.
func test_a_question_of_play_scrolls_as_before() -> String:
	var a := Questions.Asked.new()
	var question := Questions.longest()[0]
	var request: Dictionary = question["request"].merged({"step_kind": "lose_container"}, true)
	a.area.show_request([] as Array[String], request, Wording.request_words(request, {},
			question["record"], Questions.LIMITS), Questions.LIMITS)
	await a.frame()
	a.eq("at the top", [a.area.scroll_vertical, a.area.follow_focus], [0, true])
	a.key(KEY_DOWN)
	await a.frame()
	a.eq("the second option is in view", a.focus().get_global_rect().intersects(
			a.area.get_global_rect()), true)
	for control: Control in a.area.controls():
		a.eq("nothing else scrolls it", control.focus_entered.get_connections().size(), 0)
	return a.finish()


## Both controls in one column, with PromptArea between them and the shares of 23.1, as
## the screen of play will have them. One frame is enough for all the sizes, also when
## SuccessionArea grows or shrinks between two questions.
func test_one_frame_is_enough_in_a_column_too() -> String:
	var problems := ""
	for size: Vector2 in [Vector2(496, 529), Vector2(624, 649)]:
		var a := Questions.Asked.new(size)
		var column: VBoxContainer = a.standing.get_parent()
		var prompt := PromptArea.new()
		prompt.show_prompt("Prompt 5, second entry", "The item is defective. ".repeat(20), [])
		a.area.get_parent().remove_child(a.area)
		for row: Array in [[prompt, 20], [a.area, 80]]:
			row[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
			row[0].size_flags_stretch_ratio = row[1]
			column.add_child(row[0])
		column.size = size
		var questions := Questions.ten()
		var longest := Questions.longest()
		for i: int in questions.size():
			for question: Dictionary in [questions[i], longest[i % longest.size()]]:
				a.ask(question)
				await a.scrolled()
				_check_opened(a, ", %s, in a column of %s" % [question["name"], size])
				a.eq("the column", column.size, size)
				var settled := a.area.scroll_vertical
				await a.frame()
				a.area.scroll_to_question()
				a.eq("the same a frame later, " + question["name"], a.area.scroll_vertical, settled)
		problems += a.finish()
	return problems


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	_layout._script_errors.finish()
	return _script_errors.finish()
