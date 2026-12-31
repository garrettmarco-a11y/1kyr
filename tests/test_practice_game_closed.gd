extends RefCounted
## The practice game closed and opened again: cases 36 and 37 of
## hub/specs/practice-pack.md, section 10, in the main scene. The class Practice and the
## usual answers are explained in test_practice_game.gd.

const Whole := preload("res://tests/test_practice_game.gd")
const Shared := Whole.Shared
const Start := Whole.Start
const Option := Whole.Option

var _script_errors := Shared.Errors.new()
var _owners_before := Option.owners()


## Closes the program, starts it again with this seed and goes on. All that was there must
## be there again, and reading the save must not change it.
func _close_and_go_on(p: Whole.Practice, with_seed: int) -> Whole.Practice:
	var screen := p.visible()
	var game: Dictionary = p.screen.game.to_data()
	var request: Dictionary = p.asked()
	var record: Dictionary = p.screen.game.record()
	var line: Array = p.screen.game.line()
	var answers := p.shown_answers()
	var random := [p.rng.seed, p.rng.state]
	var files: Variant = Option.below(p.disk)
	p.eq("no failed save", p.screen.save_error, "")

	p = p.closed(with_seed)
	p.eq("another generator", p.rng.seed == random[0], false)
	p.go_on()
	p.eq("the screen", p.visible(), screen)
	p.eq("the question", p.asked(), request)
	p.eq("the options", p.shown_answers(), answers)
	p.eq("the record", p.screen.game.record(), record)
	p.eq("the line", p.screen.game.line(), line)
	p.eq("the state of the rules", p.screen.game.to_data(), game)
	p.eq("the generator", [p.rng.seed, p.rng.state], random)
	p.eq("the files", Option.below(p.disk) == files, true)
	return p


func test_case_36_closed_after_every_action() -> String:
	var p := _close_and_go_on(Whole.started(), 1000)
	var closed := 1
	for entry: int in range(1, 6):
		p.roll_to(entry)
		p = _close_and_go_on(p, 1000 + closed)
		closed += 1
		for answer: Variant in Whole.ANSWERS_BY_ROLL[entry - 1]:
			p.say(answer)
			p = _close_and_go_on(p, 1000 + closed)
			closed += 1
			if not p.problems.is_empty():
				return "roll %d, %s: %s" % [entry, answer, p.finish()]
	# The start, five rolls and every answer.
	p.eq("times closed", closed, 6 + Whole.ANSWERS_BY_ROLL.reduce(
			func(sum: int, answers: Array) -> int: return sum + answers.size(), 0))
	p.ends_as_case_7()
	return p.finish()


func test_case_37_closed_at_the_second_encounter() -> String:
	var p := Whole.started()
	p.turns(1, 1)
	p.roll_to(2)
	p.say_all(Whole.FIRST_SUCCESSION.slice(0, 5))
	var standing := ["The first wizard has died.", "Prompt 1, second entry said that you die.",
			"You are now Bram.", "Succession, step 3 of 5: Relationships"]
	var heading := "Write one sentence: an Encounter, 2 of 2"
	p.eq("before", [p.standing(), p.text("QuestionHeading")], [standing, heading])

	p = p.closed()
	p.eq("start screen", Start.shown(p),
			["StartHeading", "PracticeLine", "ContinueButton", "ContinueLine", "ReadyMadeButton"])
	p.eq("focus", p.focus(), p.node("ContinueButton"))
	p.eq("ContinueLine", p.text("ContinueLine"), "Bram. Prompts answered: 1 of 5.")
	p.go_on()
	p.eq("SuccessionArea", p.standing(), standing)
	p.eq("the question", p.text("QuestionHeading"), heading)
	p.eq("focus on the question", p.focus(), p.node("WritingBox"))
	p.say("Sentence 3")
	return p.finish()


## Case 34 for this file. That of the whole suite is compared from outside.
func test_the_owners_folders_are_as_they_were() -> String:
	return "" if Option.owners() == _owners_before else "an owner's folder has changed"


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
