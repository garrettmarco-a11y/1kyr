extends RefCounted
## The end of a line, and the name under "Continue": sections 9, 17.2 and 25 of
## hub/specs/play-screen.md. Case numbers are those of its section 13.2. States that
## play cannot reach yet are written by hand, in succession_states.gd.
##
## No game that is played to a death here with succession data has a living Heir, for
## then the Heir takes over.

const Shared := preload("res://tests/test_play_screen.gd")
const Start := preload("res://tests/test_start_screen.gd")
const States := preload("res://tests/succession_states.gd")
const Saves := preload("res://tests/version_1_saves.gd")
const CreationData := preload("res://tests/test_creation_data.gd")
const ByHand := States.ByHand
const CHECK := Shared.CHECK
const CHECK_CAUSE := {"reason": "unpaid_cost", "step_kind": "check_skill", "filters": {}}
const LOSE_RELATIONSHIP := {"kind": "lose_container", "container_kind": "relationship"}
const NO_HEIR := " There was no living Heir, so the line ends."
const NOTHING := "The game ended before you wrote anything."
const OLD_CAUSE := ("Prompt 1, first entry asked for a cost: check a Skill."
		+ " You had nothing left that could pay it, so your wizard died.")

var _script_errors := Shared.Errors.new()


# --- Helpers ---


func _text(p: Shared.Play, node_name: String) -> String:
	return Start.text_of(p, node_name)


func _nodes(p: Shared.Play, pattern: String) -> Array:
	return p.screen.find_children(pattern, "Label", true, false).map(
			func(label: Label) -> String: return label.name)


## Each entry of the list as "Prompt 1, first entry - Encounter" and its text.
func _entries(lines: Array) -> Array:
	var shown := []
	for line: Dictionary in lines:
		shown.append(Wording.history_heading(line))
		shown.append(line["text"])
	return shown


## The list with the heading of each wizard, worked out from the summary.
func _grouped(summary: Dictionary, headings: Dictionary) -> Array:
	var shown := []
	for number: int in headings:
		shown.append(headings[number])
		shown.append_array(_entries(summary["history"].filter(
				func(line: Dictionary) -> bool: return line["wizard"] == number)))
	return shown


## Nothing that only a game with succession data shows.
func _nothing_new(p: Shared.Play) -> void:
	for pattern: String in ["HeirLine", "LineHeading", "WizardRow*", "WriterHeading*"]:
		p.eq(pattern, _nodes(p, pattern), [])


# --- Played ---


func test_case_117_an_unpaid_cost_without_an_heir() -> String:
	var problems := ""
	for name: String in ["", "Ines Marlow"]:
		var wizard := States.bare(false)
		wizard["name"] = name
		var p := States.opened(States.pack([CHECK], wizard))
		p.press("RollButton")
		var who := "The first wizard" if name == "" else name
		p.eq("cause", _text(p, "CauseLine"), "Prompt 1, first entry asked for a cost: check a Skill."
				+ " %s had nothing left that could pay it, and died." % who + NO_HEIR)
		p.eq("count", _text(p, "CountLine"), "Prompts answered: 0")
		p.eq("row", _text(p, "WizardRow1"),
				"1. %s: died on prompt 1, first entry, unable to check a Skill" % who)
		p.eq("only one row", _nodes(p, "WizardRow*"), ["WizardRow1"])
		p.eq("list", p.lines("HistoryList"), [NOTHING])
		p.eq("headings", _nodes(p, "WriterHeading*"), [])
		p.eq("focus", p.focus(), p.node("HistoryList"))
		problems += p.finish()
	return problems


func test_case_120_the_last_relationship() -> String:
	var p := States.opened(States.pack([LOSE_RELATIONSHIP], Shared.wizard_with({"ra": 1, "pa": 1})))
	p.press("RollButton")
	p.pick("ra")
	p.press("EndGameButton")
	p.pick("none")
	p.eq("cause", _text(p, "CauseLine"), "On prompt 1, first entry you gave up your last Relationship."
			+ " Your wizard lost touch with reality.")
	p.eq("row", _text(p, "WizardRow1"), "1. The first wizard: the last of the line")
	p.eq("Heir", _text(p, "HeirLine"), "Heir: Wren")
	return p.finish()


func test_case_127_an_unpaid_cost_without_succession_data() -> String:
	var p := States.opened(States.pack([CHECK], States.bare(true), false))
	_nothing_new(p)
	p.press("RollButton")
	p.eq("left column", p.lines("EndArea"), ["The game is over", OLD_CAUSE, "Prompts answered: 0",
			"What you wrote", NOTHING, "Start over"])
	p.has_line("RecordSheet", "Wren, a bookseller's apprentice - Magical, friendly, Heir")
	_nothing_new(p)
	return p.finish()


## The field may also be missing from the pack.
func test_a_pack_without_the_field_has_no_succession_data() -> String:
	var pack := States.pack([CHECK], States.bare(true), false)
	pack.erase("succession")
	var p := States.opened(pack)
	p.press("RollButton")
	p.eq("cause", _text(p, "CauseLine"), OLD_CAUSE)
	_nothing_new(p)
	return p.finish()


