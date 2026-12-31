extends RefCounted
## The practice game played to its end in the main scene, with the real controls. Case 138
## is that of hub/specs/play-screen.md, section 13.2. The others are those of
## hub/specs/practice-pack.md, section 10, in the scene: case 17 with its section 5, and
## case 13. The same games with the rules only are in test_practice_rules.gd.
##
## test_practice_game_closed.gd and test_practice_folders.gd use the class Practice and the
## lists of answers here.

const Screen := preload("res://tests/test_play_screen_succession.gd")
const Shared := Screen.Shared
const Start := preload("res://tests/test_start_screen.gd")
const Option := preload("res://tests/test_practice_option.gd")
const Rules := preload("res://tests/test_practice_rules.gd")

## The usual answers of practice-pack.md, section 10, to every question in order: one list
## for each roll. A new container is {"name": ...}.
const SKILLS := [{"name": "Skill A", "type": "mundane"}, {"name": "Skill B", "type": "mundane"},
	{"name": "Skill C", "type": "mundane"}]
const NEW_TIES := {"name": "New Ties"}
const NEW_WORK := {"name": "New Work"}
const KEPT := "guide_a_ship_inland"
const ONA := {"name": "Ona", "disposition": "friendly", "is_heir": true}
const ANSWERS_1A := ["Sentence 1", "the_village", 1, "trim_a_wick"]
const FIRST_SUCCESSION := SKILLS + ["Sentence 2", NEW_TIES, "Sentence 3", "relationship_1",
	KEPT, "Sentence 4", NEW_WORK, "lamp_lore"]
const REST_OF_1B := [{"name": "A Spare Wick", "type": "mundane"}, "skill_1"]
const ANSWERS_1C := [ONA, "Sentence 5", "relationship_1"]
const SECOND_SUCCESSION := SKILLS + ["Sentence 6", NEW_TIES, "Sentence 7", "relationship_2",
	KEPT, "Sentence 8", NEW_WORK]
const ANSWERS_1E := ["encounter", "Sentence 9", "relationship_2", "skill_4"]
const ANSWERS_BY_ROLL := [ANSWERS_1A, FIRST_SUCCESSION + REST_OF_1B, ANSWERS_1C, SECOND_SUCCESSION, ANSWERS_1E]
## Those that are not the first one offered.
const NOT_FIRST := ["encounter"]

const PLACES := ["first entry", "second entry", "third entry", "entry 4", "entry 5"]
const WIZARD_ROWS := [
	"1. The first wizard: died on prompt 1, second entry, because the prompt said so",
	"2. Bram: died on prompt 1, entry 4, because the prompt said so",
	"3. Ona: the last of the line",
]
const WRITTEN := [
	"The first wizard",
	"Prompt 1, first entry - Encounter", "Sentence 1",
	"Bram, wizard 2 of the line",
	"Prompt 1, second entry - Encounter", "Sentence 2",
	"Prompt 1, second entry - Encounter", "Sentence 3",
	"Prompt 1, second entry - Experiment", "Sentence 4",
	"Prompt 1, third entry - Encounter", "Sentence 5",
	"Ona, wizard 3 of the line",
	"Prompt 1, entry 4 - Encounter", "Sentence 6",
	"Prompt 1, entry 4 - Encounter", "Sentence 7",
	"Prompt 1, entry 4 - Experiment", "Sentence 8",
	"Prompt 1, entry 5 - Encounter", "Sentence 9",
]

var _script_errors := Shared.Errors.new()
var _owners_before := Option.owners()


