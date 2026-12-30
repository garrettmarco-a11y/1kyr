extends RefCounted
## Where the parts of the creation screen are, by sections 18.1 and 18.2 of
## hub/specs/play-screen.md: at the smallest and the launch size, with names and
## texts as long as they can be, without a space in them.

const Shared := preload("res://tests/test_creation_screen.gd")
const Data := preload("res://tests/test_creation_data.gd")
const Show := Shared.Show
const SIZES: Array[Vector2] = [Vector2(1024, 600), Vector2(1280, 720)]
const ALWAYS := ["QuestionHeading", "QuestionArea", "BeginNote", "ErrorLine", "SendButton"]

var _script_errors := Shared.Errors.new()


## The Ritual data with entries that may all be Experiments, and long answers.
func _long(entry_kind: String = "experiment") -> Data.Session:
	var data := Data.ritual()
	Data.step(data, "entries")["ask"] = [{"count": 4}]
	var draft := Data.full_draft()
	for id: String in Data.IDS:
		var answer: Dictionary = draft["answers"][id]
		for field: String in ["name", "container_name"]:
			if answer.has(field):
				answer[field] = "W".repeat(80)
		if answer.has("text"):
			answer["text"] = "W".repeat(1500 if id == "concept" else 500)
		if id.begins_with("entry"):
			answer["kind"] = entry_kind
	return Data.made_again(draft, data)


func _measure(s: Show, when: String) -> void:
	for size: Vector2 in SIZES:
		s.screen.size = size
		await s.frames()
		var place := "%s at %s" % [when, size]
		var window := Rect2(Vector2.ZERO, size)
		s.eq("the screen keeps its size " + place, s.screen.size, size)
		var above := 0.0
		for part: String in ALWAYS:
			if s.node(part) == null:
				s.eq("%s is missing %s" % [part, place], part, "BeginNote")
				continue
			var rect := s.node(part).get_global_rect()
			s.eq("%s is in the window %s: %s" % [part, place, rect],
					window.encloses(rect) and rect.size.x > 0 and rect.size.y > 0, true)
			# From top to bottom, none over another.
			s.eq("%s is under the part before it %s" % [part, place], rect.position.y >= above, true)
			above = rect.end.y
		s.eq("QuestionArea is of use " + place, s.node("QuestionArea").size.y > 200, true)
		s.eq("ErrorLine is a line high " + place, s.node("ErrorLine").size.y >= 20, true)
		var left := s.node("LeftColumn").get_global_rect()
		var right := s.node("RightColumn").get_global_rect()
		s.eq("the columns are equal " + place, absf(left.size.x - right.size.x) <= 1.0, true)
		_measure_inside(s, s.node("LeftColumn"), left, place)


func _measure_inside(s: Show, parent: Node, area: Rect2, place: String) -> void:
	for child: Node in parent.get_children():
		if not child is Control or not child.is_visible_in_tree():
			continue
		var rect: Rect2 = child.get_global_rect()
		if rect.position.x < area.position.x - 0.5 or rect.end.x > area.end.x + 0.5:
			s.problems.append("%s sticks out %s: %s of %s" % [child, place, rect, area])
		if child is Label:
			s.eq("all lines of \"%s\" %s" % [child.text.left(20), place],
					child.get_visible_line_count(), child.get_line_count())
			for i: int in child.text.length():
				# Every letter is inside, also of a word that is too long.
				if i % 40 == 39 and child.get_character_bounds(i).end.x > child.size.x + 0.5:
					s.problems.append("\"%s\" is cut off %s" % [child.text.left(20), place])
					break
		if child is Button:
			var needed: float = child.get_theme_font("font").get_string_size(child.text,
					HORIZONTAL_ALIGNMENT_LEFT, -1, child.get_theme_font_size("font_size")).x
			s.eq("\"%s\" fits or wraps %s" % [child.text, place], needed <= rect.size.x
					or child.autowrap_mode != TextServer.AUTOWRAP_OFF, true)
		if child is TextEdit:
			var bar: HScrollBar = child.get_h_scroll_bar()
			s.eq("%s scrolls sideways %s" % [child.name, place],
					bar.visible and bar.max_value > bar.page, false)
		_measure_inside(s, child, rect if child is ScrollContainer else area, place)


