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
		var note := s.node("BackNote").get_global_rect()
		s.eq("BackNote is at the foot at %s" % size, absf(note.end.y - size.y) <= 1.0, true)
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


# --- Under the top bar, with both columns ---


## The size that is left for the control in a window, measured in a page made as the
## main scene makes its own: a margin of 10, a line of 16 px for TopBar, a separator,
## and if it is there a SaveLine of two lines, one under the other.
func _size_left(window: Vector2, with_save_line: bool) -> Vector2:
	var page := MarginContainer.new()
	page.theme = Theme.new()
	page.theme.default_font_size = 16
	for side: String in ["left", "top", "right", "bottom"]:
		page.add_theme_constant_override("margin_" + side, 10)
	var column := VBoxContainer.new()
	page.add_child(column)
	var top_bar := Label.new()
	top_bar.text = "Thousand Year Ritual"
	column.add_child(top_bar)
	column.add_child(HSeparator.new())
	if with_save_line:
		var save_line := Label.new()
		save_line.text = "One line\nand another"
		column.add_child(save_line)
	var rest := Control.new()
	rest.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(rest)
	Show.root().add_child(page)
	page.size = window
	for i in 2:
		await page.get_tree().process_frame
	var left := rest.size
	page.free()
	return left


func _sizes_left() -> Array[Vector2]:
	var found: Array[Vector2] = []
	for window: Vector2 in SIZES:
		for with_save_line: bool in [false, true]:
			found.append(await _size_left(window, with_save_line))
	return found


## The heights that 18.2 gives, but for a few pixels.
func test_the_heights_are_those_of_the_spec() -> String:
	var sizes := await _sizes_left()
	var problems := ""
	if sizes != [Vector2(1004, 545), Vector2(1004, 492), Vector2(1260, 665), Vector2(1260, 612)]:
		problems = "sizes left: %s; " % [sizes]
	# QuestionArea, TraitArea and AnswerList; those of the lower windows with both lines.
	var want := [[379, 360, 90], [271, 317, 80], [499, 476, 120], [391, 434, 108]]
	for i: int in sizes.size():
		var s := Show.new(Data.at("entry_2"), Data.LIMITS, sizes[i], i % 2 == 1)
		await s.frames()
		var parts := ["QuestionArea", "TraitArea", "AnswerList"]
		for j: int in parts.size():
			var height := s.node(parts[j]).size.y
			s.eq("%s is %s high at %s, not about %s" % [parts[j], height, sizes[i], want[i][j]],
					absf(height - want[i][j]) <= 5.0, true)
		problems += s.finish()
	return problems


## Case 75, without SaveLine itself. The error comes from a text that is too long.
func test_case_75_both_columns_with_the_longest_answers() -> String:
	var problems := ""
	for size: Vector2 in await _sizes_left():
		for reread: bool in [false, true]:
			var s := Show.new(_long(), Data.LIMITS, size, reread)
			for id: String in ["review"] + Data.IDS:
				if id != "review":
					s.press(s.row(id))
				await _measure_columns(s, "at %s, %s, %s" % [id, size, reread])
				if id != "review":
					s.type("WritingBox" if id == "concept" else "NameBox", "W")
				s.send()
				s.eq("an error at " + id, s.text("ErrorLine").begins_with("Not accepted: "), true)
				await _measure_columns(s, "at %s, %s, %s with an error" % [id, size, reread])
			problems += s.finish()
	return problems