## The program started with --practice on this data folder, at the start screen. After
## everything that is pressed it looks whether the screen still says that this is practice,
## and whether the save folder of the real game is as it was.
class Practice extends "res://tests/test_play_screen_succession.gd".Line:
	## d10 and d6 of every roll, also of those before the program was closed.
	var rolls := []
	var _real_saves: Variant

	func _init(data: Shared.Folder, with_seed: int = 1) -> void:
		# Line always gives a save folder, so its scene is replaced.
		super(Shared.RITUAL, with_seed, "")
		screen.free()
		disk = data
		_real_saves = Option.below(data, "saves")
		screen = load(Start.SCENE).instantiate()
		screen.rng = rng
		screen.launch_options = PackedStringArray(Option.PRACTICE)
		screen.data_folder = data.path
		root().add_child(screen)
		check_practice("when it is opened")

	func closed(with_seed: int = 99) -> Practice:
		screen.free()
		var next := Practice.new(disk, with_seed)
		next.problems = problems + next.problems
		next.rolls = rolls
		return next

	func press_button(button: Button) -> void:
		var text := button.text if button != null else ""
		super(button)
		check_practice("after \"%s\"" % text)

	func check_practice(when: String) -> void:
		if node("TopBar") != null:
			eq("TopBar " + when, lines("TopBar")[0], Option.PRACTICE_NAME)
		else:
			eq("PracticeLine " + when, text("PracticeLine"), Option.LINE)
		eq("the folder saves " + when, Option.below(disk, "saves") == _real_saves, true)

	func roll() -> void:
		super()
		rolls.append([screen._roll.get("forward_die"), screen._roll.get("back_die")])

	## Rolls, and looks for this entry of the pack, counted from 1, on the screen.
	func roll_to(entry: int) -> void:
		roll()
		eq("PromptArea", lines("PromptArea").slice(0, 2),
				["Prompt 1, " + PLACES[entry - 1], entry_text(entry)])

	## The turns from one to another, each with its usual answers.
	func turns(first: int, last: int) -> void:
		for entry: int in range(first, last + 1):
			roll_to(entry)
			say_all(ANSWERS_BY_ROLL[entry - 1])
			eq("count", screen.game.count(), entry)

	func say(value: Variant) -> void:
		if value is String and asked().get("kind") != "write_entry" and not value in NOT_FIRST:
			eq("the first one offered", shown_answers().slice(0, 1), [value])
		super(value)

	func wizard_rows() -> Array:
		return screen.find_children("WizardRow*", "Label", true, false).map(
				func(label: Label) -> String: return label.text)

	## The end of case 7 with seed 1, on the screen and in the rules.
	func ends_as_case_7() -> void:
		var rules := Rules.Practice.new(1)
		rules.turns(5)
		rules.ends_well()
		eq("the rules alone", rules.finish(), "")
		eq("the whole state is that of the rules", screen.game.to_data(), rules.g.to_data())
		eq("rolls", rolls, Rules.ROLLS[1])
		eq("reason", screen.game.summary().get("reason"), "prompt_limit")
		eq("CauseLine", text("CauseLine"), "You have answered all 5 prompts of this game.")
		eq("CountLine", text("CountLine"), "Prompts answered: 5 of 5")
		eq("the sheet lists", wizard_rows(), WIZARD_ROWS)
		eq("HistoryList", lines("HistoryList"), WRITTEN)
		eq("headings", screen.find_children("WriterHeading*", "Label", true, false).size(), 3)

	static func entry_text(entry: int) -> String:
		var file := FileAccess.get_file_as_string(Option.PACK + "/prompts.json")
		return JSON.parse_string(file)["prompts"][0]["entries"][entry - 1]["text"]


## A practice game before its first roll, in a data folder of its own.
static func started() -> Practice:
	var p := Practice.new(Shared.Folder.new())
	p.press("ReadyMadeButton")
	p.check_shown("before the first roll")
	return p


# --- To the end ---


func test_case_138_of_play_screen_the_usual_answers_to_the_end() -> String:
	var p := started()
	p.turns(1, 1)
	p.eq("slots", p.text("SlotsLine"), "4 of 5 slots used")

	p.roll_to(2)
	var standing := ["The first wizard has died.", "Prompt 1, second entry said that you die.",
			"You are now Bram."]
	for answer: Variant in FIRST_SUCCESSION:
		p.eq("standing in the first succession", p.standing().slice(0, 3), standing)
		p.say(answer)
	p.eq("the first price", p.happened(), ["Lamp Lore is lost.", Screen.GOES_ON])
	p.eq("no slot is lost", [p.text("SlotsLine"), p.text("SlotsBeganLine")], ["3 of 5 slots used", null])
	p.say_all(REST_OF_1B)
	p.eq("count", p.screen.game.count(), 2)
	p.turns(3, 3)
	p.eq("HeirLine", p.text("HeirLine"), "Heir: Ona")

	p.roll_to(4)
	standing = ["Bram has died.", "Prompt 1, entry 4 said that you die.", "You are now Ona."]
	for answer: Variant in SECOND_SUCCESSION:
		p.eq("standing in the second succession", p.standing().slice(0, 3), standing)
		p.say(answer)
	p.eq("the second price", p.happened(),
			["Your Experiment is in New Work.", Screen.SLOT_LOST, Screen.OVER])
	p.eq("the slots", [p.text("SlotsLine"), p.text("SlotsBeganLine")],
			["3 of 4 slots used", "The line began with 5."])
	p.eq("count", p.screen.game.count(), 4)
	p.turns(5, 5)
	p.ends_as_case_7()
	return p.finish()


# --- Nobody is the Heir ---


