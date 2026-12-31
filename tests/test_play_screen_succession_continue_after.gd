extends RefCounted
## "Continue" right after a succession, case 131 of hub/specs/play-screen.md, section 13.2,
## and after a refused answer in one (23.8). The class Story is explained in
## test_play_screen_succession_continue.gd.

const Continue := preload("res://tests/test_play_screen_succession_continue.gd")
const Others := preload("res://tests/test_play_screen_succession_continue_others.gd")
const Cases := preload("res://tests/test_play_screen_succession_cases.gd")
const Screen := Continue.Screen
const Shared := Continue.Shared
const Line := Continue.Line
const Story := Continue.Story

const PLACED := "Your Experiment is in Somewhere new."

var _script_errors := Shared.Errors.new()


## "Continue" at this place of the story, with these lines and marks before and after it.
func _after(story: Story, index: int, happened: Array, marks: Array, focus: String) -> String:
	return story.problem + story.closed_at(index, "Wren", func(p: Line) -> void:
		p.eq("HappenedLines", p.happened(), happened)
		p.eq("marks", p.statuses(), marks)
		p.eq("SuccessionArea", p.node("SuccessionArea"), null)
		p.eq("RollArea", [p.is_shown("RollArea"), p.lines("RollArea")[0].begins_with("d10: ")], [true, true])
		p.eq("focus", p.focus(), p.node(focus)))


func test_case_131_after_case_96() -> String:
	return _after(Continue.unpaid_cost(), 10, [PLACED, Screen.SLOT_LOST, Screen.SKIPPED],
			["Done", Cases.NOT_PAID, "Not carried out"], "RollButton")


## The question of the next step is open, and its form is filled in before closing.
func test_case_131_after_case_98() -> String:
	return _after(Continue.you_die(), 10, [PLACED, Screen.SLOT_LOST, Screen.GOES_ON],
			["Done", "Now"], "NameBox")


func test_case_131_after_case_99() -> String:
	var story := Story.new(Screen.rolled.bind([Continue.DIE]),
			Continue.TOGETHER + ["prove_it_was_real", Continue.TEXT, Continue.PLACE])
	return _after(story, 10, [PLACED, Screen.SLOT_LOST, Screen.OVER], ["Done"], "RollButton")


func test_case_131_after_case_105_with_uncheck_nothing() -> String:
	return _after(Others.completes_the_project(), 11, [Cases.PRICE_CANCELLED, Screen.OVER], ["Done"],
			"RollButton")


## One game, closed after a refused answer at every question that can refuse one.
func test_a_refused_answer_is_forgotten() -> String:
	var problems := ""
	for story: Story in [Continue.unpaid_cost(), Continue.you_die()]:
		var p: Line = story.start.call()
		var refused := 0
		for i: int in Continue.EVERY.size():
			if p.node("SendButton") != null:
				refused += 1
				var line := ""
				match p.asked()["kind"]:
					"create_trait":
						p.type("NameBox", "A Name")
						line = "Choose Mundane or Magical."
					"write_entry":
						p.node("WritingBox").text = "t".repeat(501)
						line = "That is too long. The limit is 500 characters."
					"place_entry":
						line = "Give it a name first."
				p.press("SendButton")
				p.eq("ErrorLine at %d" % i, p.text("ErrorLine"), "Not accepted: " + line)
				p = Story.closed(p, "Wren. Prompts answered: 0.")
				p.eq("no error line at %d" % i, p.text("ErrorLine"), "")
				Story.compare(p, story.shown[i], "after Continue at %d" % i)
			p.say(story.answers[i])
		p.eq("questions that refused", refused, 9)
		Story.compare(p, story.shown[10], "when it is over")
		story.play_on(p, 10)
		problems += story.problem + p.finish()
	return problems


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
