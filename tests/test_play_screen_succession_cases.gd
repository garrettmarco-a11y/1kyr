extends RefCounted
## Made-up successions in the main scene: cases 95 to 100, 102 to 112 and 125 of
## hub/specs/play-screen.md, section 13.2. The words of the cases and the class Line are
## explained in test_play_screen_succession.gd. Line looks at the whole screen after each
## roll and answer.

const Screen := preload("res://tests/test_play_screen_succession.gd")
const Shared := Screen.Shared
const Lines := Screen.Lines
const States := Screen.States
const Line := Screen.Line
const DIE := Screen.DIE
const CHECK := Shared.CHECK
const LOSE_RESOURCE := {"kind": "lose_resource"}
const GAIN_RESOURCE := {"kind": "gain_resource"}
const MAKE_MAGICAL := {"kind": "create_character", "type": "magical"}
const ORLA := {"name": "Orla", "disposition": "neutral", "is_heir": true}
const NOT_PAID := "Not paid: the wizard died"
const HOW_DIE := "Prompt 1, first entry said that you die."
const LAST_STAYS := "Your last Relationship stays."
const HEIR_NOTE := "You have no Heir. If you die without one, the line ends."
const PRICE_CANCELLED := ("The new Experiment completed a Project, so the line loses neither"
		+ " a Tradition nor a slot.")

var _script_errors := Shared.Errors.new()


# --- Helpers ---


## A game of the rules with this wizard, not yet rolled. It can be changed, and then given
## to Screen.on_save().
func _rules(wizard: Dictionary, slots: int = 5) -> Lines.Line:
	return Lines.new_game([[DIE]], wizard, slots)


func _then_roll(game: Lines.Line) -> Line:
	var p := Screen.on_save(game)
	p.roll()
	return p


func _give_up(slots: int, containers: int) -> String:
	return "The line has %d slots, and %d Projects and Relationships. Give one up." % [slots, containers]


# --- The two deaths ---


func test_cases_95_and_96_an_unpaid_cost() -> String:
	var p := Screen.rolled([Shared.WRITE_EXPERIMENT, CHECK, GAIN_RESOURCE], Lines.bare())
	var roll := p.lines("RollArea")
	p.say_all([Screen.TEXT, "prove_it_was_real"])
	p.eq("SuccessionArea", p.standing(), ["The first wizard has died.",
			"Prompt 1, first entry asked for a cost: check a Skill. Nothing was left that could pay it.",
			"You are now Wren.", Screen.STEPS[2]])
	var marks := ["Done", NOT_PAID, "Not carried out"]
	p.eq("marks", p.statuses(), marks)
	p.eq("HappenedLines", p.happened(),
			["Your Experiment is in Prove It Was Real.", Screen.TOOK_OVER])
	p.eq("SuccessionText", p.text("SuccessionText"), Screen.OPENING)

	# Case 96
	var asked := p.succeed()
	p.eq("nothing else was asked", asked, ["create_trait", "create_trait", "create_trait",
			"write_entry", "place_entry", "write_entry", "place_entry", "keep_project", "write_entry",
			"place_entry"])
	p.eq("last line", p.happened().back(), Screen.SKIPPED)
	p.eq("RollArea", p.lines("RollArea"), roll)
	p.eq("marks afterwards", p.statuses(), marks)
	p.eq("focus", p.focus(), p.node("RollButton"))
	p.has_line("TopBar", "Answered: 1")
	p.has_not("PromptArea", "Write about this prompt")
	return p.finish()


func test_case_97_a_choice_that_nothing_can_pay() -> String:
	var p := Screen.rolled([{"kind": "choice", "pick": 1, "options": [[CHECK], [LOSE_RESOURCE]]}],
			Lines.bare())
	p.eq("HowLine", p.text("HowLine"), "Prompt 1, first entry asked for a cost: check a Skill or"
			+ " lose a Resource. Nothing was left that could pay it.")
	return p.finish()