func test_long_answers_at_both_sizes() -> String:
	var s := Show.new(_long())
	await _measure(s, "at the look over")
	s.send()
	s.eq("an error", s.text("ErrorLine").begins_with("Not accepted: You cannot begin"), true)
	await _measure(s, "at the look over with an error")
	for id: String in Data.IDS:
		s.c.open_question(id)
		s.screen.show_open_question()
		await _measure(s, "at " + id)
		var box := "WritingBox" if id == "concept" else "NameBox"
		s.type(box, "W")
		s.send()
		s.eq("refused at " + id, s.text("ErrorLine").contains("too long"), true)
		await _measure(s, "at %s with an error" % id)
	return s.finish()


## Any size between and above, and nothing is left over from the size before.
func test_other_sizes() -> String:
	var s := Show.new(_long("encounter"))
	for size: Vector2 in [Vector2(1920, 1080), Vector2(1024, 600), Vector2(1100, 900)]:
		s.screen.size = size
		await s.frames()
		var button := s.node("SendButton").get_global_rect()
		s.eq("SendButton is at the foot at %s" % size, absf(button.end.y - size.y) <= 1.0, true)
	return s.finish()


func test_an_error_of_one_line_moves_nothing() -> String:
	var s := Show.new(Data.at("skill_1"), Data.LIMITS, SIZES[0])
	await s.frames()
	var before := ALWAYS.filter(func(part: String) -> bool: return s.node(part) != null).map(
			func(part: String) -> Rect2: return s.node(part).get_global_rect())
	s.send()
	await s.frames()
	var after := ALWAYS.filter(func(part: String) -> bool: return s.node(part) != null).map(
			func(part: String) -> Rect2: return s.node(part).get_global_rect())
	s.eq("places", after, before)
	return s.finish()


## 18.2: at the top, and no further down than needed for the control with the focus,
## and for the writing box the count under it.
func test_the_control_with_the_focus_is_in_view() -> String:
	# The second is lower than any window, so that the forms have to scroll.
	for size: Vector2 in [Vector2(1024, 600), Vector2(1024, 330)]:
		var s := Show.new(Data.at("name"), Data.LIMITS, size)
		for id: String in Data.IDS:
			await s.frames()
			var area: ScrollContainer = s.node("QuestionArea")
			_in_view(s, area, s.focus(), "on opening %s at %s" % [id, size])
			if area.scroll_vertical > 0:
				var shown := s.node("CharacterCount") if s.focus() is TextEdit else s.focus()
				s.eq("no further than needed at %s, %s" % [id, size], absf(
						shown.get_global_rect().end.y - area.get_global_rect().end.y) <= 1.0, true)
			var first := s.focus()
			for i in 12 if size.y < 600 else 0:
				s.key(KEY_TAB)
				if s.focus() == first:
					break
				await s.frames()
				if area.is_ancestor_of(s.focus()):
					_in_view(s, area, s.focus(), "after Tab at %s, %s" % [id, size])
			s.fill(Data.DRAFT_ROW_22["answers"][id])
			s.send()
		var problems := s.finish()
		if problems != "":
			return problems
	return ""


func _in_view(s: Show, area: Control, control: Control, when: String) -> void:
	var seen := area.get_global_rect()
	s.eq("%s is in view %s" % [control.name, when], seen.encloses(control.get_global_rect()), true)
	if control is TextEdit:
		s.eq("the count is in view " + when, seen.encloses(
				s.node("CharacterCount").get_global_rect()), true)


func test_the_writing_box_is_four_lines_high() -> String:
	for id: String in ["concept", "entry_1"]:
		var s := Show.new(Data.at(id))
		await s.frames()
		s.eq("lines at " + id, s.node("WritingBox").get_visible_line_count() in [4, 5], true)
		var problems := s.finish()
		if problems != "":
			return problems
	return ""


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
