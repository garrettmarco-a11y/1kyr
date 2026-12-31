extends RefCounted
## The line of wizards, the Heir and the slots on the record sheet: sections 10.1 and 24
## of hub/specs/play-screen.md. Case numbers are those of its section 13.2. States that
## play cannot reach yet are written by hand, in succession_states.gd.

const Shared := preload("res://tests/test_play_screen.gd")
const States := preload("res://tests/succession_states.gd")
const ByHand := States.ByHand
const KILL := {"kind": "kill_character"}
const NO_HEIR := "Heir: none. If you die now, the line ends."
const BEGAN := "The line began with 5."
const CONCEPT_1 := "Concept of the first wizard"

var _script_errors := Shared.Errors.new()


# --- Helpers ---


## The text of a line of the sheet by its name, or null if it is not there.
func _text(sheet: Node, node_name: String) -> Variant:
	var label := sheet.find_child(node_name, true, false) as Label
	return null if label == null else label.text


## The names that tests look for, in the order they stand on the sheet.
func _named(sheet: Node) -> Array:
	var found := []
	for name: String in ["ConceptHeading", "SlotsLine", "SlotsBeganLine", "HeirLine", "LineHeading",
			"WizardRow*"]:
		for label: Node in sheet.find_children(name, "Label", true, false):
			found.append(label)
	found.sort_custom(func(a: Node, b: Node) -> bool: return a.get_index() < b.get_index())
	return found.map(func(label: Node) -> String: return label.name)


func _rows(sheet: Node) -> Array:
	return sheet.find_children("WizardRow*", "Label", true, false).map(
			func(label: Label) -> String: return label.text)


func _lines(sheet: Node) -> Array:
	return sheet.find_children("*", "Label", true, false).map(
			func(label: Label) -> String: return label.text)


## The lines from one text up to another, without the second.
func _between(lines: Array, from: String, to: String) -> Array:
	return lines.slice(lines.find(from), lines.find(to))


func _same(what: String, got: Variant, want: Variant) -> String:
	return "" if typeof(got) == typeof(want) and got == want \
			else "%s: expected %s, got %s\n    " % [what, want, got]


# --- Before any death ---


func test_case_122_before_the_first_roll() -> String:
	var p := States.opened(States.pack([Shared.GAIN]))
	var sheet := p.node("RecordSheet")
	p.eq("names in order", _named(sheet),
			["ConceptHeading", "SlotsLine", "HeirLine", "LineHeading", "WizardRow1"])
	p.eq("from the Characters to the Archive", _between(p.lines("RecordSheet"), "Characters", "Archive"), [
			"Characters", "Dana, a sister - Mundane, friendly", "Marcus, a manager - Mundane, neutral",
			"Wren, a bookseller's apprentice - Magical, friendly, Heir", "Heir: Wren",
			"The line of wizards", "1. The first wizard: the wizard now"])
	p.eq("slots", _text(sheet, "SlotsLine"), "4 of 5 slots used")
	p.eq("concept", _text(sheet, "ConceptHeading"), "Concept")
	p.eq("Name", "Name" in p.lines("RecordSheet"), false)
	for node_name: String in ["LineHeading", "ConceptHeading"]:
		p.eq("size of " + node_name, p.node(node_name).get_theme_font_size("font_size"), 20)
	for node_name: String in ["HeirLine", "WizardRow1", "SlotsLine"]:
		p.eq("size of " + node_name, p.node(node_name).get_theme_font_size("font_size"), 16)
		p.eq(node_name + " takes no focus", p.node(node_name).focus_mode, Control.FOCUS_NONE)
	return p.finish()


## 24.2: a dead Heir is not the Heir any more, but keeps the word in their own line.
func test_the_heir_is_killed_and_a_new_one_named() -> String:
	var p := States.opened(States.pack([KILL, States.NEW_CHARACTER, Shared.WRITE_ENCOUNTER]))
	p.press("RollButton")
	p.pick("wren")
	p.eq("after the death", _text(p.node("RecordSheet"), "HeirLine"), NO_HEIR)
	p.has_line("RecordSheet", "DEAD Wren, a bookseller's apprentice - Magical, friendly, Heir, killed")
	p.type("NameBox", "Orla")
	p.press_button(p.node("DispositionChoice").get_child(0))
	p.press_button(p.node("HeirBox"))
	p.press("SendButton")
	p.eq("the new Heir", _text(p.node("RecordSheet"), "HeirLine"), "Heir: Orla")
	return p.finish()