func test_case_129_a_save_from_before_stage_3() -> String:
	var disk := Shared.Folder.new()
	disk.write("game.sav", Saves.bytes_of("before_an_unpaid_cost"))
	var p := Start.start(disk)
	p.press("ContinueButton")
	p.has_line("RecordSheet", "Wren - Magical, friendly, Heir")
	_nothing_new(p)
	p.answer_all()
	p.eq("cause", _text(p, "CauseLine"), OLD_CAUSE)
	p.eq("list", p.lines("HistoryList"), [NOTHING])
	p.has_line("RecordSheet", "Wren - Magical, friendly, Heir")
	_nothing_new(p)
	return p.finish()


# --- Written by hand ---


func test_case_127_you_die_without_succession_data() -> String:
	var hand := ByHand.at_prompt_1(States.pack([States.DIE], {}, false))
	hand.write("The bell stops.", "family")
	hand.die()
	hand.end("prompt_death")
	var p := hand.shown()
	p.eq("left column", p.lines("EndArea"), ["The game is over",
			"Prompt 1, first entry said that you die, and the first wizard died.",
			"Prompts answered: 0", "What you wrote", "Prompt 1, first entry - Encounter",
			"The bell stops.", "Start over"])
	_nothing_new(p)
	return p.finish()


func test_case_116_a_new_wizard_dies_at_once() -> String:
	var hand := ByHand.at_prompt_1(States.pack([States.DIE, States.DIE]))
	hand.die()
	hand.succeed("wren", "Wren")
	hand.lose_slot()
	hand.die()
	hand.end("prompt_death")
	var p := hand.shown()
	p.eq("left column", p.lines("EndArea"), ["The game is over",
			"Prompt 1, first entry said that you die, and Wren died." + NO_HEIR,
			"Prompts answered: 0", "What you wrote", "Wren, wizard 2 of the line",
			"Prompt 1, first entry - Encounter", "Wren writes first.",
			"Prompt 1, first entry - Encounter", "Wren writes second.",
			"Prompt 1, first entry - Experiment", "Wren writes third.", "Start over"])
	p.eq("headings", _nodes(p, "WriterHeading*"), ["WriterHeading2"])
	for row: Array in [["WizardRow1", "1. The first wizard"], ["WizardRow2", "2. Wren"]]:
		p.eq(row[0], _text(p, row[0]),
				row[1] + ": died on prompt 1, first entry, because the prompt said so")
	return p.finish()


func test_case_118_no_slot_to_lose() -> String:
	var hand := ByHand.at_prompt_1(States.pack([States.DIE], Shared.wizard_with({"ra": 1, "pa": 1})),
			{"MAX_ACTIVE_CONTAINERS": 2})
	hand.die()
	hand.succeed("wren", "Wren", true)
	hand.give_up(hand.active("relationship")[0]["id"])
	hand.give_up(hand.active("project")[0]["id"])
	hand.end("no_slot_to_lose")
	var p := hand.shown()
	p.eq("cause", _text(p, "CauseLine"), "The first wizard died on prompt 1, first entry, and Wren"
			+ " took over. The line had 2 slots and had to lose one. It cannot go on with fewer than 2,"
			+ " so it ends here.")
	p.eq("slots", _text(p, "SlotsLine"), "2 of 2 slots used")
	p.eq("SlotsBeganLine", p.node("SlotsBeganLine"), null)
	p.eq("list", p.lines("HistoryList"),
			_grouped(p.screen.game.summary(), {2: "Wren, wizard 2 of the line"}))
	p.eq("three sentences", p.lines("HistoryList").size(), 7)
	p.eq("row", _text(p, "WizardRow2"), "2. Wren: the last of the line")
	return p.finish()


## Played on with the rules after the succession that is written by hand.
func test_case_121_the_list_is_grouped_by_wizard() -> String:
	var p := States.section_11().shown()
	var actions := 0
	while p.screen.game.state() != "game_over" and actions < 100 and p.problems.is_empty():
		actions += 1
		if p.screen.game.state() == "ready_to_roll":
			p.press("RollButton")
		else:
			p.answer_any()
	var summary: Dictionary = p.screen.game.summary()
	var writers: Array = summary.get("history", []).map(
			func(line: Dictionary) -> int: return line["wizard"])
	p.eq("lines of the first wizard", writers.count(1), 7)
	p.eq("lines of Wren", writers.count(2) >= 3, true)
	p.eq("list", p.lines("HistoryList"), _grouped(summary,
			{1: "The first wizard", 2: "Wren, wizard 2 of the line"}))
	var headings := ["The first wizard", "Wren, wizard 2 of the line"]
	p.eq("the lines are those of the summary", p.lines("HistoryList").filter(
			func(text: String) -> bool: return not text in headings), _entries(summary["history"]))
	p.eq("headings", _nodes(p, "WriterHeading*"), ["WriterHeading1", "WriterHeading2"])
	for name: String in ["WriterHeading1", "WriterHeading2"]:
		p.eq("size of " + name, p.node(name).get_theme_font_size("font_size"), 20)
		p.eq(name + " takes no focus", p.node(name).focus_mode, Control.FOCUS_NONE)
	p.eq("focus", p.focus(), p.node("HistoryList"))
	return p.finish()


