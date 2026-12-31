extends RefCounted
## The play screen: whole games, the end and starting over. Case numbers are those
## of hub/specs/play-screen.md, section 13.2.

const Shared := preload("res://tests/test_play_screen.gd")
const WRITE_ENCOUNTER := Shared.WRITE_ENCOUNTER
const CHECK := Shared.CHECK
const SEEDS := 10

var _script_errors := Shared.Errors.new()


func test_case_09_whole_games() -> String:
	for with_seed in range(1, SEEDS + 1):
		var p := Shared.Play.new(Shared.RITUAL, with_seed)
		var turns := 0
		while p.screen.game.state() != "game_over" and turns < 400 and p.problems.is_empty():
			turns += 1
			p.check_shown("in turn %d" % turns)
			if p.screen.game.state() == "ready_to_roll":
				p.press("RollButton")
			else:
				p.answer_any()
		p.check_shown("at the end")
		p.eq("state", p.screen.game.state(), "game_over")
		var summary: Dictionary = p.screen.game.summary()
		p.has_line("EndArea", SuccessionWording.ending_text(summary, p.screen.game.limits(), 12, true))
		p.eq("list", p.lines("HistoryList"), _history(summary, true))
		var problem := p.finish()
		if problem != "":
			return "seed %d: %s" % [with_seed, problem]
	return ""


## What the list must hold, worked out from the summary. With succession data every wizard
## who wrote something has a heading.
func _history(summary: Dictionary, has_data: bool = false) -> Array:
	var lines := []
	var writer := 0
	for line: Dictionary in summary["history"]:
		if has_data and line["wizard"] != writer:
			writer = line["wizard"]
			lines.append(SuccessionWording.wizard_heading(summary["line"], writer))
		lines.append("%s - %s" % [Wording.prompt_heading(line["prompt"], line["entry"]),
				line["kind"].capitalize()])
		lines.append(line["text"])
	return lines if not lines.is_empty() else ["The game ended before you wrote anything."]


## Cases 31 to 37: two entries, each only one sentence, and a limit of 2.
func _two_sentences(first: String, second: String, p: Shared.Play = null) -> Shared.Play:
	if p == null:
		p = Shared.Play.new(Shared.one_prompt([[WRITE_ENCOUNTER], [WRITE_ENCOUNTER]], {}, 2))
	for text: String in [first, second]:
		p.press("RollButton")
		p.write(text)
		p.pick("family")
	return p


func test_case_31_and_32_the_end() -> String:
	var p := _two_sentences("The first.", "The second.")
	p.check("at the end")
	p.eq("left column", p.lines("EndArea"), ["The game is over",
			"You have answered all 2 prompts of this game.", "Prompts answered: 2 of 2",
			"What you wrote", "Prompt 1, first entry - Encounter", "The first.",
			"Prompt 1, second entry - Encounter", "The second.", "Start over"])
	p.eq("list", p.lines("HistoryList"), _history(p.screen.game.summary()))
	p.eq("sheet", p.lines("RecordSheet")[0], "The record at the end")
	p.has_line("TopBar", "Answered: 2 of 2")
	for list: String in ["relationships", "projects"]:
		for container: Dictionary in Shared.ritual_wizard()[list]:
			var text: String = container["entries"][0]["text"]
			p.has_line("RecordSheet", text)
			p.has_not("HistoryList", text)
	for area: String in ["RollArea", "PromptArea", "RequestArea"]:
		p.eq(area + " is shown", p.node(area).is_visible_in_tree(), false)
	return p.finish()


## Nor with an Heir, as cases 33 and 34 say.
func _without_traits() -> Dictionary:
	var wizard := Shared.ritual_wizard()
	wizard["characters"][2]["is_heir"] = false
	for list: String in ["skills", "resources", "traditions"]:
		wizard[list] = []
	return wizard


func test_case_33_a_roll_that_ends_the_game() -> String:
	var p := Shared.rolled([CHECK], _without_traits())
	p.check("at the end")
	p.has_line("EndArea", "Prompt 1, first entry asked for a cost: check a Skill."
			+ " You had nothing left that could pay it, so your wizard died.")
	p.eq("list", p.lines("HistoryList"), ["The game ended before you wrote anything."])
	p.eq("focus", p.focus(), p.node("HistoryList"))
	_start_over(p)
	p.check("after starting over")
	return p.finish()


