extends RefCounted
## Case 133 of hub/specs/play-screen.md, section 13.2: every question of a succession in the
## main scene, at both sizes, with and without the longest SaveLine, with the names and texts
## of 23.9 and with the longest. The games are those of
## test_play_screen_succession_sizes_games.gd. The sheet and the end are in
## test_play_screen_succession_sizes_end.gd.
##
## Each question is opened at the size at which it is measured, because RequestArea is
## scrolled when a question opens and not when the window changes.

const Games := preload("res://tests/test_play_screen_succession_sizes_games.gd")
const Shared := Games.Shared
const Layout := preload("res://tests/test_play_screen_layout.gd")
const Line := Games.Line
const AREAS := ["TopBar", "SuccessionArea", "PromptArea", "RequestArea", "RecordSheet"]
## Heights measured in 23.2, for the game that has the names meant there: SuccessionArea,
## PromptArea, RequestArea, and RequestArea with the longest SaveLine.
const HEIGHTS := {
	"ten questions, usual": [[131, 79, 319, 276], [131, 103, 415, 372]],
	"second succession, long": [[188, 68, 273, 231], [188, 92, 369, 327]],
	"ten questions, wide": [[302, 45, 182, 140], [245, 80, 324, 281]],
}
## From the first line of RequestArea to the end of the first box, by the same table.
const ENDS := {
	"succession 1: create_trait 1 in step 2": [292, 266],
	"succession 1: write_entry 1 in step 3": [267, 241],
	"succession 1: write_entry 1 in step 4": [296, 270],
}
## Section 23.2 says that at these two questions the first of the lines on what just happened
## is partly above the edge in the smallest window with SaveLine.
const PARTLY_ABOVE := ["succession 1: create_trait 1 in step 2", "succession 1: write_entry 1 in step 4"]
## A control may end this much of a pixel outside its area, by rounding.
const ROUNDING := 0.5

var _script_errors := Shared.Errors.new()
var _layout := Layout.new()


# --- Measuring ---


static func _longest_save_line() -> String:
	var longest := ""
	for error: String in ["save_failed", "save_changed"]:
		for saved_before: bool in [true, false]:
			var line := StartWording.save_failure_line(error, saved_before)
			longest = line if line.length() > longest.length() else longest
	return longest


func _measure_areas(p: Line, saving_fails: bool, when: String) -> void:
	var areas := AREAS.duplicate()
	p.eq("SaveLine" + when, p.text("SaveLine"), _longest_save_line() if saving_fails else null)
	if saving_fails:
		areas.insert(1, "SaveLine")
		_layout._measure_text(p, p.node("SaveLine"), when)
		p.eq("at most two lines" + when, p.node("SaveLine").get_line_count() <= 2, true)
	var window := Rect2(Vector2.ZERO, p.screen.size)
	for i: int in areas.size():
		var area := p.node(areas[i])
		var rect := area.get_global_rect()
		p.eq("%s is in the window%s: %s" % [areas[i], when, rect],
				window.encloses(rect) and rect.has_area() and area.is_visible_in_tree(), true)
		for other: String in areas.slice(i + 1):
			p.eq("%s overlaps %s%s" % [areas[i], other, when],
					rect.intersects(p.node(other).get_global_rect()), false)
		_layout._measure_inside(p, area, rect, when)
	# Each of the four lines whole, and inside the area that never scrolls.
	var standing := p.node("SuccessionArea").get_global_rect().grow(ROUNDING)
	for line: String in ["WhoLine", "HowLine", "NowLine", "StepLine"]:
		var label: Label = p.node(line)
		p.eq("%s is whole%s" % [line, when], [standing.encloses(label.get_global_rect()),
				label.get_visible_line_count(), label.text != ""], [true, label.get_line_count(), true])


## The first box, or the first option or 80 pixels of it.
func _first_part(p: Line) -> Rect2:
	var first := p.first_control()
	var part := first.get_global_rect()
	if first is Button:
		part.size.y = minf(part.size.y, 80.0)
	return part


func _measure_opened(p: Line, of: Dictionary, style: String, saving_fails: bool, when: String) -> void:
	var area := p.node("RequestArea").get_global_rect()
	var part := _first_part(p)
	p.eq("the first control is in view%s: %s in %s" % [when, part, area],
			area.grow(ROUNDING).encloses(part), true)
	p.eq("focus" + when, p.focus(), p.first_control())
	var scrolled: int = p.node("RequestArea").scroll_vertical
	if scrolled > 0:
		p.eq("no further down than needed" + when, absf(area.end.y - part.end.y) <= 1.0, true)
	if style != Games.USUAL:
		return
	var is_small := p.screen.size == Games.SMALLEST
	var is_above := saving_fails and is_small and Games.label(p) in PARTLY_ABOVE
	var top := _first_line(p).get_global_rect()
	p.eq("the first line is whole in view" + when, area.grow(ROUNDING).encloses(top), not is_above)
	p.eq("something of it is in view" + when, area.intersects(top), true)
	if of == Games.game("ten questions", style) and ENDS.has(Games.label(p)) and not saving_fails:
		_near(p, "from the first line to the end of the first box" + when, part.end.y - top.position.y,
				ENDS[Games.label(p)][0 if is_small else 1])