func test_section_5_and_case_17_nobody_is_the_heir() -> String:
	var p := started()
	p.turns(1, 2)
	p.roll_to(3)
	# Both are said before the choice.
	p.has("PromptArea", "You die again on the next roll. If you do not make this Character your Heir,"
			+ " the line ends there.")
	p.eq("HeirNote", p.text("HeirNote"), "You have no Heir. If you die without one, the line ends.")
	for area: String in ["PromptArea", "HeirNote", "HeirBox"]:
		p.eq(area + " is shown", p.is_shown(area), true)
	p.eq("HeirBox is ticked", p.node("HeirBox").button_pressed, false)
	p.say_all([ONA.merged({"is_heir": false}, true), "Sentence 5", "relationship_1"])
	p.eq("HeirLine", p.text("HeirLine"), Screen.NO_HEIR)

	p.roll()
	p.eq("it ends without a question", [p.screen.game.state(), p.asked()], ["game_over", {}])
	p.eq("rolls", p.rolls, Rules.ROLLS[1].slice(0, 4))
	p.eq("reason", p.screen.game.summary().get("reason"), "prompt_death")
	p.eq("CauseLine", p.text("CauseLine"), "Prompt 1, entry 4 said that you die, and Bram died."
			+ " There was no living Heir, so the line ends.")
	p.eq("CountLine", p.text("CountLine"), "Prompts answered: 3 of 5")
	p.eq("the line", p.wizard_rows(), WIZARD_ROWS.slice(0, 2))
	p.eq("HistoryList", p.lines("HistoryList"), WRITTEN.slice(0, WRITTEN.find("Ona, wizard 3 of the line")))

	var old := FileAccess.get_file_as_bytes(p.disk.path + "/practice-saves/game.sav")
	p.press("StartOverButton")
	p.eq("ContinueLine", p.text("ContinueLine"), "Bram. This game is over. Open it to read what you wrote.")
	p.press("ReadyMadeButton")
	p.eq("the question", Start.shown(p), ["StartQuestion"])
	p.press("PutAsideButton")
	p.check_shown("in the new game")
	p.eq("a new game", [p.screen.game.state(), p.screen.game.count(), p.screen.game.line().size(),
			p.screen.game.history()], ["ready_to_roll", 0, 1, []])
	var saved: Dictionary = Option.below(p.disk, "practice-saves")
	p.eq("files", saved.keys(), ["game.sav", "old-game-1.sav"])
	p.eq("the old one is kept", saved.get("old-game-1.sav") == old, true)
	p.eq("the new one is another", saved.get("game.sav") == old, false)
	# It can be played: the next roll shows the first entry again.
	p.roll_to(1)
	return p.finish()


# --- A line that loses nothing the second time ---


## The answers of a succession, but the Experiment goes in the kept Project.
static func _into_kept(answers: Array) -> Array:
	return answers.map(func(answer: Variant) -> Variant:
		return KEPT if answer is Dictionary and answer == NEW_WORK else answer)


func test_case_13_the_second_succession_costs_nothing() -> String:
	var p := started()
	p.turns(1, 1)
	p.roll_to(2)
	p.say_all(_into_kept(FIRST_SUCCESSION))
	p.eq("the first price", p.happened(), ["Lamp Lore is lost.", Screen.GOES_ON])
	p.say_all(REST_OF_1B)
	p.turns(3, 3)
	p.eq("slots before", p.text("SlotsLine"), "2 of 5 slots used")

	p.roll_to(4)
	for answer: Variant in _into_kept(SECOND_SUCCESSION):
		if p.asked().get("kind") == "keep_project":
			p.eq("Projects offered", p.shown_answers(), [KEPT])
		p.say(answer)
	p.eq("what is said", p.happened(), ["Your Experiment is in Guide a Ship Inland.",
			"Guide a Ship Inland is complete. Its slot is free.", "The new Experiment completed a Project,"
			+ " so the line loses neither a Tradition nor a slot.", Screen.OVER])
	p.eq("the slots", [p.text("SlotsLine"), p.text("SlotsBeganLine")], ["1 of 5 slots used", null])
	p.eq("state", [p.screen.game.state(), p.screen.game.count()], ["ready_to_roll", 4])
	p.turns(5, 5)
	p.eq("the end", p.screen.game.summary().get("reason"), "prompt_limit")
	p.eq("slots at the end", [p.text("SlotsLine"), p.text("SlotsBeganLine")], ["1 of 5 slots used", null])
	p.eq("the line", p.wizard_rows(), WIZARD_ROWS)
	return p.finish()


# --- The owner's folders ---


## Case 34 for this file. That of the whole suite is compared from outside.
func test_the_owners_folders_are_as_they_were() -> String:
	return "" if Option.owners() == _owners_before else "an owner's folder has changed"


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