func test_case_121_the_starting_entries_come_first() -> String:
	var hand := ByHand.at_prompt_1(States.pack([States.DIE, States.DIE]), {}, CreationData.WIZARD,
			CreationData.STARTING_LINES)
	var heir: Dictionary = CreationData.WIZARD["characters"].filter(
			func(item: Dictionary) -> bool: return item["is_heir"])[0]
	hand.die()
	hand.succeed(heir["id"], "Pim")
	hand.lose_slot()
	hand.die()
	hand.end("prompt_death")
	var p := hand.shown()
	var expected := ["Ines Marlow, wizard 1 of the line"]
	for line: Dictionary in CreationData.STARTING_LINES:
		expected.append("Before the first prompt - " + line["kind"].capitalize())
		expected.append(line["text"])
	expected += ["Pim, wizard 2 of the line",
			"Prompt 1, first entry - Encounter", "Pim writes first.",
			"Prompt 1, first entry - Encounter", "Pim writes second.",
			"Prompt 1, first entry - Experiment", "Pim writes third."]
	p.eq("list", p.lines("HistoryList"), expected)
	p.eq("name", p.lines("RecordSheet").slice(1, 4), ["Name", "Pim", "Concept of the first wizard"])
	return p.finish()


## The wizard in the middle wrote nothing, and is still in the line on the sheet.
func test_a_wizard_who_wrote_nothing_has_no_heading() -> String:
	var hand := States.five_wizards(["", "Wren", "Orla", "Ivo", "Pim"], false)
	hand.state["history"] = hand.state["history"].filter(
			func(line: Dictionary) -> bool: return line["wizard"] != 3)
	var p := hand.shown()
	p.eq("headings", _nodes(p, "WriterHeading*"), ["WriterHeading2", "WriterHeading4", "WriterHeading5"])
	p.eq("list", p.lines("HistoryList"), _grouped(p.screen.game.summary(), {
			2: "Wren, wizard 2 of the line", 4: "Ivo, wizard 4 of the line",
			5: "Pim, wizard 5 of the line"}))
	p.eq("rows", _nodes(p, "WizardRow*").size(), 5)
	return p.finish()


# --- Names as they were typed ---


func test_names_are_shown_as_typed() -> String:
	var problems := ""
	for name: String in ["W".repeat(80), "%s", "%d of 100%", "{0}", "[b]Wren[/b]"]:
		var hand := States.five_wizards(["First " + name.left(74), name, "Orla", name, name], false)
		var p := hand.shown()
		var first := "First " + name.left(74)
		p.eq("name", p.lines("RecordSheet").slice(1, 3), ["Name", name])
		p.eq("first row", _text(p, "WizardRow1"),
				"1. %s: died on prompt 1, first entry, because the prompt said so" % first)
		p.eq("last row", _text(p, "WizardRow5"), "5. %s: the last of the line" % name)
		p.eq("heading", _text(p, "WriterHeading2"), "%s, wizard 2 of the line" % name)
		p.eq("cause", _text(p, "CauseLine"), "%s died on prompt 1, entry 4, and %s took over." % [name, name]
				+ " The line had 2 slots and had to lose one. It cannot go on with fewer than 2,"
				+ " so it ends here.")
		problems += p.finish()
		# And as the Heir, before any death.
		var wizard := Shared.ritual_wizard()
		wizard["characters"][2]["name"] = name
		p = States.opened(States.pack([], wizard))
		p.eq("Heir", _text(p, "HeirLine"), "Heir: " + name)
		problems += p.finish()
	return problems


# --- "Continue" ---


## The start screen on this save, and what it says.
func _continue_line(hand: ByHand, expected: String) -> String:
	var p := Start.start(hand.filed())
	p.eq("ContinueLine", _text(p, "ContinueLine"), expected)
	p.press("ContinueButton")
	p.eq("it opens", p.node("RecordSheet") != null, true)
	return p.finish()


## The last two rows are those that case 42 has for a line of two wizards.
func test_case_42_the_name_of_the_wizard_now_playing() -> String:
	var over := "%s. This game is over. Open it to read what you wrote."
	var problems := ""
	for name: String in ["", "Ines Marlow"]:
		var wizard := States.whole(Shared.ritual_wizard())
		wizard["name"] = name
		var hand := ByHand.at_prompt_1(States.pack([], wizard))
		hand.ready(1)
		var who := "The ready-made wizard" if name == "" else name
		problems += _continue_line(hand, who + ". Prompts answered: 1.")
		hand.end("no_entries_left")
		problems += _continue_line(hand, over % who)
	var wren := States.section_11()
	problems += _continue_line(wren, "Wren. Prompts answered: 7 of 12.")
	wren.die(CHECK_CAUSE)
	wren.end("unpaid_cost", CHECK_CAUSE)
	problems += _continue_line(wren, over % "Wren")
	return problems


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