## The first of HappenedLines, or what stands at the top if there are none.
func _first_line(p: Line) -> Control:
	var lines := p.node("HappenedLines")
	return lines.get_child(0) if lines.get_child_count() > 0 else p.node("QuestionHeading")


## The outline has some pixels of room around everything in RequestArea, and the table in
## 23.2 may count them.
func _near(p: Line, what: String, got: float, want: float) -> void:
	p.eq("%s is %s, near %s" % [what, got, want], absf(got - want) <= RequestArea.OUTLINE_ROOM + 1.0, true)


func _measure_heights(p: Line, key: String, saving_fails: bool, when: String) -> void:
	if not HEIGHTS.has(key):
		return
	var want: Array = HEIGHTS[key][Games.SIZES.find(p.screen.size)]
	var got := AREAS.slice(1, 4).map(func(area: String) -> int: return roundi(p.node(area).size.y))
	p.eq("heights" + when, [got[0], got[2]] if saving_fails else got,
			[want[0], want[3]] if saving_fails else want.slice(0, 3))


func _case_133(name: String, style: String) -> String:
	var of := Games.game(name, style)
	var problems := ""
	for size: Vector2 in Games.SIZES:
		for saving_fails: bool in [false, true]:
			var p: Line = await Games.opened(of, size, saving_fails)
			Games.lead(p, of)
			for i: int in of["answers"].size():
				await Games.settled(p)
				var when := ", %s, %s, at %s%s" % [of["asks"][i], style, size,
						" with SaveLine" if saving_fails else ""]
				p.eq("question" + when, Games.label(p), of["asks"][i])
				if not p.problems.is_empty():
					break
				if i == 0:
					_measure_heights(p, "%s, %s" % [name, style], saving_fails, when)
				_measure_areas(p, saving_fails, when)
				_measure_opened(p, of, style, saving_fails, when)
				Games.fill_in(p, of["answers"][i])
				if style == Games.LONG and p.node("WritingBox") != null:
					await Games.settled(p)
					_layout._measure_inside(p, p.node("RequestArea"),
							p.node("RequestArea").get_global_rect(), when + " and 500 letters typed")
				Games.send(p, of["answers"][i])
			problems += p.finish()
			if problems != "":
				return problems
	return problems


# --- Case 133 ---


func test_the_games_ask_every_question() -> String:
	for style: String in [Games.USUAL, Games.LONG]:
		var asked := []
		for name: String in Games.names_of_games():
			asked.append_array(Games.game(name, style)["asks"])
		for question: String in Games.every():
			if not question in asked:
				return "no game asks %s, %s" % [question, style]
	return ""


func test_case_133_usual_ten_questions() -> String:
	return await _case_133("ten questions", Games.USUAL)


func test_case_133_usual_giving_up() -> String:
	return await _case_133("giving up", Games.USUAL)


func test_case_133_usual_uncheck() -> String:
	return await _case_133("uncheck", Games.USUAL)


func test_case_133_usual_choose_trait() -> String:
	return await _case_133("choose trait", Games.USUAL)


func test_case_133_usual_second_succession() -> String:
	return await _case_133("second succession", Games.USUAL)


## With three Projects of three entries of 500 letters to keep.
func test_case_133_long_ten_questions() -> String:
	return await _case_133("ten questions", Games.LONG)


func test_case_133_long_giving_up() -> String:
	return await _case_133("giving up", Games.LONG)


func test_case_133_long_four_containers_of_three_entries() -> String:
	return await _case_133("four of three", Games.LONG)


func test_case_133_long_uncheck() -> String:
	return await _case_133("uncheck", Games.LONG)


func test_case_133_long_choose_trait() -> String:
	return await _case_133("choose trait", Games.LONG)


func test_case_133_long_second_succession() -> String:
	return await _case_133("second succession", Games.LONG)


## Names of 80 times the letter W, the widest there are, with the texts of LONG.
func test_case_133_wide_names_ten_questions() -> String:
	return await _case_133("ten questions", Games.WIDE)


func test_case_133_wide_names_four_containers_of_three_entries() -> String:
	return await _case_133("four of three", Games.WIDE)


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	_layout._script_errors.finish()
	return _script_errors.finish()
