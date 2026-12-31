extends RefCounted
## A save that fails during a succession: case 132 of hub/specs/play-screen.md, section
## 13.2. Each failure is a real one, as in test_play_screen_failed_save.gd. The class Story
## is explained in test_play_screen_succession_continue.gd.

const Continue := preload("res://tests/test_play_screen_succession_continue.gd")
const Failed := preload("res://tests/test_play_screen_failed_save.gd")
const Screen := Continue.Screen
const Shared := Continue.Shared
const Lines := Continue.Lines
const Line := Continue.Line
const Story := Continue.Story

var _script_errors := Shared.Errors.new()


## Case 95 before the answer that kills. Continue.unpaid_cost() begins after it.
func _before_the_death() -> Line:
	var p := Screen.rolled([Shared.WRITE_EXPERIMENT, Shared.CHECK, Continue.GAIN_RESOURCE], Lines.bare())
	p.say(Continue.TEXT)
	return p


## The screen of a game that saves, with SaveLine over it and an older file.
func _fails(p: Line, want: Dictionary, file: PackedByteArray, when: String) -> void:
	p.eq("SaveLine " + when, p.text("SaveLine"), Failed.SAVED_BEFORE)
	var expected := want.duplicate()
	expected["SaveLine"] = [Failed.SAVED_BEFORE]
	expected["file"] = file
	expected.erase("the whole screen")
	Story.compare(p, expected, when)
	p.eq("the rest of the screen " + when, p.visible().filter(
			func(shown: Array) -> bool: return shown[1] != Failed.SAVED_BEFORE), want["the whole screen"])


## SaveLine is over the whole width, above both columns, with SuccessionArea below it.
func _line_is_on_top(p: Line, when: String) -> void:
	await p.frame()
	await p.frame()
	var line := p.node("SaveLine").get_global_rect()
	var area := p.node("SuccessionArea").get_global_rect()
	var sheet := p.node("RecordSheet").get_global_rect()
	p.eq("SaveLine is above both " + when, [line.size.y > 0, line.end.y <= area.position.y,
			line.end.y <= sheet.position.y, line.position.y >= p.node("TopBar").get_global_rect().end.y],
			[true, true, true, true])
	p.eq("SaveLine is over both columns " + when,
			[line.position.x <= area.position.x, line.end.x >= sheet.end.x], [true, true])


func test_case_132_saving_fails_and_works_again() -> String:
	var story := Continue.unpaid_cost()
	var p := _before_the_death()
	var file := p.save_file()
	p.disk.make_folder(Failed.IN_THE_WAY)
	p.say("prove_it_was_real")
	_fails(p, story.shown[0], file, "after the answer that kills")
	await _line_is_on_top(p, "after the answer that kills")
	for i: int in 2:
		p.say(story.answers[i])
		_fails(p, story.shown[i + 1], file, "after answer %d" % i)
		await _line_is_on_top(p, "after answer %d" % i)
	p.disk.remove(Failed.IN_THE_WAY)
	p.eq("it is there until the next answer", p.text("SaveLine"), Failed.SAVED_BEFORE)
	p.say(story.answers[2])
	p.eq("SaveLine is gone", p.node("SaveLine"), null)
	Story.compare(p, story.shown[3], "after a save that worked")

	p = Story.closed(p, "Wren. Prompts answered: 0.")
	Story.compare(p, story.shown[3], "after Continue")
	story.play_on(p, 3)
	return story.problem + p.finish()


## Every save since before the death has failed, so the first wizard is alive again.
func test_case_132_closed_while_saving_fails() -> String:
	var story := Continue.unpaid_cost()
	var p := _before_the_death()
	var saved := Story.reading(p)
	p.disk.make_folder(Failed.IN_THE_WAY)
	p.say("prove_it_was_real")
	p.say_all(story.answers.slice(0, 2))
	p.eq("SaveLine before closing", p.text("SaveLine"), Failed.SAVED_BEFORE)
	p = Story.closed(p, "The ready-made wizard. Prompts answered: 0.")
	Story.compare(p, saved, "after Continue")

	p.say("prove_it_was_real")
	_fails(p, story.shown[0], saved["file"], "after the answer that kills, again")
	p.disk.remove(Failed.IN_THE_WAY)
	story.play_on(p, 0)
	return story.problem + p.finish()


## The last save that worked is at a question of the succession, and the scene is closed
## when the succession is over.
func test_case_132_closed_after_a_succession_that_was_not_saved() -> String:
	var story := Continue.you_die()
	var p: Line = story.start.call()
	p.say(story.answers[0])
	p.disk.make_folder(Failed.IN_THE_WAY)
	for i: int in range(1, 10):
		p.say(story.answers[i])
		_fails(p, story.shown[i + 1], story.shown[1]["file"], "after answer %d" % i)
	p.eq("it is over", p.node("SuccessionArea"), null)
	p = Story.closed(p, "Wren. Prompts answered: 0.")
	Story.compare(p, story.shown[1], "after Continue")
	p.disk.remove(Failed.IN_THE_WAY)
	story.play_on(p, 1)
	return story.problem + p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
