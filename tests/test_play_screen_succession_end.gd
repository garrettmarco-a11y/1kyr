extends RefCounted
## The end of a line in the main scene, played with the rules: cases 116, 118, 119, 121,
## 126 and 127 of hub/specs/play-screen.md, section 13.2. The same states written by hand
## are in test_line_at_the_end.gd, where cases 117 and 120 are played too. The class Line is
## explained in test_play_screen_succession.gd.

const Screen := preload("res://tests/test_play_screen_succession.gd")
const Shared := Screen.Shared
const Lines := Screen.Lines
const CreationData := preload("res://tests/test_creation_data.gd")
const Line := Screen.Line
const DIE := Screen.DIE
const MAKE_MAGICAL := {"kind": "create_character", "type": "magical"}
const DIED_HERE := ": died on prompt 1, first entry, because the prompt said so"

var _script_errors := Shared.Errors.new()


# --- Helpers ---


func _names(p: Line, pattern: String) -> Array:
	return p.screen.find_children(pattern, "Label", true, false).map(
			func(label: Label) -> String: return label.name)


func _rows(p: Line) -> Array:
	return p.screen.find_children("WizardRow*", "Label", true, false).map(
			func(label: Label) -> String: return label.text)


## What HistoryList holds for a wizard who wrote these in a succession on prompt 1.
func _written(heading: String, texts: Array = [Screen.TEXT, Screen.TEXT, Screen.TEXT]) -> Array:
	return [heading, "Prompt 1, first entry - Encounter", texts[0], "Prompt 1, first entry - Encounter",
			texts[1], "Prompt 1, first entry - Experiment", texts[2]]


# --- The cases ---


func test_case_116_a_new_wizard_dies_at_once() -> String:
	var p := Screen.rolled([DIE, DIE])
	p.succeed()
	p.eq("CauseLine", p.text("CauseLine"), "Prompt 1, first entry said that you die, and Wren died."
			+ " There was no living Heir, so the line ends.")
	p.eq("CountLine", p.text("CountLine"), "Prompts answered: 0")
	p.eq("HistoryList", p.lines("HistoryList"), _written("Wren, wizard 2 of the line"))
	p.eq("headings", _names(p, "WriterHeading*"), ["WriterHeading2"])
	p.eq("line", _rows(p), ["1. The first wizard" + DIED_HERE, "2. Wren" + DIED_HERE])
	return p.finish()


func test_case_118_no_slot_to_lose() -> String:
	var p := Screen.rolled_with_slots([DIE], Lines.wizard({"ra": 1, "pa": 1}), 2)
	p.spread = true
	p.succeed("give_up_container")
	p.say_all(["relationship_1", "none", "pa", "none"])
	p.eq("CauseLine", p.text("CauseLine"), "The first wizard died on prompt 1, first entry, and Wren"
			+ " took over. The line had 2 slots and had to lose one. It cannot go on with fewer than 2,"
			+ " so it ends here.")
	p.eq("slots", [p.text("SlotsLine"), p.text("SlotsBeganLine")], ["2 of 2 slots used", null])
	p.eq("HistoryList", p.lines("HistoryList"), _written("Wren, wizard 2 of the line"))
	p.eq("headings", _names(p, "WriterHeading*"), ["WriterHeading2"])
	p.eq("WizardRow2", p.text("WizardRow2"), "2. Wren: the last of the line")
	return p.finish()


func test_case_119_the_prompt_limit() -> String:
	var p := Screen.rolled([Shared.CHECK], Lines.bare(), 1)
	p.eq("every question is asked", p.succeed().size(), 10)
	p.eq("CauseLine", p.text("CauseLine"), "You have answered all 1 prompts of this game.")
	p.eq("CountLine", p.text("CountLine"), "Prompts answered: 1 of 1")
	p.eq("WizardRow2", p.text("WizardRow2"), "2. Wren: the last of the line")
	return p.finish()


func test_case_121_a_created_wizard() -> String:
	var p := Screen.rolled_with_slots([DIE, DIE], {}, 5, CreationData.WIZARD, CreationData.STARTING_LINES)
	p.succeed()
	var expected := ["Ines Marlow, wizard 1 of the line"]
	for line: Dictionary in CreationData.STARTING_LINES:
		expected.append_array(["Before the first prompt - " + line["kind"].capitalize(), line["text"]])
	p.eq("HistoryList", p.lines("HistoryList"), expected + _written("Pim, wizard 2 of the line"))
	return p.finish()


## The game of case 61 of succession.md.
func test_case_126_five_wizards() -> String:
	var wizard := Lines.wizard({"ra": 1, "pa": 1}, 0)
	var p := Screen.opened([[DIE], [MAKE_MAGICAL, DIE], [MAKE_MAGICAL, DIE], [MAKE_MAGICAL, DIE]], wizard)
	var rows := []
	var names := ["Wren", "Orla", "Ivo", "Pim"]
	for i: int in 4:
		p.roll()
		if i > 0:
			p.say({"name": names[i], "disposition": "neutral", "is_heir": true})
		rows.append("%d. %s: died on prompt 1, %s, because the prompt said so" % [i + 1,
				"The first wizard" if i == 0 else names[i - 1],
				["first entry", "second entry", "third entry", "entry 4"][i]])
		p.eq("line at death %d" % (i + 1), _rows(p), rows + ["%d. %s: the wizard now" % [i + 2, names[i]]])
		p.eq("NowLine", p.text("NowLine"), "You are now %s." % names[i])
		p.succeed()
	p.eq("reason", p.screen.game.summary().get("reason"), "no_slot_to_lose")
	p.eq("line at the end", _rows(p), rows + ["5. Pim: the last of the line"])
	return p.finish()


## The other half of case 127, an unpaid cost, is in test_line_at_the_end.gd.
func test_case_127_you_die_without_succession_data() -> String:
	var p := Screen.rolled([DIE], {}, null, {})
	p.eq("left column", p.lines("EndArea"), ["The game is over",
			"Prompt 1, first entry said that you die, and the first wizard died.", "Prompts answered: 0",
			"What you wrote", "The game ended before you wrote anything.", "Start over"])
	for pattern: String in ["HeirLine", "LineHeading", "WizardRow*", "WriterHeading*", "SuccessionArea"]:
		p.eq(pattern, p.screen.find_children(pattern, "", true, false).size(), 0)
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
