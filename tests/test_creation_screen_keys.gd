extends RefCounted
## The creation screen by keyboard: cases 73 and 74 of hub/specs/play-screen.md,
## section 13.2, and the rest of 18.8.

const Shared := preload("res://tests/test_creation_screen.gd")
const Data := preload("res://tests/test_creation_data.gd")
const Show := Shared.Show

var _script_errors := Shared.Errors.new()


func test_case_73_enter_in_the_name_box() -> String:
	for code: Key in [KEY_ENTER, KEY_KP_ENTER]:
		var s := Show.new(Data.at("name"))
		s.type("NameBox", "Ines")
		s.key(code)
		s.eq("kept", s.c.draft(), {"open": "concept", "answers": {"name": {"name": "Ines"}}})
		s.eq("focus", s.focus(), s.node("WritingBox"))
		var problems := s.finish()
		if problems != "":
			return problems
	return ""


func test_case_73_the_writing_box() -> String:
	for id: String in ["concept", "entry_2"]:
		var s := Show.new(Data.at(id))
		if id == "entry_2":
			s.choose("KindChoice", "encounter")
			s.type("NameBox", "Harbour Street")
		s.type("WritingBox", "One line,\nanother.")
		s.key(KEY_TAB)
		s.eq("Tab types nothing", s.text("WritingBox"), "One line,\nanother.")
		s.eq("Tab moves on", s.focus(), s.node("SendButton" if id == "concept" else "NameBox"))
		s.eq("nothing sent", s.kept, [])
		s.node("WritingBox").grab_focus()
		s.key(KEY_ENTER, {"ctrl_pressed": true})
		s.eq("kept", s.c.draft()["answers"][id]["text"], "One line,\nanother.")
		s.eq("once", s.kept.size(), 1)
		var problems := s.finish()
		if problems != "":
			return problems
	return ""


func test_case_73_holding_a_key_gives_one_answer() -> String:
	var s := Show.new(Data.at("name"))
	s.type("NameBox", "Ines")
	s.hold(KEY_ENTER)
	s.eq("the concept is empty", [s.kept.size(), s.held()], [1, {"WritingBox": ""}])
	s.type("WritingBox", "Who she is")
	s.hold(KEY_ENTER, {"ctrl_pressed": true})
	s.eq("the next form is empty", [s.kept.size(), s.open(), s.held(), s.text("ErrorLine")],
			[2, "character_1", {"NameBox": "", "DispositionChoice": []}, ""])
	s.type("NameBox", "Tomas")
	s.choose("DispositionChoice", "friendly")
	s.node("SendButton").grab_focus()
	s.hold(KEY_SPACE, {"unicode": " ".unicode_at(0)})
	s.eq("the next box holds no spaces", [s.kept.size(), s.held()],
			[3, {"NameBox": "", "DispositionChoice": []}])
	return s.finish()


## The repeats of the key that opened the screen, such as on a button before it.
func test_the_key_that_opened_the_screen_types_nothing() -> String:
	var s := Show.new(Data.at("concept"))
	for i in 8:
		s.key_down(KEY_ENTER, {"echo": true})
	s.key_up(KEY_ENTER)
	s.eq("empty", s.held(), {"WritingBox": ""})
	s.hold(KEY_ENTER)
	s.eq("a key of its own repeats", s.text("WritingBox"), "\n".repeat(9))
	return s.finish()


func test_the_enter_of_the_last_entry_does_not_begin() -> String:
	var s := Show.new(Data.at("entry_4"))
	s.choose("KindChoice", "experiment")
	s.type("WritingBox", "It knocks.")
	s.type("NameBox", "The Fog")
	s.hold(KEY_ENTER)
	s.eq("the look over", [s.open(), s.focus(), s.begun], ["review", s.node("QuestionArea"), []])
	return s.finish()


func test_holding_enter_on_a_refused_form() -> String:
	var s := Show.new(Data.at("skill_1"))
	s.type("NameBox", "Hum")
	s.hold(KEY_ENTER)
	s.eq("line", s.text("ErrorLine"), Shared.NO_TYPE)
	s.eq("focus stays", s.focus(), s.node("NameBox"))
	s.key(KEY_NONE, {"unicode": "s".unicode_at(0)})
	s.eq("typing goes on", s.text("NameBox"), "Hums")
	return s.finish()


func _tab_round(s: Show, controls: Array) -> void:
	controls[0].grab_focus()
	for i: int in controls.size():
		s.eq("Tab %d at %s" % [i, s.open()], s.focus(), controls[i])
		s.key(KEY_TAB)
	s.eq("round again", s.focus(), controls[0])
	for i: int in controls.size():
		s.key(KEY_TAB, {"shift_pressed": true})
		s.eq("Shift+Tab %d at %s" % [i, s.open()], s.focus(), controls[-1 - i])