func test_case_98_you_die_and_the_prompt_goes_on() -> String:
	var p := Screen.rolled([DIE, GAIN_RESOURCE])
	p.eq("HowLine", p.text("HowLine"), HOW_DIE)
	p.eq("row 1", p.lines("Step1"), ["1.", "Now", "You die"])
	p.eq("marks", p.statuses(), ["Now", "Waiting"])
	p.succeed()
	p.eq("last line", p.happened().back(), Screen.GOES_ON)
	p.eq("RollArea", [p.lines("RollArea").size() >= 3, p.lines("RollArea")[0].begins_with("d10: ")],
			[true, true])
	p.eq("marks afterwards", p.statuses(), ["Done", "Now"])
	p.eq("question", p.text("QuestionHeading"), "Name your new Resource")
	p.eq("focus", p.focus(), p.node("NameBox"))
	p.has_line("TopBar", "Answered: 0")
	p.say({"name": "A Coin", "type": "mundane"})
	p.has_line("TopBar", "Answered: 1")
	return p.finish()


func test_case_99_you_die_and_nothing_follows() -> String:
	var p := Screen.rolled([DIE])
	p.succeed()
	p.eq("last line", p.happened().back(), Screen.OVER)
	p.eq("marks", p.statuses(), ["Done"])
	p.eq("focus", p.focus(), p.node("RollButton"))
	p.has_line("TopBar", "Answered: 1")
	return p.finish()


func test_case_100_a_condition_that_does_not_count_the_succession() -> String:
	var problems := ""
	for row: Array in [
		["project_completed", {"ra": 1, "pa": 1}, false, "Skipped: not counting the succession,"
				+ " no Project was completed on this visit."],
		["more_relationships_than_experiments", {"ra": 1, "pa": 2}, true, "Skipped: not counting the"
				+ " succession, you do not have more Relationships than Experiments."],
	]:
		var p := Screen.rolled([DIE, {"kind": "condition", "when": row[0], "steps": [GAIN_RESOURCE]}],
				Lines.wizard(row[1]))
		p.spread = row[2]
		p.into_kept = row[2]
		p.succeed()
		p.eq("last lines", [p.happened()[-2], p.happened()[-1].begins_with("Skipped: ")],
				[Screen.GOES_ON, true])
		p.eq("marks", p.statuses(), ["Done", row[3]])
		p.eq("nothing more is asked", p.screen.game.state(), "ready_to_roll")
		problems += p.finish()
	return problems


# --- The questions ---


func test_case_102_other_skills_and_no_texts() -> String:
	var p := Screen.rolled([DIE], {}, null, {
		"skills": {"ask": [{"count": 1, "type": "magical"}, {"count": 1}]},
		"encounters": [{"text": "About a bell."}], "experiment": {},
	})
	p.shows("Name your new Skill: 1 of 2", [], [])
	p.eq("FixedType", p.text("FixedType"), "Magical")
	p.eq("TypeChoice", p.node("TypeChoice"), null)
	p.eq("SuccessionText", p.node("SuccessionText"), null)
	p.say({"name": "Hum"})
	p.shows("Name your new Skill: 2 of 2", [], [])
	p.eq("FixedType", p.node("FixedType"), null)
	p.eq("chosen", p.node("TypeChoice").get_children().map(
			func(button: Button) -> Array: return [button.text, button.button_pressed]),
			[["Mundane", false], ["Magical", false]])
	p.say({"name": "Whistle", "type": "mundane"})
	p.shows("Write one sentence: an Encounter, 1 of 1", ["About a bell."], [])
	return p.finish()


