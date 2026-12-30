extends RefCounted
## Cases 30 and 90 of hub/specs/play-screen.md, section 13.2: the areas at the
## smallest and the launch size, with names and entries as long as they can be,
## without a space in them; and the same under the longest line about a failed save.
## Also the sizes of text in 2.1.

const Shared := preload("res://tests/test_play_screen.gd")
const WRITE_ENCOUNTER := Shared.WRITE_ENCOUNTER
const SIZES: Array[Vector2] = [Vector2(1024, 600), Vector2(1280, 720)]
const SMALLEST_TEXT := 14

var _script_errors := Shared.Errors.new()
var _name := "W".repeat(Balance.TRAIT_NAME_MAX_LENGTH)
var _text := "W".repeat(Balance.ENTRY_TEXT_MAX_LENGTH)


## A wizard who has only long names and texts.
func _long_wizard() -> Dictionary:
	var wizard := Shared.ritual_wizard()
	wizard["concept"] = _text
	for list: String in ["characters", "skills", "resources", "traditions", "relationships", "projects"]:
		for item: Dictionary in wizard[list]:
			item["name"] = _name
			for entry: Dictionary in item.get("entries", []):
				entry["text"] = _text
	return wizard


func _measure(p: Shared.Play, areas: Array, when: String) -> void:
	for size: Vector2 in SIZES:
		p.screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
		p.screen.size = size
		await p.frame()
		await p.frame()
		var place := "%s at %s" % [when, size]
		var window := Rect2(Vector2.ZERO, size)
		for i: int in areas.size():
			var area: Control = p.node(areas[i])
			var rect := area.get_global_rect()
			p.eq("%s is in the window %s: %s" % [areas[i], place, rect],
					window.encloses(rect) and rect.size.x > 0 and rect.size.y > 0, true)
			for other: String in areas.slice(i + 1):
				p.eq("%s overlaps %s %s" % [areas[i], other, place],
						rect.intersects(p.node(other).get_global_rect()), false)
			_measure_inside(p, area, rect, place)
			if areas[i] == "SaveLine":
				_measure_text(p, area, place)
				p.eq("at most two lines %s" % place, area.get_line_count() <= 2, true)
		var left := p.node(areas[-2]).get_global_rect().size.x
		var right := p.node("RecordSheet").get_global_rect().size.x
		p.eq("the columns are equal %s" % place, absf(left - right) <= 1.0, true)


func _measure_inside(p: Shared.Play, parent: Node, area: Rect2, place: String) -> void:
	for child: Node in parent.get_children():
		if not child is Control or not child.is_visible_in_tree():
			continue
		var rect: Rect2 = child.get_global_rect()
		if rect.position.x < area.position.x - 0.5 or rect.end.x > area.end.x + 0.5:
			p.problems.append("%s sticks out %s: %s of %s" % [child, place, rect, area])
		if child is Label or child is Button or child is LineEdit or child is TextEdit:
			p.eq("size of the text of %s" % child,
					child.get_theme_font_size("font_size") >= SMALLEST_TEXT, true)
		if child is Label or child is Button:
			_measure_text(p, child, place)
		if child is TextEdit:
			var bar: HScrollBar = child.get_h_scroll_bar()
			p.eq("%s scrolls sideways %s" % [child.name, place],
					bar.visible and bar.max_value > bar.page, false)
		_measure_inside(p, child, area, place)


## A control may be narrow enough while its text is not.
func _measure_text(p: Shared.Play, shown: Control, place: String) -> void:
	if shown.autowrap_mode == TextServer.AUTOWRAP_OFF:
		p.eq("\"%s\" fits %s" % [shown.text, place],
				shown.get_combined_minimum_size().x <= shown.size.x, true)
		return
	var frame := shown.get_theme_stylebox("normal").get_minimum_size().x
	var width := _wrapped_width(shown, shown.size.x - frame)
	p.eq("\"%s\", %s wide, fits in %s %s" % [shown.text.left(20), width, shown.size.x - frame, place],
			width <= shown.size.x - frame + 0.5, true)
	if shown is Label:
		p.eq("all lines of \"%s\" are shown %s" % [shown.text.left(20), place],
				shown.get_visible_line_count(), shown.get_line_count())


## The width of the longest line, when the text is wrapped to a width in the way
## the control wraps it. A word that is not broken makes it wider than that.
func _wrapped_width(shown: Control, width: float) -> float:
	var breaks := TextServer.BREAK_MANDATORY | TextServer.BREAK_TRIM_EDGE_SPACES
	match shown.autowrap_mode:
		TextServer.AUTOWRAP_ARBITRARY:
			breaks |= TextServer.BREAK_GRAPHEME_BOUND
		TextServer.AUTOWRAP_WORD:
			breaks |= TextServer.BREAK_WORD_BOUND
		TextServer.AUTOWRAP_WORD_SMART:
			breaks |= TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	# A label wraps each of its paragraphs by itself, a button all of them at once.
	var widest := 0.0
	for text: String in shown.text.split("\n") if shown is Label else [shown.text]:
		widest = maxf(widest, shown.get_theme_font("font").get_multiline_string_size(text,
				HORIZONTAL_ALIGNMENT_LEFT, width, shown.get_theme_font_size("font_size"),
				-1, breaks).x)
	return widest


func test_case_30_every_state_at_both_sizes() -> String:
	return await _every_state(false)


func test_case_90_the_same_with_the_longest_save_line() -> String:
	return await _every_state(true)