func test_no_character_left() -> String:
	var wizard := States.bare(false)
	wizard["characters"] = []
	var p := States.opened(States.pack([]), States.whole(wizard))
	p.eq("lines", _between(p.lines("RecordSheet"), "Characters", "The line of wizards"),
			["Characters", "None", NO_HEIR])
	return p.finish()


# --- Written by hand ---


func test_case_123_the_sheet_after_the_succession() -> String:
	var p := States.section_11().shown()
	p.eq("sheet", p.lines("RecordSheet"), [
		"Record sheet",
		"Name", "Wren",
		CONCEPT_1, Shared.ritual_wizard()["concept"],
		"Projects and Relationships", "4 of 4 slots used", BEGAN,
		"Project: Prove It Was Real (2 of 3)",
		"Wren and I ward an empty room; something knocks from inside.",
		"I ward the room again, from the inside this time.",
		"Relationship: The Bookshop (1 of 3)",
		"I open the shop with my teacher's keys; nobody asks whose they were.",
		"Relationship: People Who Ask (1 of 3)",
		"Marcus comes for a forwarding address; I sell him an atlas.",
		"Project: Answer the Knocking (1 of 3)",
		"I knock first this time; the empty room is polite about it.",
		"Skills",
		"[ ] Mend a Spine - Mundane", "[ ] Hear Paper Breathe - Magical",
		"[ ] Lie About the Till - Mundane", "LOST Listen Through Walls - Magical, checked",
		"Resources",
		"LOST A Water-Stained Grimoire - Magical", "LOST A Jar of Quiet - Magical",
		"Traditions (all Magical)",
		"[x] Patient Book-Magic - checked, linked to A Water-Stained Grimoire",
		"Characters",
		"Marcus, a manager - Mundane, neutral", "Orla Finch - Magical, neutral",
		"The Lodger - Magical, hostile", "DEAD Dana, a sister - Mundane, friendly, killed",
		NO_HEIR,
		"The line of wizards",
		"1. The first wizard: died on prompt 5, second entry, unable to lose a Resource",
		"2. Wren: the wizard now",
		"Archive", "1 of 4 entries", "Encounter: Orla sells me a jar of quiet at the night market.",
		"Completed Projects", "None",
		"Given up and lost",
		"Relationship: Family", "Relationship: The Office", "Project: Learn to Read the Grimoire",
		"Relationship: The Night Market", "Project: Starve the Lodger",
		"Encounter, last in Family: Dana finds chalk on my floorboards; I tell her it is for yoga.",
		"Encounter, last in The Office: Marcus praises a report I do not remember writing;"
				+ " I thank him and go home early.",
		"Experiment, last in Learn to Read the Grimoire: I copy one page of the grimoire until"
				+ " the ink moves; I do not sleep.",
		"Encounter, last in Family: Dana asks what I did this week; I tell her the plot of a film.",
		"Experiment, last in Learn to Read the Grimoire: I read the grimoire aloud to the jar;"
				+ " the page comes up blank.",
		"Experiment, last in Starve the Lodger: I leave out a saucer of silence and wait for the"
				+ " Lodger to feed.",
		"Encounter, last in The Office: At the funeral Marcus asks how she fell; I say I was at work.",
		"Experiment, last in Starve the Lodger: The jar opens by itself at three; I measure the"
				+ " quiet it lets out.",
	])
	p.eq("names in order", _named(p.node("RecordSheet")), ["ConceptHeading", "SlotsLine",
			"SlotsBeganLine", "HeirLine", "LineHeading", "WizardRow1", "WizardRow2"])
	return p.finish()


## In the middle of the succession, before a Project is kept.
func test_case_124_more_containers_than_slots() -> String:
	var wizard := Shared.wizard_with({"ra": 1, "pa": 1, "pb": 1, "pc": 1, "pd": 1})
	var hand := ByHand.at_prompt_1(States.pack([States.DIE], wizard))
	hand.die()
	hand.take_over("wren")
	for skill: String in ["One", "Two", "Three"]:
		hand.gain_skill(skill)
	hand.lose("relationship")
	hand.write("About the first wizard.", "", "First")
	hand.write("About Marcus.", "", "Second")
	var sheet := hand.sheet()
	var lines := _lines(sheet)
	var problems := _same("slots", _text(sheet, "SlotsLine"), "6 of 5 slots used")
	problems += _same("SlotsBeganLine", _text(sheet, "SlotsBeganLine"), null)
	problems += _same("Free slot", lines.count("Free slot"), 0)
	problems += _same("containers", _between(lines, "6 of 5 slots used", "Skills").filter(
			func(line: String) -> bool: return line.ends_with("(1 of 3)")), [
			"Project: Name of pa (1 of 3)", "Project: Name of pb (1 of 3)",
			"Project: Name of pc (1 of 3)", "Project: Name of pd (1 of 3)",
			"Relationship: First (1 of 3)", "Relationship: Second (1 of 3)"])
	# The new wizard is already the one now.
	problems += _same("top", lines.slice(1, 4), ["Name", "Wren", CONCEPT_1])
	problems += _same("rows", _rows(sheet), [
			"1. The first wizard: died on prompt 1, first entry, because the prompt said so",
			"2. Wren: the wizard now"])
	sheet.free()
	return problems