func test_case_103_which_project_is_kept() -> String:
	var p := Screen.rolled([DIE], Lines.wizard({"ra": 1, "pa": 2, "pb": 1, "pc": 0}))
	p.succeed("keep_project")
	p.shows(Screen.KEEP, [], ["Keep Name of pa (2 of 3)\nText 1 of pa\nText 2 of pa",
			"Keep Name of pb (1 of 3)\nText 1 of pb", "Keep Name of pc (0 of 3)\nempty"])
	p.say("pc")
	p.eq("HappenedLines", p.happened(), ["Name of pa is lost.", "Name of pb is lost."])
	var problem := p.finish()

	p = Screen.rolled([DIE], Lines.wizard({"ra": 1, "pa": 1}))
	p.succeed("keep_project")
	p.shows("You keep your only Project.", [], ["Keep Name of pa (1 of 3)\nText 1 of pa"])
	await p.frame()
	p.eq("not pressed by itself", p.asked()["kind"], "keep_project")
	return problem + p.finish()


func test_case_104_no_project_to_keep() -> String:
	var game := _rules(Lines.wizard({"ra": 1, "pa": 2}))
	game.arrange(Shared.WRITE_EXPERIMENT, [Screen.TEXT, "pa"])
	var p := _then_roll(game)
	p.succeed("write_entry", 2)
	p.say_all([Screen.TEXT, "relationship_1"])
	p.shows("Write one sentence: an Experiment", ["Create a new Experiment.", Screen.PRICE], [])
	p.eq("StepLine", p.text("StepLine"), Screen.STEPS[4])
	p.say(Screen.TEXT)
	p.shows(Screen.WHICH_PROJECT, [Screen.TEXT], [])
	p.eq("focus", p.focus(), p.node("NameBox"))
	return p.finish()


func test_case_105_the_new_experiment_completes_the_project() -> String:
	var problems := ""
	for answer: String in ["none", "patient_book_magic"]:
		var game := _rules(Lines.wizard({"ra": 1, "pa": 2}))
		game.checked(["patient_book_magic"])
		var p := _then_roll(game)
		p.into_kept = true
		p.succeed("uncheck_after_completion")
		p.eq("StepLine", p.text("StepLine"), Screen.STEPS[4])
		p.shows("Name of pa is complete. You may uncheck one Magical Skill or Tradition.", [],
				["Uncheck: Patient Book-Magic (Magical, checked)", "Uncheck nothing"])
		p.say(answer)
		var unchecked := [] if answer == "none" else ["Patient Book-Magic is unchecked."]
		p.eq("HappenedLines", p.happened(), unchecked + [PRICE_CANCELLED, Screen.OVER])
		p.eq("slots", [p.screen.game.record()["slots"], p.text("SlotsLine"), p.text("SlotsBeganLine")],
				[5, "1 of 5 slots used", null])
		problems += p.finish()
	return problems


func test_case_106_three_slots() -> String:
	var p := Screen.rolled_with_slots([DIE], Lines.wizard({"ra": 1, "pa": 1}), 3)
	p.spread = true
	p.succeed("give_up_container")
	p.eq("StepLine", p.text("StepLine"), Screen.STEPS[4])
	var relationship := "Give up the Relationship Somewhere new\n" + Screen.TEXT
	var project := "Give up the Project Somewhere new\n" + Screen.TEXT
	p.shows(_give_up(3, 4), [],
			["Give up the Project Name of pa\nText 1 of pa", relationship, relationship, project])
	p.has_not("RequestArea", "THIS ENDS THE GAME")
	p.say("relationship_1")
	p.shows("Somewhere new is being given up. Save one entry to the Archive?", [],
			[Screen.TEXT, "Save nothing"])
	p.say("encounter_1")
	p.eq("lines", p.happened().slice(-3), ["Somewhere new is given up.",
			"An entry is saved to the Archive.", "The line loses a slot for good. It has 2 slots now."])
	p.eq("StepLine", p.text("StepLine"), Screen.STEPS[5])
	p.shows(_give_up(2, 3), [LAST_STAYS], ["Give up the Project Name of pa\nText 1 of pa", project])
	p.has_not("RequestArea", "THIS ENDS THE GAME")
	p.say("pa")
	p.eq("EndGameButton", p.node("EndGameButton"), null)
	p.say("none")
	p.eq("last line", p.happened().back(), Screen.OVER)
	p.eq("slots", [p.text("SlotsLine"), p.text("SlotsBeganLine")],
			["2 of 2 slots used", "The line began with 3."])
	return p.finish()


