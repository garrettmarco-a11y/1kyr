extends RefCounted
## The keyboard and refused answers at every question of a succession, by
## hub/specs/play-screen.md, sections 7.4 and 23.5, in the request area alone: cases 113 to
## 115 and 134 of section 13.2, as far as they need no rules. PromptArea and RecordSheet
## are left out of the way Tab goes.

const Questions := preload("res://tests/test_request_area_succession.gd")

var _script_errors := Questions.Errors.new()


## Tab and Shift+Tab, all the way round.
func test_tab_goes_through_the_controls_and_round() -> String:
	var a := Questions.Asked.new()
	for question: Dictionary in Questions.every():
		a.ask(question)
		var controls := a.area.controls()
		var want: Array = a.order_of(controls)
		a.eq("first, " + question["name"], a.focus(), controls[0])
		for back: bool in [false, true]:
			var found := [a.focus()]
			for i: int in controls.size():
				a.key(KEY_TAB, {"shift_pressed": back})
				found.append(a.focus())
			var order := want + [want[0]]
			if back:
				order.reverse()
			a.eq("Tab, back %s, %s" % [back, question["name"]], a.order_of(found), order)
		a.eq("a Tab typed nothing", a.filled_in().filter(func(value: Variant) -> bool:
			return value is String and value != ""), [])
	a.eq("nothing was sent", a.answers, [])
	return a.finish()


func test_up_and_down_stop_at_the_ends() -> String:
	var a := Questions.Asked.new()
	for question: Dictionary in Questions.every():
		a.ask(question)
		var groups := [a.options()]
		if a.node("TypeChoice") != null:
			groups.append(a.node("TypeChoice").get_children())
		for control: Control in a.area.controls():
			if control.name in ["NameBox", "WritingBox", "SendButton"]:
				groups.append([control])
		for group: Array in groups:
			if group.is_empty():
				continue
			group[0].grab_focus()
			a.key(KEY_UP)
			a.eq("Up at the first, " + question["name"], a.focus(), group[0])
			for i: int in range(1, group.size()):
				a.key(KEY_DOWN)
				a.eq("Down, " + question["name"], a.focus(), group[i])
			a.key(KEY_DOWN)
			a.eq("Down at the last, " + question["name"], a.focus(), group[-1])
			for i: int in range(group.size() - 2, -1, -1):
				a.key(KEY_UP)
				a.eq("Up, " + question["name"], a.focus(), group[i])
	a.eq("nothing was sent", a.answers, [])
	return a.finish()


## Enter, Space and Ctrl+Enter on the buttons, and Esc everywhere.
func test_the_other_keys() -> String:
	var a := Questions.Asked.new()
	for question: Dictionary in Questions.every():
		a.ask(question)
		var when: String = ", " + question["name"]
		var before := a.filled_in()
		for control: Control in a.area.controls():
			control.grab_focus()
			a.key(KEY_ESCAPE)
			a.eq("focus after Esc" + when, a.focus(), control)
		a.eq("Esc" + when, [a.answers, a.filled_in()], [[], before])
		for button: Button in a.options():
			button.grab_focus()
			var answer: String = button.get_meta("answer")
			for how: Array in [[KEY_ENTER, false], [KEY_SPACE, false], [KEY_ENTER, true]]:
				a.key(how[0], {"ctrl_pressed": how[1]})
			a.key(KEY_ENTER, {"echo": true})
			a.eq("on an option" + when, a.answers, [answer, answer, answer])
			a.answers.clear()
		if a.node("TypeChoice") != null:
			for button: Button in a.node("TypeChoice").get_children():
				button.grab_focus()
				a.key(KEY_SPACE if button.text == "Mundane" else KEY_ENTER)
				a.eq("chosen" + when, [button.button_pressed, a.answers], [true, []])
		if a.node("SendButton") != null:
			a.node("SendButton").grab_focus()
			for how: Array in [[KEY_ENTER, false], [KEY_SPACE, false], [KEY_ENTER, true]]:
				a.key(how[0], {"ctrl_pressed": how[1]})
			a.eq("on SendButton" + when, a.answers.size(), 3)
			a.answers.clear()
	return a.finish()