## Also LeaveQuestion if saving fails.
func _every_state(saving_fails: bool) -> String:
	var above := ["TopBar", "SaveLine"] if saving_fails else ["TopBar"]
	var playing := above + ["RollArea", "PromptArea", "RequestArea", "RecordSheet"]
	var steps := [
		{"kind": "check_skill"},
		{"kind": "create_character"},
		{"kind": "gain_resource"},
		{"kind": "lose_entry"},
		{"kind": "condition", "when": "project_completed", "steps": [{"kind": "gain_skill"}]},
		WRITE_ENCOUNTER,
		{"kind": "lose_container", "container_kind": "relationship"},
		{"kind": "lose_container", "container_kind": "relationship"},
		{"kind": "lose_container", "container_kind": "relationship"},
	]
	var p := Shared.Play.new(Shared.one_prompt([[WRITE_ENCOUNTER], steps], _long_wizard()))
	if saving_fails:
		# Another program changes the file, and the next action finds that out.
		p.disk.write("game.sav", PackedByteArray([1, 2, 3]))
		p.press("AgeButton")
		p.pick("dana")
		var longest := ""
		for line: String in [StartWording.save_failure_line("save_failed", true),
				StartWording.save_failure_line("save_failed", false),
				StartWording.save_failure_line("save_changed", true)]:
			longest = line if line.length() > longest.length() else longest
		p.eq("SaveLine", p.lines("TopBar").size() == 3 and p.node("SaveLine").text == longest, true)
	await _measure(p, playing, "ready to roll")
	p.press("AgeButton")
	await _measure(p, playing, "who died of age")
	p.pick("none")
	for turn in 2:
		p.press("RollButton")
		var requests := 0
		while p.screen.game.state() == "answering" and p.problems.is_empty() and requests < 40:
			var kind: String = p.screen.game.request()["kind"]
			await _measure(p, playing, "during " + kind)
			requests += 1
			match kind:
				"write_entry":
					p.node("WritingBox").text = _text
					await _measure(p, playing, "with a long text")
					p.press("SendButton")
				"create_trait", "create_character":
					p.node("NameBox").text = _name
					p.press("SendButton")
					await _measure(p, playing, "after a refusal of " + kind)
					for choice: String in ["TypeChoice", "DispositionChoice"]:
						if p.node(choice) != null:
							p.press_button(p.node(choice).get_child(0))
					p.press("SendButton")
				"place_entry":
					if p.node("NameBox") != null:
						p.new_place(_name)
					else:
						p.press_button(p.options()[0])
				"give_up_container":
					p.press_button(p.options()[0])
					if p.node("EndGameButton") != null:
						await _measure(p, playing, "at the warning")
						p.press("EndGameButton")
				_:
					p.press_button(p.options()[0])
		if p.screen.game.state() == "ready_to_roll":
			await _measure(p, playing, "after a turn")
	p.eq("state", p.screen.game.state(), "game_over")
	if not p.problems.is_empty():
		return p.finish()
	await _measure_end(p, above, "EndArea", ["HistoryList", "StartOverButton"])
	if saving_fails:
		p.press("StartOverButton")
		await _measure_end(p, above, "LeaveQuestion", ["QuestionText", "GoBackButton", "LeaveButton"])
		p.press("GoBackButton")
		await _measure_end(p, above, "EndArea", ["HistoryList", "StartOverButton"])
	return p.finish()


func _measure_end(p: Shared.Play, above: Array, area: String, parts: Array) -> void:
	await _measure(p, above + [area, "RecordSheet"], "at the end in " + area)
	# At both sizes, for _measure() leaves the screen at the larger one.
	for size: Vector2 in SIZES:
		p.screen.size = size
		await p.frame()
		await p.frame()
		var whole := p.node(area).get_global_rect()
		for part: String in parts:
			p.eq("%s is in view at %s" % [part, size],
					whole.encloses(p.node(part).get_global_rect()), true)


## Only a text with a word that is too long is broken inside its words.
func test_options_break_only_words_that_are_too_long() -> String:
	var give_up := {"kind": "lose_container", "container_kind": "relationship"}
	for long: bool in [false, true]:
		var wizard := Shared.ritual_wizard()
		if long:
			wizard["relationships"][0]["entries"][0]["text"] = _text
		var p := Shared.Play.new(Shared.one_prompt([[give_up]], wizard))
		p.press("RollButton")
		await _measure(p, ["RequestArea", "RecordSheet"], "with long = %s" % long)
		var first: Button = p.options()[0]
		p.eq("broken at any letter, long = %s" % long,
				first.autowrap_mode == TextServer.AUTOWRAP_ARBITRARY, long)
		if long:
			var line := first.get_theme_font("font").get_height(first.get_theme_font_size("font_size"))
			p.eq("the whole entry is shown", first.size.y > 10 * line, true)
		if not p.problems.is_empty():
			return p.finish()
		p.finish()
	return ""


func test_shares_of_the_left_column() -> String:
	var p := Shared.rolled([WRITE_ENCOUNTER])
	p.screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.screen.size = SIZES[1]
	await p.frame()
	await p.frame()
	var prompt := p.node("PromptArea").size.y
	var request := p.node("RequestArea").size.y
	p.eq("45 to 55", absf(prompt / (prompt + request) - 0.45) < 0.01, true)
	p.eq("four lines to write in", p.node("WritingBox").get_visible_line_count() in [4, 5], true)
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
