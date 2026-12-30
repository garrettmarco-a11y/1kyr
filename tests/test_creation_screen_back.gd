extends RefCounted
## Going back in creation, and the answers and traits beside the question: cases 57,
## 58, 64 to 68, 70 and 72 of hub/specs/play-screen.md, section 13.2, as far as the
## creation screen by itself can show them. The draft of the Creation is read in place
## of the saved file, and "unchanged" means the same draft and no signal.

const Shared := preload("res://tests/test_creation_screen.gd")
const Data := preload("res://tests/test_creation_data.gd")
const Lists := preload("res://tests/test_answer_list.gd")
const Traits11 := preload("res://tests/test_trait_area.gd")
const Show := Shared.Show

const REREAD := "Your starting entries were not changed. Read them again in case they mention what you changed."
const BACK_NOTE := "Going back drops what you have typed here and not kept."

var _script_errors := Shared.Errors.new()


## Every row of the list, also those that are only text.
func _rows(s: Show) -> Array:
	return s.lines(s.node("AnswerList"))


## The texts of the rows that have a border.
static func _bordered(s: Show) -> Array:
	var found := []
	for framed: Node in s.node("AnswerList").find_children("*", "PanelContainer", true, false):
		if framed.get_theme_stylebox("panel").border_color == AnswerList.BORDER_COLOR:
			found.append(framed.get_child(0).text)
	return found


static func _has_reread_line(s: Show, when: String, want: bool) -> void:
	s.eq("RereadLine " + when, s.node("RereadLine") != null, want)
	s.eq("reread_entries " + when, s.screen.reread_entries, want)
	if want and s.node("RereadLine") != null:
		s.eq("its words " + when, s.text("RereadLine"), REREAD)
		s.eq("it is first " + when, s.node("RereadLine").get_index(), 0)


func _signals(s: Show) -> Array:
	return [s.kept.size(), s.begun.size(), s.numbers.size(), s.opened.size()]


## Everything that can be read on the screen.
func _everything(s: Show) -> Dictionary:
	return {
		"open": s.open(), "number": s.screen.question_number(), "lines": s.lines(s.screen),
		"parts": s.parts(), "form": s.held(), "bordered": _bordered(s),
		"focus": _place(s, s.focus()),
		"reread": s.node("RereadLine") != null, "value": s.screen.reread_entries,
		"traits": s.node("TraitArea") != null, "reminder": s.node("Reminder") != null,
		"back": s.node("BackButton") != null, "note": s.node("BackNote") != null,
	}


## Which child of which child a control is, since Godot makes up most of the names.
func _place(s: Show, control: Node) -> Array:
	return [] if control == s.screen else _place(s, control.get_parent()) + [control.get_index()]


# --- A whole creation ---


## Carries out rows 1 to 22 with the controls, and calls after_row with the number of
## each.
static func carry_out_rows(s: Show, after_row: Callable = Callable()) -> void:
	for i: int in Data.ROWS.size():
		var number := i + 1
		var row: Dictionary = Data.ROWS[i]
		s.eq("open at row %d" % number, s.open(), row["at"])
		if row.has("to"):
			s.press(s.row(row["to"]))
		else:
			s.fill(row["say"])
			if row.has("error"):
				s.refused(Shared.NO_TYPE)
				s.eq("the name stays in row 6", s.text("NameBox"), "Read the Tide Tables")
			else:
				s.send()
		s.eq("open after row %d" % number, s.open(), row["then"])
		_has_reread_line(s, "after row %d" % number, number in [20, 21])
		if after_row.is_valid():
			after_row.call(number)
		match number:
			8:
				s.eq("the draft after row 8", s.c.draft(), Data.DRAFT_ROW_8)
			14:
				var traits := s.lines(s.node("TraitArea"))
				s.eq("heading and traits after row 14", traits.size(), 12)
				s.eq("the Ninth Table is there", "The Ninth Table - Magical" in traits, true)
			19:
				s.eq("the form after row 19", s.held(), {"KindChoice": ["resource"],
						"NameBox": "The Ninth Table", "StationaryBox": false})
			21:
				s.eq("the form after row 21", s.held(), {"KindChoice": ["experiment"],
						"WritingBox": Data.ROWS[15]["say"]["text"], "NameBox": "Make the Sums Hold"})
	s.eq("the draft after row 22", s.c.draft(), Data.DRAFT_ROW_22)