func test_tab_goes_round_every_form() -> String:
	var s := Show.new(Data.full())
	_tab_round(s, s.after_form())
	for id: String in Data.IDS:
		s.c.open_question(id)
		s.screen.show_open_question()
		var controls := []
		for part: String in s.parts():
			var control := s.node(part)
			if part.ends_with("Choice"):
				controls.append_array(control.get_children())
			elif part.ends_with("Box"):
				controls.append(control)
		s.eq("focus on opening " + id, s.focus(), controls[0])
		_tab_round(s, controls + s.after_form())
	return s.finish()


## A control in the area has an outline of its own, and nothing moves.
func test_the_area_is_outlined_only_when_it_has_the_focus() -> String:
	var s := Show.new(Data.full())
	s.eq("at the look over", _is_outlined(s), true)
	s.c.open_question("skill_1")
	s.screen.show_open_question()
	await s.frames()
	var place := s.node("NameBox").get_global_rect()
	s.eq("focus in the form", _is_outlined(s), false)
	s.node("QuestionArea").grab_focus()
	await s.frames()
	s.eq("focus on the area", _is_outlined(s), true)
	s.eq("place of the box", s.node("NameBox").get_global_rect(), place)
	s.key(KEY_TAB)
	s.eq("focus on the form again", _is_outlined(s), false)
	return s.finish()


func _is_outlined(s: Show) -> bool:
	var area: ScrollContainer = s.node("QuestionArea")
	return area.draw_focus_border and area.get_theme_stylebox("focus") is StyleBoxFlat


func test_tab_follows_the_kind_of_the_linked_trait() -> String:
	var s := Show.new(Data.at("linked"))
	var kinds := s.node("KindChoice").get_children()
	var last := s.after_form()
	_tab_round(s, kinds + last)
	s.choose("KindChoice", "character")
	_tab_round(s, kinds + [s.node("NameBox")] + s.node("DispositionChoice").get_children() + last)
	s.choose("KindChoice", "resource")
	_tab_round(s, kinds + [s.node("NameBox"), s.node("StationaryBox")] + last)
	s.choose("KindChoice", "skill")
	_tab_round(s, kinds + [s.node("NameBox")] + last)
	return s.finish()


func test_arrows_space_and_enter_on_choices() -> String:
	var s := Show.new(Data.at("entry_2"))
	var radios := s.node("KindChoice").get_children()
	s.key(KEY_UP)
	s.eq("stops at the first", s.focus(), radios[0])
	s.key(KEY_DOWN)
	s.eq("Down", s.focus(), radios[1])
	s.key(KEY_DOWN)
	s.eq("stops at the last", s.focus(), radios[1])
	s.eq("moving chooses nothing", s.held()["KindChoice"], [])
	s.key(KEY_SPACE)
	s.eq("Space", [s.held()["KindChoice"], s.focus()], [["encounter"], radios[1]])
	s.key(KEY_UP)
	s.key(KEY_ENTER)
	s.eq("Enter", [s.held()["KindChoice"], s.focus()], [["experiment"], radios[0]])
	var problems := s.finish()

	s = Show.new(Data.at("resource_1"))
	s.node("StationaryBox").grab_focus()
	s.key(KEY_SPACE)
	s.eq("Space ticks", s.held()["StationaryBox"], true)
	s.key(KEY_ENTER)
	s.eq("Enter unticks", s.held()["StationaryBox"], false)
	return problems + s.finish()


func test_esc_does_nothing() -> String:
	var s := Show.new(Data.at("entry_2"))
	s.choose("KindChoice", "encounter")
	s.type("WritingBox", "A lamp")
	s.type("NameBox", "Harbour")
	var before := s.held()
	for part: Control in s.node("KindChoice").get_children() + [s.node("WritingBox"),
			s.node("NameBox"), s.node("SendButton"), s.node("QuestionArea")]:
		part.grab_focus()
		s.key(KEY_ESCAPE)
		s.eq("focus after Esc", s.focus(), part)
	s.eq("what was typed stays", [s.held(), s.open()], [before, "entry_2"])
	s.type("NameBox", "s")
	s.eq("typing goes on", s.text("NameBox"), "Harbours")
	return s.finish()


func test_keys_scroll_the_question_area() -> String:
	var s := Show.new(Data.full(), Data.LIMITS, Vector2(1024, 400))
	await s.frames()
	var area: ScrollContainer = s.node("QuestionArea")
	var bar := area.get_v_scroll_bar()
	var bottom := int(bar.max_value - bar.page)
	s.eq("more than it shows", bottom > 40, true)
	s.eq("opens at the top", area.scroll_vertical, 0)
	s.key(KEY_DOWN)
	s.eq("Down", area.scroll_vertical, 40)
	s.key(KEY_END)
	s.eq("End", area.scroll_vertical, bottom)
	s.key(KEY_HOME)
	s.eq("Home", [area.scroll_vertical, s.focus()], [0, area])
	return s.finish()


