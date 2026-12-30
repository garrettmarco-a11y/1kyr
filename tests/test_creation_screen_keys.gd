extends RefCounted
## The creation screen by keyboard: case 73 of hub/specs/play-screen.md, section
## 13.2, and the parts of 18.8 that are there without BackButton, TraitArea and
## AnswerList.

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
	_tab_round(s, [s.node("QuestionArea"), s.node("SendButton")])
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
		_tab_round(s, controls + [s.node("SendButton"), s.node("QuestionArea")])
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
	var last := [s.node("SendButton"), s.node("QuestionArea")]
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


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