func test_cases_57_and_58_the_rows_of_section_12() -> String:
	var s := Show.new(Data.new_one(Shared.real_pack()))
	carry_out_rows(s)
	s.eq("signals", [s.kept.size(), s.opened], [19, ["linked", "entry_2"]])
	s.eq("the button", s.text("SendButton"), "Begin")
	s.send()
	s.eq("begun", s.begun,
			[{"error": "", "wizard": Data.WIZARD, "history": Data.STARTING_LINES}])
	# After "Begin" the screen does nothing more.
	var had := _signals(s)
	s.press(s.node("BackButton"))
	s.press(s.row("skill_1"))
	s.eq("signals after Begin", _signals(s), had)
	s.eq("shown after Begin", s.text("QuestionHeading"), "Your wizard")
	return s.finish()


func test_back_from_the_look_over_to_the_name() -> String:
	var s := Show.new(Data.full())
	var ids := Data.IDS.duplicate()
	ids.reverse()
	for i: int in ids.size():
		s.eq("BackNote", s.text("BackNote"), BACK_NOTE)
		s.press(s.node("BackButton"))
		s.eq("open after %d" % (i + 1), s.open(), ids[i])
		s.eq("the form of " + ids[i], s.held(),
				Shared.held_for(ids[i], Data.DRAFT_ROW_22["answers"][ids[i]]))
		s.eq("number", s.screen.question_number(), "Question %d of 17" % (17 - i))
		s.eq("row", _bordered(s), [Lists.FULL_ROWS[16 - i]])
	s.eq("Back at the name", [s.node("BackButton") == null, s.node("BackNote") == null], [true, true])
	s.eq("answers", s.c.draft()["answers"], Data.DRAFT_ROW_22["answers"])
	s.eq("signals", [s.opened, s.kept], [ids, []])
	return s.finish()


# --- The right column ---


func test_case_64_the_traits_beside_a_starting_entry() -> String:
	var window := Show.root().size
	Show.root().size = Vector2i(1280, 720)
	var s := Show.new(Data.at("entry_1"))
	await s.frames()
	s.eq("traits", s.lines(s.node("TraitArea")), [Traits11.HEADING] + Traits11.LINES)
	s.eq("reminder before", s.text("Reminder"), Traits11.REMINDER)
	s.type("WritingBox", "A lamp goes out.")
	for label: Label in s.node("TraitArea").find_children("*", "Label", true, false):
		_click(label.get_global_rect().get_center())
	s.eq("focus after the clicks", s.focus(), s.node("TraitArea"))
	s.eq("the clicks put nothing in", s.held(), {"WritingBox": "A lamp goes out.", "NameBox": ""})
	s.eq("reminder after", s.text("Reminder"), Traits11.REMINDER)
	s.type("NameBox", "The Night Shift")
	s.send()
	s.eq("accepted without a trait", s.open(), "entry_2")
	Show.root().size = window
	return s.finish()