## Case 74 in the lowest place the screen can have, with a line about a failed save
## above it: every control that Tab reaches is outlined and in view inside its area.
func test_case_74_every_control_is_in_view_and_esc_does_nothing() -> String:
	var problems := ""
	for id: String in Data.IDS + ["review"]:
		var session := Data.full()
		session.go(id)
		var s := Show.new(session, Data.LIMITS, Vector2(1004, 492), true)
		var box := "WritingBox" if s.node("WritingBox") != null else "NameBox"
		if id != "review":
			s.type(box, "x")
			s.press(s.row(id))
		var before := [s.held(), s.c.draft(), s.lines(s.screen)]
		await s.frames()
		var first := s.focus()
		var reached := 0
		for back: bool in [false, true]:
			for i in 60:
				await s.frames()
				_seen(s, "%s, Shift %s, stop %d" % [id, back, i])
				var here := s.focus()
				s.key(KEY_ESCAPE)
				s.eq("focus after Esc at " + id, s.focus(), here)
				s.key(KEY_TAB, {"shift_pressed": back})
				reached += 1
				if s.focus() == first:
					break
			s.eq("round again at " + id, s.focus(), first)
		s.eq("all were reached at " + id, reached >= 2 * s.after_form().size(), true)
		s.eq("nothing changed at " + id, [s.held(), s.c.draft(), s.lines(s.screen)], before)
		s.eq("no signal at " + id, [s.kept, s.opened, s.begun], [[], [], []])
		problems += s.finish()
	return problems


func _seen(s: Show, place: String) -> void:
	var control := s.focus()
	s.eq("a visible outline: " + place, control.has_focus(true), true)
	var rect := control.get_global_rect()
	s.eq("in the window: " + place, s.screen.get_global_rect().intersects(rect), true)
	if control is ScrollContainer:
		var outline := control.get_theme_stylebox("focus")
		s.eq("the area is outlined: " + place,
				control.draw_focus_border and outline is StyleBoxFlat, true)
		return
	for area: String in ["QuestionArea", "AnswerList"]:
		if not s.node(area).is_ancestor_of(control):
			continue
		var seen := s.node(area).get_global_rect()
		# What is taller than its area shows its top.
		var is_seen := seen.encloses(rect)
		if rect.size.y + 2 * AnswerList.BORDER * 2 > seen.size.y:
			is_seen = rect.position.y >= seen.position.y \
					and rect.position.y <= seen.position.y + AnswerList.BORDER * 2
		s.eq("in view: %s, %s in %s" % [place, rect, seen], is_seen, true)


## Up and Down stay among the rows, and "Keep" and "Back" are not joined by them.
func test_arrows_on_the_rows_and_on_back() -> String:
	var s := Show.new(Data.at("character_2"))
	var rows := s.rows()
	s.eq("rows", rows.size(), 4)
	rows[0].grab_focus()
	for want: int in [1, 2, 3, 3]:
		s.key(KEY_DOWN)
		s.eq("Down", s.focus(), rows[want])
	for want: int in [2, 1, 0, 0]:
		s.key(KEY_UP)
		s.eq("Up", s.focus(), rows[want])
	for part: String in ["SendButton", "BackButton"]:
		s.node(part).grab_focus()
		for code: Key in [KEY_UP, KEY_DOWN]:
			s.key(code)
			s.eq("an arrow on " + part, s.focus(), s.node(part))
	return s.finish()


func test_holding_a_key_on_back_or_a_row_opens_one_question() -> String:
	var s := Show.new(Data.full())
	for code: Key in [KEY_ENTER, KEY_SPACE]:
		var letter := {"unicode": 32} if code == KEY_SPACE else {}
		s.opened.clear()
		s.press(s.row("skill_1"))
		s.node("BackButton").grab_focus()
		s.hold(code, letter)
		s.eq("Back", [s.opened, s.open()], [["skill_1", "character_3"], "character_3"])
		s.eq("nothing is typed", s.text("NameBox"), "Pim")
		s.row("concept").grab_focus()
		s.hold(code, letter)
		s.eq("a row", [s.opened.size(), s.open(), s.text("WritingBox")],
				[3, "concept", Data.CONCEPT])
		# The first control is a box in which Enter and Space type.
		s.row("concept").grab_focus()
		s.hold(code, letter)
		s.eq("the row of the open question", [s.opened.size(), s.focus(), s.text("WritingBox")],
				[3, s.node("WritingBox"), Data.CONCEPT])
		s.row("entry_2").grab_focus()
		s.hold(code, letter)
		s.eq("a row that leads to a choice", [s.opened.size(), s.held()["KindChoice"]],
				[4, ["experiment"]])
	s.eq("nothing was answered", [s.kept, s.begun], [[], []])
	return s.finish()


## With the button as well as from the name box.
func test_the_enter_of_the_last_entry_does_not_go_back() -> String:
	for by_button: bool in [true, false]:
		var s := Show.new(Data.at("entry_4"))
		s.fill(Data.DRAFT_ROW_22["answers"]["entry_4"])
		s.node("SendButton" if by_button else "NameBox").grab_focus()
		s.hold(KEY_ENTER)
		s.eq("the look over", [s.open(), s.focus(), s.kept.size(), s.begun, s.opened],
				["review", s.node("QuestionArea"), 1, [], []])
		var problems := s.finish()
		if problems != "":
			return problems
	return ""


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