## Another game with the ready-made wizard after the end.
func _start_over(p: Shared.Play) -> void:
	for button: String in ["StartOverButton", "ReadyMadeButton", "PutAsideButton"]:
		p.press(button)


func test_case_34_a_choice_nothing_can_pay() -> String:
	var p := Shared.rolled([{"kind": "choice", "pick": 1,
			"options": [[CHECK], [{"kind": "lose_resource"}]]}], _without_traits())
	p.has("EndArea", "asked for a cost: check a Skill or lose a Resource.")
	return p.finish()


func test_a_roll_that_finds_no_entry() -> String:
	var p := Shared.rolled([WRITE_ENCOUNTER])
	p.answer_all()
	p.press("RollButton")
	p.check("at the end")
	p.has_line("EndArea", "No prompt has an entry left for you.")
	p.has_line("EndArea", "Prompts answered: 1")
	return p.finish()


func test_case_35_a_lost_sentence_is_in_the_list() -> String:
	var p := Shared.Play.new(Shared.one_prompt([[WRITE_ENCOUNTER],
			[{"kind": "lose_entry", "entry_kind": "encounter"}, WRITE_ENCOUNTER]], {}, 2))
	p.press("RollButton")
	p.write("Soon lost.")
	p.pick("the_office")
	p.press("RollButton")
	for button: Button in p.options():
		if button.text.begins_with("Soon lost."):
			p.press_button(button)
			break
	p.write("Kept.")
	p.pick("family")
	p.check("at the end")
	p.has_line("HistoryList", "Soon lost.")
	p.has_line("HistoryList", "Kept.")
	p.has_line("RecordSheet", "Encounter, last in The Office: Soon lost.")
	return p.finish()


func test_case_36_and_37_starting_over() -> String:
	var fresh := Shared.Play.new(Shared.one_prompt([[WRITE_ENCOUNTER], [WRITE_ENCOUNTER]], {}, 2))
	var shown := fresh.everything()
	var problem := fresh.finish()
	var p := _two_sentences("The first.", "The second.")
	p.eq("focus", p.focus(), p.node("HistoryList"))
	# A stray key press does nothing.
	p.key(KEY_ENTER)
	p.key(KEY_SPACE)
	p.eq("state", p.screen.game.state(), "game_over")

	var generator := [p.rng.seed, p.rng.state]
	p.press("StartOverButton")
	p.eq("ContinueButton is first", p.focus(), p.node("ContinueButton"))
	p.eq("above the other", p.node("ContinueButton").get_index() < p.node("ReadyMadeButton").get_index(),
			true)
	for node_name: String in ["TopBar", "RecordSheet", "EndArea"]:
		p.eq(node_name, p.node(node_name), null)
	p.eq("game", p.screen.game, null)
	p.eq("the generator is not seeded again", [p.rng.seed, p.rng.state], generator)
	p.press("ReadyMadeButton")
	p.press("PutAsideButton")
	p.eq("nor by a new game", [p.rng.seed, p.rng.state], generator)
	p.eq("it is the same one", p.screen.rng, p.rng)
	p.eq("screen", p.everything(), shown)
	p.eq("focus", p.focus(), p.node("RollButton"))
	p.check("after starting over")

	_two_sentences("The third.", "The fourth.", p)
	p.eq("second list", p.lines("HistoryList"), ["Prompt 1, first entry - Encounter",
			"The third.", "Prompt 1, second entry - Encounter", "The fourth."])
	p.has_not("RecordSheet", "The first.")
	return problem + p.finish()


func test_starting_over_scrolls_to_the_top() -> String:
	var p := Shared.Play.new(Shared.one_prompt([[WRITE_ENCOUNTER]], {}, 1))
	p.screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.screen.size = Vector2(1024, 600)
	p.press("RollButton")
	p.answer_all()
	await p.frame()
	p.node("RecordSheet").scroll_vertical = 200
	p.eq("scrolled", p.node("RecordSheet").scroll_vertical, 200)
	_start_over(p)
	await p.frame()
	await p.frame()
	for area: String in ["RecordSheet", "PromptArea", "RequestArea"]:
		p.eq(area, p.node(area).scroll_vertical, 0)
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