func test_case_107_two_slots_and_two_traditions() -> String:
	var p := Screen.rolled_with_slots([DIE], Lines.wizard({"ra": 1, "pa": 1}, 2), 2)
	p.spread = true
	p.succeed("give_up_container")
	p.eq("heading", p.text("QuestionHeading"), _give_up(2, 4))
	p.eq("notes and buttons", [p.lines("QuestionNotes"), p.options().size()], [[], 4])
	p.say_all(["relationship_2", "none"])
	p.eq("heading", p.text("QuestionHeading"), _give_up(2, 3))
	p.eq("notes", p.lines("QuestionNotes"), [LAST_STAYS])
	p.eq("only the Projects", p.shown_answers(), ["pa", "project_1"])
	p.say_all(["pa", "none"])
	p.eq("StepLine", p.text("StepLine"), Screen.STEPS[5])
	p.eq("heading", p.text("QuestionHeading"), "The first wizard held 2 Traditions. Lose which?")
	p.say("patient_book_magic")
	p.eq("HappenedLines", p.happened(), ["Patient Book-Magic is lost.", Screen.OVER])
	return p.finish()


func test_case_108_a_full_archive() -> String:
	var game := _rules(Lines.wizard({"ra": 1, "pa": 1}), 4)
	var saved := []
	for n: int in range(1, 5):
		saved.append("Kept for later, %d." % n)
		game.arrange(Shared.WRITE_EXPERIMENT, [saved.back(), {"option": "new", "name": "For the Archive"}])
		game.arrange(Shared.LOSE_ANY, ["project_%d" % n, "experiment_%d" % n])
	var p := _then_roll(game)
	p.spread = true
	p.succeed("give_up_container")
	p.eq("heading", p.text("QuestionHeading"), _give_up(3, 4))
	p.say_all(["pa", "pa1"])
	p.shows("The Archive is full. Which entry makes room for this one?", ["Text 1 of pa"],
			saved + ["Keep the Archive as it is, and save nothing"])
	p.say("experiment_2")
	p.eq("last line", p.happened().back(), Screen.OVER)
	p.eq("Archive", p.screen.game.record()["archive"],
			["experiment_1", "experiment_3", "experiment_4", "pa1"])
	return p.finish()


func test_case_109_a_tradition_is_the_price() -> String:
	var game := _rules(Lines.wizard({"ra": 1, "pa": 1}, 2))
	game.checked(["t2"])
	var p := _then_roll(game)
	p.succeed("choose_trait")
	p.eq("StepLine", p.text("StepLine"), Screen.STEPS[5])
	p.shows("The first wizard held 2 Traditions. Lose which?", [],
			["Lose: Patient Book-Magic (Magical)", "Lose: Tradition 2 (Magical, checked)"])
	p.say("t2")
	p.eq("HappenedLines", p.happened(), ["Tradition 2 is lost.", Screen.OVER])
	p.eq("slots", p.screen.game.record()["slots"], 5)
	return p.finish()


# --- A second succession ---


## The Heir is made with the form that is open now, and dies at the next step.
func _orla_takes_over(p: Line, how: String, now: int) -> void:
	p.eq("HeirNote", p.text("HeirNote"), HEIR_NOTE)
	p.say(ORLA)
	p.eq("SuccessionArea", p.standing(), ["Wren has died.", how, "You are now Orla.", Screen.STEPS[2]])
	p.eq("HappenedLines", p.happened(), ["Orla is created.", "Orla takes over and is no longer a"
			+ " Character. You have no Heir now. If you die without one, the line ends.",
			"Every Skill of Wren is lost."])
	p.eq("SuccessionText", p.text("SuccessionText"), Screen.OPENING)
	p.eq("row %d" % now, p.statuses()[now - 1], "Now")
	p.succeed()
	p.eq("last line", p.happened().back(), Screen.OVER)
	p.eq("wizards", p.screen.find_children("WizardRow*", "Label", true, false).size(), 3)


