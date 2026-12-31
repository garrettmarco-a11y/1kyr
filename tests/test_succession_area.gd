extends RefCounted
## SuccessionArea by itself: its texts, that they are replaced, and its size, by
## hub/specs/play-screen.md, sections 23.2 and 23.3. The lines and requests are written by
## hand. Case numbers are those of section 13.2.

const Questions := preload("res://tests/test_request_area_succession.gd")
const NAMES := ["WhoLine", "HowLine", "NowLine", "StepLine"]
## The widths of the left column at 1024 x 600 and 1280 x 720.
const WIDTHS := [496.0, 624.0]

var _script_errors := Questions.Errors.new()


func _death(cause: Dictionary = {}, prompt: int = 5, entry: int = 2) -> Dictionary:
	return Questions._death(prompt, entry, cause)


func _request(step: int) -> Dictionary:
	return Questions._request("keep_project", step, [])


func _line(first: String, second: String, cause: Dictionary = {}) -> Array:
	return [Questions._wizard(first, _death(cause)), Questions._wizard(second)]


## Cases 95, 97, 98 and 110: both deaths, a cost inside a choice, a wizard with and without
## a name, and a second succession. One area shows them all, one after the other.
func test_the_four_texts() -> String:
	var a := Questions.Asked.new()
	var asked := "Prompt 5, second entry asked for a cost: %s. Nothing was left that could pay it."
	var third := [Questions._wizard("", _death()), Questions._wizard("Wren", _death({}, 7, 4)),
			Questions._wizard("Orla")]
	var rows := [
		[_line("", "Wren", Questions.COST), 2, ["The first wizard has died.",
			asked % "lose a Resource", "You are now Wren.", "Succession, step 2 of 5: Skills"]],
		[_line("Ines Marlow", "Pim", Questions.CHOICE_COST), 3, ["Ines Marlow has died.",
			asked % "check a Skill or lose a Resource", "You are now Pim.",
			"Succession, step 3 of 5: Relationships"]],
		[_line("", "Wren"), 4, ["The first wizard has died.", "Prompt 5, second entry said that you die.",
			"You are now Wren.", "Succession, step 4 of 5: Projects"]],
		[third, 5, ["Wren has died.", "Prompt 7, entry 4 said that you die.", "You are now Orla.",
			"Succession, step 5 of 5: The price"]],
	]
	for row: Array in rows:
		var before: Array = row.duplicate(true)
		a.standing.show_succession(row[0], _request(row[1]))
		a.eq("step %d" % row[1], a.standing_texts(), row[2])
		a.eq("what was passed in", row, before)
	return a.finish()


## Case 112, and other names that a format or a label might take for its own.
func test_case_112_names_come_out_as_typed() -> String:
	var a := Questions.Asked.new()
	for name: String in ["[b]Wren[/b]", "%s", "100% %d", "{0}", "\"W\" \\n", "WHO_LINE"]:
		a.standing.show_succession(_line(name, name, Questions.COST), _request(2))
		a.eq(name, a.standing_texts(), [name + " has died.", Questions.HOW_11,
				"You are now " + name + ".", Questions.STEP_2])
	return a.finish()


## The four are the only texts, in this order, each a label under the one before; the first
## is a heading, and the border is that of the step marked "Now".
func test_its_parts() -> String:
	var a := Questions.Asked.new()
	a.eq("before anything is shown", a.standing_texts(), ["", "", "", ""])
	for i: int in 2:
		a.standing.show_succession(_line("", "Wren"), _request(2 + i))
		await a.frame()
		await a.frame()
		var labels := a.standing.find_children("*", "Label", true, false)
		a.eq("names", labels.map(func(label: Label) -> String: return label.name), NAMES)
		a.eq("sizes", labels.map(func(label: Label) -> int: return label.get_theme_font_size("font_size")),
				[RecordSheet.HEADING_SIZE, 16, 16, 16])
		for at: int in range(1, 4):
			a.eq("%s is below" % NAMES[at],
					labels[at].global_position.y >= labels[at - 1].get_global_rect().end.y, true)
	var box: StyleBoxFlat = a.standing.get_theme_stylebox("panel")
	a.eq("border", [box.border_color, box.border_width_top, box.border_width_left, box.draw_center],
			[PromptArea.BORDER_COLOR, PromptArea.BORDER, PromptArea.BORDER, false])
	return a.finish()


func test_nothing_in_it_takes_the_focus() -> String:
	var a := Questions.Asked.new()
	a.ask(Questions.ten()[0])
	var found: Array = [a.standing] + a.standing.find_children("*", "Control", true, false)
	for control: Control in found:
		a.eq("%s" % control.name, control.focus_mode, Control.FOCUS_NONE)
		a.eq("%s does not scroll" % control.name, control is ScrollContainer, false)
	var before := a.focus()
	a.standing.show_succession(_line("", "Wren"), _request(3))
	a.eq("the focus stays", a.focus(), before)
	return a.finish()


## Case 133: usual names, 80 letters without a space, and 80 times the letter W. All of
## the four texts is seen, and the area is exactly as tall as they need, also after a
## longer text.
func test_case_133_every_text_is_whole_at_both_widths() -> String:
	var letters := "abcdefghijklmnopqrst".repeat(4)
	var problems := ""
	for width: float in WIDTHS:
		var a := Questions.Asked.new(Vector2(width, 319))
		var heights := []
		for names: Array in [["", "Wren"], [letters, letters], ["W".repeat(80), "W".repeat(80)], ["", "Wren"]]:
			a.standing.show_succession(_line(names[0], names[1], Questions.COST), _request(2))
			await a.frame()
			await a.frame()
			var area := a.standing.get_global_rect()
			var when := " at %s with \"%s\"" % [width, names[1].left(8)]
			a.eq("width" + when, area.size.x, width)
			a.eq("height" + when, area.size.y, a.standing.get_combined_minimum_size().y)
			for node_name: String in NAMES:
				var label: Label = a.standing.find_child(node_name, true, false)
				a.eq("%s is inside%s" % [node_name, when], area.encloses(label.get_global_rect()), true)
				a.eq("%s is whole%s" % [node_name, when], label.get_visible_line_count(),
						label.get_line_count())
				var widest := 0.0
				for i: int in label.text.length():
					widest = maxf(widest, label.get_character_bounds(i).end.x)
				a.eq("%s is as wide as its area%s" % [node_name, when], widest <= label.size.x + 0.5, true)
			heights.append(area.size.y)
		a.eq("longer names need more", heights[0] < heights[1] and heights[1] < heights[2], true)
		a.eq("no room is left of a longer text", heights[3], heights[0])
		problems += a.finish()
	return problems


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