func test_case_125_a_tradition_linked_to_the_wizard() -> String:
	var wizard := Shared.ritual_wizard()
	wizard["traditions"][0]["linked_id"] = "wren"
	var hand := ByHand.at_prompt_1(States.pack([States.DIE], wizard))
	hand.die()
	hand.succeed("wren", "Wren")
	hand.lose_slot()
	hand.ready(1)
	var p := hand.shown()
	p.has_line("RecordSheet", "[ ] Patient Book-Magic - linked to Wren")
	p.eq("Characters", _between(p.lines("RecordSheet"), "Characters", "The line of wizards"), [
			"Characters", "Dana, a sister - Mundane, friendly", "Marcus, a manager - Mundane, neutral",
			NO_HEIR])
	return p.finish()


func test_case_126_five_wizards() -> String:
	var names := ["", "Wren", "Orla", "Ivo", "Pim"]
	var rows := ["1. The first wizard: died on prompt 1, first entry, because the prompt said so",
			"2. Wren: died on prompt 1, second entry, because the prompt said so",
			"3. Orla: died on prompt 1, third entry, because the prompt said so",
			"4. Ivo: died on prompt 1, entry 4, because the prompt said so"]
	var over := States.five_wizards(names, false).shown()
	over.eq("rows at the end", _rows(over.node("RecordSheet")), rows + ["5. Pim: the last of the line"])
	over.eq("name", over.lines("RecordSheet").slice(0, 4),
			["The record at the end", "Name", "Pim", CONCEPT_1])
	over.eq("slots", _text(over.node("RecordSheet"), "SlotsLine"), "2 of 2 slots used")
	over.eq("began", _text(over.node("RecordSheet"), "SlotsBeganLine"), BEGAN)

	var sheet := States.five_wizards(names, true).sheet()
	over.eq("rows during play", _rows(sheet), rows + ["5. Pim: the wizard now"])
	over.eq("names in order", _named(sheet), ["ConceptHeading", "SlotsLine", "SlotsBeganLine",
			"HeirLine", "LineHeading", "WizardRow1", "WizardRow2", "WizardRow3", "WizardRow4",
			"WizardRow5"])
	sheet.free()
	return over.finish()


## A lost slot is not free, and the number is that of the record in every game.
func test_a_line_that_lost_a_slot_and_has_one_free() -> String:
	for has_data: bool in [true, false]:
		var hand := ByHand.at_prompt_1(States.pack([], Shared.wizard_with({"ra": 1, "pa": 2}), has_data))
		hand.state["containers"]["slots"] = 3
		var sheet := hand.sheet()
		var problems := _same("slots", _between(_lines(sheet), "2 of 3 slots used", "Skills"), [
				"2 of 3 slots used", BEGAN, "Relationship: Name of ra (1 of 3)", "Text 1 of ra.",
				"Project: Name of pa (2 of 3)", "Text 1 of pa.", "Text 2 of pa.", "Free slot"])
		problems += _same("HeirLine", _text(sheet, "HeirLine") != null, has_data)
		sheet.free()
		if problems != "":
			return problems
	return ""


func test_a_second_game_takes_the_names_over() -> String:
	var hand := States.five_wizards(["", "Wren", "Orla", "Ivo", "Pim"], true)
	var sheet := hand.sheet()
	var first := States.ByHand.at_prompt_1(States.pack([]))
	sheet.show_record(first.game(RandomNumberGenerator.new()).record(), first.save["wizard"],
			first.save["limits"], false, first.state["line"], true)
	var problems := _same("names", _named(sheet),
			["ConceptHeading", "SlotsLine", "HeirLine", "LineHeading", "WizardRow1"])
	sheet.free()
	return problems


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