func test_case_110_two_successions_in_one_prompt() -> String:
	var p := Screen.rolled([DIE, MAKE_MAGICAL, DIE])
	p.succeed()
	p.eq("question", p.text("QuestionHeading"), "Who are they?")
	_orla_takes_over(p, HOW_DIE, 3)
	p.has_line("TopBar", "Answered: 1")
	p.eq("marks", p.statuses(), ["Done", "Done", "Done"])
	return p.finish()


func test_case_111_the_second_in_a_later_prompt() -> String:
	var p := Screen.opened([[DIE], [MAKE_MAGICAL, DIE]])
	p.roll()
	p.succeed()
	p.eq("HeirLine", p.text("HeirLine"), Screen.NO_HEIR)
	p.roll()
	p.eq("HeirLine", p.text("HeirLine"), Screen.NO_HEIR)
	_orla_takes_over(p, "Prompt 1, second entry said that you die.", 2)
	p.has_line("TopBar", "Answered: 2")
	return p.finish()


## 10.5 of succession.md: the note also names a living Heir.
func test_the_note_names_the_heir() -> String:
	var p := Screen.rolled([MAKE_MAGICAL])
	p.eq("HeirNote", p.text("HeirNote"), "Wren is the Heir now.")
	return p.finish()


func test_case_112_names_are_shown_as_typed() -> String:
	var wizard := Shared.ritual_wizard()
	wizard["characters"][2]["name"] = "[b]Wren[/b]"
	var p := Screen.rolled([DIE], wizard)
	p.eq("NowLine", p.text("NowLine"), "You are now [b]Wren[/b].")
	p.has_line("HappenedLines", Screen.TOOK_OVER.replace("Wren", "[b]Wren[/b]"))
	p.eq("WizardRow2", p.text("WizardRow2"), "2. [b]Wren[/b]: the wizard now")
	p.succeed()
	p.eq("WizardRow2", p.text("WizardRow2"), "2. [b]Wren[/b]: the wizard now")
	return p.finish()


# --- The sheet ---


func test_case_122_before_the_first_roll() -> String:
	var problems := ""
	for is_ritual: bool in [true, false]:
		var p := Line.new() if is_ritual else Screen.opened([[DIE]])
		p.check_shown("before the first roll")
		p.has_line("RecordSheet", "The line of wizards")
		p.eq("WizardRow1", p.text("WizardRow1"), "1. The first wizard: the wizard now")
		p.eq("HeirLine", p.text("HeirLine"), "Heir: Wren")
		p.eq("slots", [p.text("SlotsLine"), p.text("SlotsBeganLine")], ["4 of 5 slots used", null])
		p.eq("ConceptHeading", p.text("ConceptHeading"), "Concept")
		p.eq("Name", "Name" in p.lines("RecordSheet"), false)
		problems += p.finish()
	return problems


func test_case_124_more_containers_than_slots() -> String:
	var p := Screen.rolled([DIE], Lines.wizard({"ra": 1, "pa": 1, "pb": 1, "pc": 1, "pd": 1}))
	p.spread = true
	p.succeed("keep_project")
	p.eq("SlotsLine", p.text("SlotsLine"), "6 of 5 slots used")
	p.eq("containers", p.lines("RecordSheet").filter(
			func(line: String) -> bool: return line.ends_with("(1 of 3)")).size(), 6)
	p.has_not("RecordSheet", "Free slot")
	return p.finish()


func test_case_125_a_tradition_linked_to_the_heir() -> String:
	var wizard := Shared.ritual_wizard()
	wizard["traditions"][0]["linked_id"] = "wren"
	var p := Screen.rolled([DIE], wizard)
	p.succeed()
	p.has_line("RecordSheet", "[ ] Patient Book-Magic - linked to Wren")
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
