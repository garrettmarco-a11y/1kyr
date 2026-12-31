extends RefCounted
## "Continue" at the questions that only some successions ask, and at every question of a
## second one: case 130 of hub/specs/play-screen.md, section 13.2. The class Story is
## explained in test_play_screen_succession_continue.gd.

const Continue := preload("res://tests/test_play_screen_succession_continue.gd")
const Screen := Continue.Screen
const Shared := Continue.Shared
const Lines := Continue.Lines
const Line := Continue.Line
const Story := Continue.Story
const DIE := Continue.DIE
const TEXT := Continue.TEXT
const PLACE := Continue.PLACE
const MAKE_MAGICAL := {"kind": "create_character", "type": "magical"}
const ORLA := {"name": "Orla", "disposition": "neutral", "is_heir": true}

var _script_errors := Shared.Errors.new()


## A game made with the rules, changed there, and rolled in the scene.
static func _changed(wizard: Dictionary, slots: int, change: Callable) -> Line:
	var game := Lines.new_game([[DIE]], wizard, slots)
	change.call(game)
	var p := Screen.on_save(game)
	p.roll()
	return p


## Case 105: the new Experiment completes the Project, and a Tradition is checked.
static func completes_the_project() -> Story:
	return Story.new(_changed.bind(Lines.wizard({"ra": 1, "pa": 2}), 5,
			func(game: Lines.Line) -> void: game.checked(["patient_book_magic"])),
	Continue.TOGETHER + ["pa", TEXT, "pa", "none"])


## Case 106 with the full Archive of case 108: three slots, so that one must go in step 4
## and one in step 5, and each time an entry takes another's place in the Archive, or not.
static func _three_slots() -> Story:
	return Story.new(_changed.bind(Lines.wizard({"ra": 1, "pa": 1}), 3, func(game: Lines.Line) -> void:
		for n: int in range(1, 5):
			game.arrange(Shared.WRITE_EXPERIMENT, ["Kept for later, %d." % n,
					{"option": "new", "name": "For the Archive"}])
			game.arrange(Shared.LOSE_ANY, ["project_%d" % n, "experiment_%d" % n])),
	Continue.SPREAD + ["pa", TEXT, PLACE, "relationship_1", "encounter_1", "experiment_2",
			"pa", "pa1", "none"])


## Case 107, with one of the two Traditions checked: two must go in step 4, and then a
## Tradition is the price.
static func _two_slots() -> Story:
	return Story.new(_changed.bind(Lines.wizard({"ra": 1, "pa": 1}, 2), 2,
			func(game: Lines.Line) -> void: game.checked(["t2"])),
	Continue.SPREAD + ["pa", TEXT, PLACE, "relationship_2", "none", "pa", "none", "t2"])


## Case 110. The first ten answers and Orla are given before the story begins.
static func _second_succession() -> Story:
	return Story.new(func() -> Line:
		var p := Screen.rolled([DIE, MAKE_MAGICAL, DIE])
		p.succeed()
		p.say(ORLA)
		return p,
	Continue.SKILLS + [TEXT, PLACE, TEXT, "relationship_2", "project_1", TEXT, PLACE])


func test_case_130_uncheck_after_completion() -> String:
	var story := completes_the_project()
	return Continue.differs("question", story.questions[10], ["uncheck_after_completion", 4, 1]) \
			+ Continue.closed_at_each(story, [10], "Wren")


## The place of the Experiment in the kept Project, not in a new one.
func test_case_130_the_place_that_completes_the_project() -> String:
	return Continue.closed_at_each(completes_the_project(), [9], "Wren")


func test_case_130_too_few_slots_and_a_full_archive() -> String:
	var story := _three_slots()
	return Continue.differs("questions", story.questions.slice(10), [
				["give_up_container", 4, 1], ["save_entry", 4, 1], ["drop_archived", 4, 1],
				["give_up_container", 5, 1], ["save_entry", 5, 1], ["drop_archived", 5, 1],
			]) + Continue.closed_at_each(story, range(10, 16), "Wren")


func test_case_130_two_to_give_up_and_choose_trait() -> String:
	var story := _two_slots()
	return Continue.differs("questions", story.questions.slice(10), [
				["give_up_container", 4, 1], ["save_entry", 4, 1],
				["give_up_container", 4, 1], ["save_entry", 4, 1], ["choose_trait", 5, 1],
			]) + Continue.closed_at_each(story, range(10, 15), "Wren")


func test_case_130_every_question_of_the_second_succession() -> String:
	var story := _second_succession()
	return Continue.differs("questions", story.questions, Continue.EVERY) \
			+ Continue.differs("SuccessionArea", story.shown[0]["SuccessionArea"], ["Wren has died.",
					"Prompt 1, first entry said that you die.", "You are now Orla.", Screen.STEPS[2]]) \
			+ Continue.differs("marks", story.shown[0]["marks"], ["Done", "Done", "Now"]) \
			+ Continue.closed_at_each(story, range(Continue.EVERY.size()), "Orla")


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