## In WritingBox Enter is a new line and Ctrl+Enter sends; in NameBox both send.
func test_enter_in_the_boxes() -> String:
	var a := Questions.Asked.new()
	for question: Dictionary in Questions.every():
		a.ask(question)
		a.answers.clear()
		var when: String = ", " + question["name"]
		if a.node("WritingBox") != null:
			a.type("One ")
			a.key(KEY_ENTER)
			a.type("two")
			a.eq("Enter" + when, a.answers, [])
			a.key(KEY_ENTER, {"ctrl_pressed": true})
			a.key(KEY_ENTER, {"ctrl_pressed": true, "echo": true})
			a.eq("Ctrl+Enter" + when, a.answers, ["One \ntwo"])
			a.eq("the text stays" + when, a.node("WritingBox").text, "One \ntwo")
		elif a.node("NameBox") != null:
			a.node("NameBox").grab_focus()
			a.type("A b")
			a.key(KEY_ENTER)
			a.key(KEY_ENTER, {"ctrl_pressed": true})
			a.eq("Enter" + when, a.answers.map(func(answer: Dictionary) -> String: return answer["name"]),
					["A b", "A b"])
	return a.finish()


## Cases 113 to 115: what the rules say about each answer is given here by hand.
func test_cases_113_to_115_a_refused_answer_changes_nothing() -> String:
	var a := Questions.Asked.new(Vector2(496, 140))
	var too_long_name := "That name is too long. The limit is 80 characters."
	var too_long_text := "That is too long. The limit is 500 characters."
	for question: Dictionary in Questions.every():
		var rows := []
		match question["request"]["kind"]:
			"create_trait":
				rows = [["", "empty_name", "Give it a name first."],
					["   ", "empty_name", "Give it a name first."],
					["n".repeat(81), "name_too_long", too_long_name]]
				if question["request"]["type"] == "":
					rows.append(["Hum", "bad_value", "Choose Mundane or Magical."])
			"write_entry":
				rows = [["", "empty_text", "Write something first."],
					["   ", "empty_text", "Write something first."],
					["n".repeat(501), "text_too_long", too_long_text]]
			"place_entry":
				rows = [["", "empty_name", "Give it a name first."],
					["n".repeat(81), "name_too_long", too_long_name]]
		for row: Array in rows:
			for by_button: bool in [true, false]:
				a.ask(question)
				await a.scrolled()
				await _refuse(a, question, row, by_button)
				if not a.problems.is_empty():
					return a.finish()
	return a.finish()


func _refuse(a: Questions.Asked, question: Dictionary, row: Array, by_button: bool) -> void:
	var when := ", %s, \"%s\", by button %s" % [question["name"], row[0].left(5), by_button]
	var box := a.node("WritingBox") if a.node("WritingBox") != null else a.node("NameBox")
	box.grab_focus()
	# Typed at once: the keys have tests of their own.
	box.text = row[0]
	if row[1] != "bad_value" and a.node("TypeChoice") != null:
		a.press(a.node("TypeChoice").get_child(1))
	var sender: Control = a.node("SendButton") if by_button else box
	sender.grab_focus()
	a.answers.clear()
	a.key(KEY_ENTER, {"ctrl_pressed": box is TextEdit and not by_button})
	a.eq("sent" + when, a.answers.size(), 1)
	var before := a.filled_in()
	var standing := a.standing_texts()
	a.area.show_error(Wording.refusal_line(row[1], question["request"]["kind"], Questions.LIMITS))
	await a.frame()
	a.area.scroll_to_error()
	await a.frame()
	a.eq("ErrorLine" + when, a.node("ErrorLine").text, "Not accepted: " + row[2])
	a.eq("ErrorLine is in view" + when, a.area.get_global_rect().grow(0.5).encloses(
			a.node("ErrorLine").get_global_rect()), true)
	a.eq("what was typed and chosen" + when, a.filled_in(), before)
	a.eq("all of the text" + when, box.text, row[0])
	a.eq("focus" + when, a.focus(), sender)
	a.eq("SuccessionArea" + when, a.standing_texts(), standing)
	a.eq("the question" + when, a.node("QuestionHeading").text, question["want"]["heading"])
	if row[0].length() == 501:
		a.eq("the count" + when, a.node("CharacterCount").text, "501 of 500 characters: 1 too many")


## No option can be refused with the controls. If one is, nothing moves either.
func test_an_error_line_under_options() -> String:
	var a := Questions.Asked.new()
	for question: Dictionary in Questions.every():
		if question["want"]["options"].size() < 2:
			continue
		a.ask(question)
		a.key(KEY_DOWN)
		var second := a.focus()
		var parts := a.named()
		a.area.show_error("Not accepted: That cannot be done now.")
		a.eq("focus, " + question["name"], [a.focus(), second], [second, a.options()[1]])
		a.eq("parts, " + question["name"], a.named(), parts)
	return a.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