func _measure_columns(s: Show, place: String) -> void:
	await s.frames()
	var id := s.open()
	var is_entry := id.begins_with("entry")
	s.eq("the screen keeps its size " + place, s.screen.size, s.screen.get_child(0).size)
	var window := s.screen.get_global_rect()
	var there := {
		"RereadLine": s.screen.reread_entries, "BeginNote": id == "review",
		"BackButton": id != "name", "BackNote": id != "name",
		"TraitArea": is_entry, "Reminder": is_entry,
	}
	var left := s.node("LeftColumn")
	var right := s.node("RightColumn")
	var columns := {
		left: ["RereadLine", "QuestionHeading", "QuestionArea", "BeginNote", "ErrorLine",
			"SendButton", "BackButton", "BackNote"],
		right: ["TraitArea", "Reminder", "", "AnswerList"],
	}
	for column: Control in columns:
		var names: Array = columns[column].filter(
				func(part: String) -> bool: return there.get(part, true))
		s.eq("the parts of a column " + place, column.get_child_count(), names.size())
		var above := window.position.y
		for i: int in mini(names.size(), column.get_child_count()):
			var part: Control = column.get_child(i)
			if names[i] == "":
				s.eq("the heading " + place, part.text, "Your answers so far")
			else:
				s.eq("the part " + place, String(part.name), names[i])
			var rect := part.get_global_rect()
			s.eq("%s is in the window %s: %s" % [part.name, place, rect],
					window.encloses(rect) and rect.size.x > 400 and rect.size.y >= 20, true)
			s.eq("%s covers nothing %s" % [part.name, place], rect.position.y >= above, true)
			above = rect.end.y
		_measure_inside(s, column, column.get_global_rect(), place)
	s.eq("QuestionArea is of use %s: %s" % [place, s.node("QuestionArea").size.y],
			s.node("QuestionArea").size.y > 130, true)
	s.eq("the columns are equal " + place, absf(left.size.x - right.size.x) <= 1.0, true)
	if is_entry:
		var traits := s.node("TraitArea").size.y
		var share := traits / (traits + s.node("AnswerList").size.y)
		s.eq("80 to 20 %s: %s" % [place, share], absf(share - 0.8) < 0.01, true)


func test_case_76_traits_reminder_and_writing_box_together() -> String:
	var problems := ""
	for size: Vector2 in await _sizes_left():
		for reread: bool in [false, true]:
			var place := "at %s, %s" % [size, reread]
			var s := Show.new(Data.at("entry_2"), Data.LIMITS, size, reread)
			s.node("WritingBox").grab_focus()
			await s.frames()
			var area: ScrollContainer = s.node("TraitArea")
			var labels := area.find_children("*", "Label", true, false)
			s.eq("a heading and 11 lines", labels.size(), 12)
			for label: Label in labels:
				s.eq("\"%s\" is seen %s" % [label.text, place],
						area.get_global_rect().encloses(label.get_global_rect()), true)
			s.eq("nothing to scroll " + place,
					[area.scroll_vertical, area.get_v_scroll_bar().visible], [0, false])
			_in_view(s, s.node("QuestionArea"), s.node("WritingBox"), place)
			for part: String in ["TraitArea", "Reminder", "QuestionArea"]:
				s.eq("%s is in the window %s" % [part, place],
						s.screen.get_global_rect().encloses(s.node(part).get_global_rect()), true)
			problems += s.finish()
	return problems


## 18.2: no further than needed to show the row of the open question, from where the
## list was, whichever way the question was opened.
func test_the_list_shows_the_row_of_the_open_question() -> String:
	var problems := ""
	for size: Vector2 in await _sizes_left():
		var s := Show.new(Data.full(), Data.LIMITS, size)
		await s.frames()
		s.eq("at the look over", s.node("AnswerList").scroll_vertical, 0)
		var ways := Data.IDS.duplicate()
		ways.append_array(["back", "back", "name", "entry_3", "send", "back", "concept"])
		for way: String in ways:
			var list: ScrollContainer = s.node("AnswerList")
			if way != "back" and way != "send":
				s.row(way).grab_focus()  # this may scroll the list already
				await s.frames()
			var before := list.scroll_vertical
			if way == "back":
				s.press(s.node("BackButton"))
			elif way == "send":
				s.send()
			else:
				s.key(KEY_ENTER)
			await s.frames()
			_row_in_view(s, before, "after %s at %s" % [way, size])
		problems += s.finish()
		# A control made at that question, as after "Continue".
		for id: String in Data.IDS:
			var session := Data.full()
			session.go(id)
			s = Show.new(session, Data.LIMITS, size, true)
			await s.frames()
			_row_in_view(s, 0, "opened at %s, %s" % [id, size])
			problems += s.finish()
	return problems


func _row_in_view(s: Show, before: int, when: String) -> void:
	var list: ScrollContainer = s.node("AnswerList")
	if s.open() == "review":
		# Without the traits above it the list is taller, so its end may come sooner.
		var bar := list.get_v_scroll_bar()
		s.eq("the list stays " + when, list.scroll_vertical, mini(before, int(bar.max_value - bar.page)))
		return
	var framed: Control = s.row(s.open()).get_parent()
	var top := framed.global_position.y - list.global_position.y + list.scroll_vertical
	var want := minf(maxf(before, top + framed.size.y - list.size.y), top)
	s.eq("the list is scrolled to %s, not %s, %s" % [list.scroll_vertical, want, when],
			absf(list.scroll_vertical - want) <= 1.0, true)


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