func _click(place: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = place
		event.global_position = place
		Show.root().push_input(event, true)


## 18.1: only at a starting entry, above the answers, and made of the traits of now.
func test_the_traits_are_there_only_at_a_starting_entry() -> String:
	var s := Show.new(Data.full())
	for id: String in Data.IDS + ["linked", "entry_2", "entry_3"]:
		s.press(s.row(id))
		var is_entry := id.begins_with("entry")
		var right := s.node("RightColumn").get_children().map(
				func(part: Node) -> String: return part.text if part is Label else String(part.name))
		s.eq("right column at " + id, right,
				(["TraitArea", Traits11.REMINDER] if is_entry else [])
				+ ["Your answers so far", "AnswerList"])
	s.press(s.row("character_3"))
	s.retype("NameBox", "Oona")
	s.send()
	s.eq("none at the look over", [s.node("TraitArea") == null, s.node("Reminder") == null], [true, true])
	s.press(s.row("entry_1"))
	s.eq("the new name", "Oona - Magical, neutral, Heir" in s.lines(s.node("TraitArea")), true)
	return s.finish()


func test_case_65_the_rows_at_skill_3() -> String:
	var s := Show.new(Data.at("skill_3"))
	var want := Lists.FULL_ROWS.slice(0, 7)
	for label: String in Lists.LABELS.slice(7):
		want.append(label + ": not answered yet")
	s.eq("rows", _rows(s), want)
	s.eq("buttons", s.rows().map(func(b: Button) -> String: return b.get_meta("answer")),
			Data.IDS.slice(0, 8))
	s.eq("border", _bordered(s), ["Skill 3: not answered yet"])
	return s.finish()


# --- Opening another question ---


func test_case_66_back_and_forth() -> String:
	var s := Show.new(Data.at("skill_3"))
	var answers: Dictionary = s.c.draft()["answers"]
	s.type("NameBox", "Call F")
	s.eq("BackNote", s.text("BackNote"), BACK_NOTE)
	s.press(s.node("BackButton"))
	s.eq("skill_2", [s.open(), s.held(), s.focus()], ["skill_2",
			{"NameBox": "Lie to Inspectors", "TypeChoice": ["mundane"]}, s.node("NameBox")])
	s.eq("its row", s.row("skill_3").text, "Skill 3: not answered yet")
	s.press(s.row("skill_3"))
	s.eq("skill_3", [s.open(), s.held(), s.focus()],
			["skill_3", {"NameBox": "", "TypeChoice": []}, s.node("NameBox")])
	s.eq("answers", s.c.draft()["answers"], answers)
	s.press(s.row("name"))
	s.eq("Back at the name", s.node("BackButton"), null)
	return s.finish()


func test_case_67_the_row_of_the_open_question() -> String:
	var window := Show.root().size
	Show.root().size = Vector2i(1280, 720)
	var s := Show.new(Data.at("skill_3"))
	await s.frames()
	s.refused(Shared.NO_NAME)
	s.type("NameBox", "Call F")
	s.choose("TypeChoice", "magical")
	var before := _everything(s)
	before.erase("focus")
	var draft := s.c.draft()
	var had := _signals(s)
	var box := s.node("NameBox")
	for by_mouse: bool in [false, true]:
		s.node("SendButton").grab_focus()
		if by_mouse:
			_click(s.row("skill_3").get_global_rect().get_center())
		else:
			s.press(s.row("skill_3"))
		s.eq("focus, on the same box", s.focus(), box)
		var after := _everything(s)
		after.erase("focus")
		s.eq("the screen", after, before)
		s.eq("the draft and the signals", [s.c.draft(), _signals(s)], [draft, had])
	s.key(KEY_NONE, {"unicode": "o".unicode_at(0)})
	s.eq("typing goes on", s.text("NameBox").length(), 7)
	Show.root().size = window
	return s.finish()


func test_a_click_on_back_and_on_a_row() -> String:
	var window := Show.root().size
	Show.root().size = Vector2i(1280, 720)
	var s := Show.new(Data.at("skill_3"))
	await s.frames()
	_click(s.node("BackButton").get_global_rect().get_center())
	s.eq("Back", s.opened, ["skill_2"])
	await s.frames()
	_click(s.row("character_1").get_global_rect().get_center())
	s.eq("a row", [s.opened, s.text("NameBox")], [["skill_2", "character_1"], "Tomas Reik"])
	s.eq("focus", s.focus(), s.node("NameBox"))
	Show.root().size = window
	return s.finish()


func test_case_68_the_line_about_reading_again() -> String:
	var s := Show.new(Data.full())
	_has_reread_line(s, "at first", false)
	s.press(s.row("character_3"))
	s.retype("NameBox", "Oona")
	s.send()
	s.eq("the look over", s.open(), "review")
	_has_reread_line(s, "after the new name", true)
	s.press(s.row("skill_1"))
	_has_reread_line(s, "when skill_1 opens", true)
	s.press(s.node("BackButton"))
	_has_reread_line(s, "after Back", true)
	s.retype("NameBox", "")
	s.refused(Shared.NO_NAME)
	_has_reread_line(s, "after a refused answer", true)
	s.press(s.row("skill_1"))
	s.send()
	_has_reread_line(s, "after skill_1", false)
	s.eq("entry_4 still says Pim", s.c.draft()["answers"]["entry_4"]["text"],
			Data.DRAFT_ROW_22["answers"]["entry_4"]["text"])
	return s.finish()


## Case 70 from the first question on.
func test_case_70_all_entries_experiments() -> String:
	var data := Shared.real_pack()
	Data.step(data, "entries")["ask"] = [{"count": 2}]
	var s := Show.new(Data.new_one(data))
	for id: String in Data.IDS.slice(0, 15):
		var answer: Dictionary = Data.DRAFT_ROW_22["answers"][id].duplicate()
		if id == "entry_1":
			answer["kind"] = "experiment"
		s.fill(answer)
		s.send()
	s.refused("Not accepted: You cannot begin without a Relationship. Make at least one starting entry an Encounter.")
	s.press(s.row("entry_2"))
	s.eq("the line is gone", s.text("ErrorLine"), "")
	s.choose("KindChoice", "encounter")
	s.eq("text and name stay", [s.text("WritingBox"), s.text("NameBox")],
			[Data.DRAFT_ROW_22["answers"]["entry_2"]["text"], "Make the Sums Hold"])
	s.send()
	s.send()
	s.eq("begun", s.begun.size(), 1)
	return s.finish()


# --- Coming back ---


## Case 72 without the file: from the draft and the value of reread_entries.
func test_case_72_a_second_control_shows_the_same() -> String:
	var problems := ""
	for reread: bool in [false, true]:
		for id: String in ["review"] + Data.IDS:
			var s := Show.new(Data.full())
			if reread:
				s.press(s.row("character_3"))
				s.retype("NameBox", "Oona")
				s.send()
			if id != "review":
				s.press(s.row(id))
			problems += _made_again(s, reread, "answered")
			# The same question before it has an answer.
			if id != "review":
				problems += _made_again(Show.new(Data.at(id), Data.LIMITS, Vector2(1280, 720),
						reread), reread, "not answered")
	return problems


func _made_again(s: Show, reread: bool, when: String) -> String:
	var before := _everything(s)
	var draft := s.c.draft()
	var value := s.screen.reread_entries
	_has_reread_line(s, "at %s, %s" % [s.open(), when], reread)
	var problems := s.finish()
	s = Show.new(Data.made_again(draft), Data.LIMITS, Vector2(1280, 720), value)
	s.eq("the second control at %s, %s" % [s.open(), when], _everything(s), before)
	return problems + s.finish()


# --- For the caller ---


## The caller saves in this signal: the rules have the question open, and the screen
## still shows the one before, with what was typed.
func test_the_signal_comes_once_and_before_the_screen_changes() -> String:
	var s := Show.new(Data.full())
	var seen := []
	s.screen.question_opened.connect(func(id: String) -> void:
		seen.append([id, s.c.draft()["open"], s.text("QuestionHeading"), s.numbers.size(),
				s.screen.reread_entries]))
	s.press(s.node("BackButton"))
	s.eq("Back", seen, [["entry_4", "entry_4", "Your wizard", 1, false]])
	s.press(s.row("skill_2"))
	s.eq("a row", seen.slice(1), [["skill_2", "skill_2", "Starting entry 4 of 4", 2, false]])
	s.press(s.row("skill_2"))
	s.eq("the row of the open question", seen.size(), 2)
	s.retype("NameBox", "")
	s.refused(Shared.NO_NAME)
	s.eq("a refused answer", seen.size(), 2)
	s.type("NameBox", "Hum")
	s.send()
	s.eq("an accepted answer", [seen.size(), s.kept.size()], [2, 1])
	s.press(s.row("concept"))
	s.eq("with the line", seen.slice(2), [["concept", "concept", "Your wizard", 4, true]])
	s.c.open_question("name")
	s.screen.show_open_question()
	s.eq("a question the caller opened", seen.size(), 3)
	return s.finish()


func test_reread_entries_is_up_to_date_when_an_answer_is_told() -> String:
	var s := Show.new(Data.full())
	var seen := []
	s.screen.answer_accepted.connect(func(_result: Dictionary) -> void:
		seen.append([s.screen.reread_entries, s.node("RereadLine") != null]))
	s.press(s.row("skill_2"))
	s.type("NameBox", "!")
	s.send()
	s.press(s.row("skill_2"))
	s.send()
	s.eq("the value is new and the screen still old", seen, [[true, false], [false, true]])
	return s.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
