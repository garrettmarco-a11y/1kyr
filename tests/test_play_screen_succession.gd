extends RefCounted
## A succession in the main scene: the one of hub/specs/play-screen.md, section 23.9, row
## by row, with cases 94, 121 and 123 of section 13.2. Everything is done with the controls.
##
## The other files named test_play_screen_succession_... use the class Line and the static
## functions here. "S", "Bare", "usual answers" and "Spread" are those of
## hub/specs/succession.md, section 13. P(2), R(1) are written {"pa": 2, "ra": 1}.

const Shared := preload("res://tests/test_play_screen.gd")
const States := preload("res://tests/succession_states.gd")
const Reload := preload("res://tests/test_saved_game_reload.gd")
const Lines := preload("res://tests/test_game_succession.gd")
const Game := preload("res://scripts/sim/game.gd")

const DIE := {"kind": "die"}
const TEXT := "I write it down; the lamp goes out."
const NEW := "Somewhere new"
const NO_HEIR := "Heir: none. If you die now, the line ends."
const TOOK_OVER := ("Wren takes over and is no longer a Character. You have no Heir now."
		+ " If you die without one, the line ends.")
const OPENING := ("Your new wizard will have access to the same Resources and Characters"
		+ " as well as the Archive.")
const SKILLS := "These can represent mundane abilities or magical spells and abilities."
const PRICE := "If it completes a Project, the line loses neither a Tradition nor a slot."
const KEEP := "Keep which Project? The others are lost, and nothing goes to the Archive."
const SKIPPED := "The succession is over. The rest of the prompt is skipped. Roll to go on."
const GOES_ON := "The succession is over. The prompt goes on."
const OVER := "The succession is over. Roll to go on."
const SLOT_LOST := "The line loses a slot for good. It has 4 slots now."
const STEPS := {
	2: "Succession, step 2 of 5: Skills", 3: "Succession, step 3 of 5: Relationships",
	4: "Succession, step 4 of 5: Projects", 5: "Succession, step 5 of 5: The price",
}

## Turns 1 to 6 of section 11.1: d10, d6 and the answers.
const TURNS := [
	[5, 1, [{"name": "Orla Finch", "type": "magical", "disposition": "neutral"}, 2, "grimoire",
		"Orla sells me a jar of quiet at the night market.", {"option": "new", "name": "The Night Market"},
		{"name": "A Jar of Quiet", "type": "magical"}]],
	[1, 3, ["Dana asks what I did this week; I tell her the plot of a film.", "family",
		{"name": "Listen Through Walls", "type": "magical"}]],
	[2, 2, ["relationship_1", "encounter_1", "experiment",
		"I ward the room again, from the inside this time.", "prove_it_was_real"]],
	[2, 1, [1, "I read the grimoire aloud to the jar; the page comes up blank.",
		"learn_to_read_the_grimoire", 1, "resource_1"]],
	[3, 3, [{"name": "The Lodger", "type": "magical", "disposition": "hostile"},
		"I leave out a saucer of silence and wait for the Lodger to feed.",
		{"option": "new", "name": "Starve the Lodger"}, "skill_1"]],
	[3, 3, ["patient_book_magic", "dana", "encounter",
		"At the funeral Marcus asks how she fell; I say I was at work.", "the_office"]],
]
const TURN_7 := "The jar opens by itself at three; I measure the quiet it lets out."
const HOW_11 := ("Prompt 5, second entry asked for a cost: lose a Resource."
		+ " Nothing was left that could pay it.")
const LEARN := ("Keep Learn to Read the Grimoire (2 of 3)"
		+ "\nI copy one page of the grimoire until the ink moves; I do not sleep."
		+ "\nI read the grimoire aloud to the jar; the page comes up blank.")
const PROVE := ("Keep Prove It Was Real (2 of 3)"
		+ "\nWren and I ward an empty room; something knocks from inside."
		+ "\nI ward the room again, from the inside this time.")
const STARVE := ("Keep Starve the Lodger (2 of 3)"
		+ "\nI leave out a saucer of silence and wait for the Lodger to feed."
		+ "\nThe jar opens by itself at three; I measure the quiet it lets out.")
const TEACHER := "I open the shop with my teacher's keys; nobody asks whose they were."
const ATLAS := "Marcus comes for a forwarding address; I sell him an atlas."
const KNOCK := "I knock first this time; the empty room is polite about it."
const WHICH_RELATIONSHIP := "Which Relationship does this go in?"
const WHICH_PROJECT := "Which Project does this go in?"
## The ten rows of 23.9: the step, HappenedLines, QuestionHeading, QuestionNotes, the
## buttons under Options, and the first control.
const ROWS := [
	[2, ["Your Experiment is in Starve the Lodger.", TOOK_OVER, "Every Skill of the first wizard is lost."],
		"Name your new Skill: 1 of 3", [SKILLS], [], "NameBox"],
	[2, ["Mend a Spine is gained."], "Name your new Skill: 2 of 3", [SKILLS], [], "NameBox"],
	[2, ["Hear Paper Breathe is gained."], "Name your new Skill: 3 of 3", [SKILLS], [], "NameBox"],
	[3, ["Lie About the Till is gained.",
		"Every Relationship of the first wizard is lost. Nothing goes to the Archive."],
		"Write one sentence: an Encounter, 1 of 2", ["Create an Encounter involving your previous wizard."],
		[], "WritingBox"],
	[3, [], WHICH_RELATIONSHIP, [TEACHER], [], "NameBox"],
	[3, ["Your Encounter is in The Bookshop."], "Write one sentence: an Encounter, 2 of 2",
		["Create an Encounter with either a Resource or another Character."], [], "WritingBox"],
	[3, [], WHICH_RELATIONSHIP, [ATLAS], ["The Bookshop (1 of 3)"], ""],
	[4, ["Your Encounter is in People Who Ask."], KEEP, [], [LEARN, PROVE, STARVE], ""],
	[4, ["Learn to Read the Grimoire is lost.", "Starve the Lodger is lost."],
		"Write one sentence: an Experiment", ["Create a new Experiment.", PRICE], [], "WritingBox"],
	[4, [], WHICH_PROJECT, [KNOCK], ["Prove It Was Real (2 of 3)"], ""],
]

## The same ten answers, for Line.say_all().
const ANSWERS := [
	{"name": "Mend a Spine", "type": "mundane"}, {"name": "Hear Paper Breathe", "type": "magical"},
	{"name": "Lie About the Till", "type": "mundane"}, TEACHER, {"name": "The Bookshop"}, ATLAS,
	{"name": "People Who Ask"}, "prove_it_was_real", KNOCK, {"name": "Answer the Knocking"},
]

var _script_errors := Shared.Errors.new()


## The main scene with a line of wizards in it. Every answer is given with the controls,
## and after each that was accepted, and each roll, check_shown() looks at the screen.
class Line extends "res://tests/test_play_screen.gd".Play:
	## The folder of a made-up pack, kept as long as this is.
	var pack_disk: Shared.Folder
	## Which answers succeed() gives.
	var spread := false
	var into_kept := false  # the Experiment goes in the kept Project

	func _init(folder: String = Shared.RITUAL, with_seed: int = 1, start_with: String = "ready_made",
			with_disk: Shared.Folder = null, with_pack_disk: Shared.Folder = null) -> void:
		pack_disk = with_pack_disk
		super(folder, with_seed, start_with, with_disk)

	## The program closed and started again, up to the start screen.
	func closed(with_seed: int = 99) -> Line:
		screen.free()
		var next := Line.new(pack_folder, with_seed, "", disk, pack_disk)
		next.problems = problems
		next.spread = spread
		next.into_kept = into_kept
		return next

	func go_on() -> void:
		press("ContinueButton")
		check_shown("after Continue")

	func roll() -> void:
		press("RollButton")
		check_shown("after the roll")

	# Answering.

	## Answers in the form the rules take it, with the controls, and must be accepted. For
	## a new container only the name is given, as {"name": ...}.
	func say(value: Variant) -> void:
		var before: Dictionary = screen.game.to_data()
		var kind: String = asked().get("kind", "")
		send(value)
		eq("%s was accepted: %s" % [kind, value], screen.game.to_data() == before, false)
		check_shown("after %s: %s" % [kind, value])

	func say_all(values: Array) -> void:
		for value: Variant in values:
			say(value)

	func send(value: Variant) -> void:
		if value is Dictionary:
			fill_in(value)
			press("SendButton")
		elif asked().get("kind") == "write_entry":
			write(value)
		else:
			pick(value)

	func fill_in(value: Dictionary) -> void:
		type("NameBox", value["name"])
		for field: Array in [["type", "TypeChoice"], ["disposition", "DispositionChoice"]]:
			if value.has(field[0]) and node(field[1]) != null:
				choose(field[1], value[field[0]].capitalize())
		if value.get("is_heir", false):
			press("HeirBox")

	func asked() -> Dictionary:
		return screen.game.request()

	func usual_answer() -> Variant:
		var request := asked()
		match request["kind"]:
			"create_trait":
				return {"name": "Skill %d of wizard %d" % [request["number"], screen.game.line().size()],
						"type": "mundane"}
			"write_entry":
				return TEXT
			"place_entry":
				var joins := into_kept
				if request["succession_step"] == 3:
					joins = request["number"] > 1 and not spread
				return request["options"][0] if joins else {"name": NEW}
		return Shared.Play.option_ids(request)[0]

	## Gives the usual answers until this kind of question is open, or to the end of this
	## succession. Returns the kinds answered.
	func succeed(until: String = "", number: int = 1) -> Array:
		var kinds := []
		var wizards: int = screen.game.line().size()
		eq("a succession is on", is_shown("SuccessionArea"), true)
		while asked().get("step_kind") == "succession" and screen.game.line().size() == wizards \
				and problems.is_empty() and kinds.size() < 40:
			if asked()["kind"] == until and asked()["number"] == number:
				return kinds
			kinds.append(asked()["kind"])
			say(usual_answer())
		if until != "":
			problems.append("%s %d was not asked" % [until, number])
		return kinds

	# Looking.

	func text(node_name: String) -> Variant:
		return null if node(node_name) == null else node(node_name).text

	func standing() -> Array:
		return ["WhoLine", "HowLine", "NowLine", "StepLine"].map(text)

	func happened() -> Array:
		return lines("HappenedLines")

	func option_texts() -> Array:
		return options().map(func(button: Button) -> String: return button.text)

	## The question, its notes and its buttons.
	func shows(heading: String, notes: Array, buttons: Array) -> void:
		eq("QuestionHeading", text("QuestionHeading"), heading)
		eq("QuestionNotes", lines("QuestionNotes"), notes)
		eq("Options", option_texts(), buttons)

	func save_file() -> PackedByteArray:
		return disk.files()["game.sav"]


# --- Starts ---


## The folder of the pack S: one prompt that wraps whose entries have these steps, and two
## more that have none. data is its succession data, or {} for "S without data".
static func pack_disk_of(entries: Array, wizard: Dictionary = {}, limit: Variant = null,
		data: Dictionary = States.DATA) -> Shared.Folder:
	var made := Shared.Folder.new()
	var contents := {
		"pack.json": {"name": "S", "wraps": true, "prompt_limit": limit},
		"prompts.json": {"prompts": [{"number": 1, "entries": (entries + [[], []]).map(
				func(steps: Array) -> Dictionary: return {"text": "A bell rings.", "steps": steps})}]},
		"wizard.json": wizard if not wizard.is_empty() else Shared.ritual_wizard(),
	}
	if not data.is_empty():
		contents["succession.json"] = data
	for file_name: String in contents:
		made.write(file_name, JSON.stringify(contents[file_name]).to_utf8_buffer())
	return made


## S before its first roll.
static func opened(entries: Array, wizard: Dictionary = {}, limit: Variant = null,
		data: Dictionary = States.DATA) -> Line:
	var pack := pack_disk_of(entries, wizard, limit, data)
	var p := Line.new(pack.path, 1, "ready_made", null, pack)
	p.check_shown("before the first roll")
	return p


## S after the roll that opens its first entry.
static func rolled(steps: Array, wizard: Dictionary = {}, limit: Variant = null,
		data: Dictionary = States.DATA) -> Line:
	var p := opened([steps], wizard, limit, data)
	p.roll()
	return p


## The same with this many slots, or with a made wizard and starting lines: made with the
## rules, saved, and opened with "Continue".
static func rolled_with_slots(steps: Array, wizard: Dictionary, slots: int, made_wizard: Dictionary = {},
		starting_lines: Array = []) -> Line:
	var pack := pack_disk_of([steps], wizard)
	var p := on_save(Reload.Filed.new(PackLoader.new().load_pack(pack.path)["pack"], 1, made_wizard,
			starting_lines, {"MAX_ACTIVE_CONTAINERS": slots}))
	p.roll()
	return p


## The scene that has gone on with this game of the rules.
static func on_save(game: Reload.Filed) -> Line:
	var disk := Shared.Folder.new()
	var p := Line.new(Shared.RITUAL, 99, "", disk)
	p.eq("saved", SaveFiles.new(disk.path).save(game.data())["error"], "")
	p.eq("the rules", game.finish(), "")
	p = p.closed()
	p.go_on()
	return p


## Case 94 before turn 7. The next roll of the saved generator is 2 and 1.
static func before_turn_7() -> Line:
	var ritual := Reload.ritual()
	var wizard: Dictionary = ritual["wizard"].duplicate(true)
	wizard["skills"] = []
	wizard["resources"] = wizard["resources"].filter(
			func(item: Dictionary) -> bool: return item["id"] == "grimoire")
	var game := Reload.Filed.new(ritual, 72, wizard)
	for turn: Array in TURNS:
		game.roll(turn[0], turn[1])
		game.say_all(turn[2])
	return on_save(game)


## The same after the answer that kills.
static func at_the_death() -> Line:
	var p := before_turn_7()
	p.roll()
	p.say_all([TURN_7, "project_1"])
	return p


# --- Case 94 ---


func _row(p: Line, number: int) -> void:
	var row: Array = ROWS[number - 1]
	var before := p.problems.size()
	p.eq("SuccessionArea", p.standing(), ["The first wizard has died.", HOW_11, "You are now Wren.",
			STEPS[row[0]]])
	p.eq("HappenedLines", p.happened(), row[1])
	p.eq("SuccessionText", p.text("SuccessionText"), OPENING if number == 1 else null)
	p.shows(row[2], row[3], row[4])
	p.eq("ErrorLine", p.text("ErrorLine"), "")
	p.eq("focus", p.focus(), p.options()[0] if row[5] == "" else p.node(row[5]))
	p.eq("marks", p.statuses(), ["Done", "Not paid: the wizard died"])
	p.has_line("TopBar", "Answered: 6 of 12")
	for i: int in range(before, p.problems.size()):
		p.problems[i] = "row %d: %s" % [number, p.problems[i]]


func _type(p: Line, text: String) -> void:
	for letter: String in text:
		p.key(KEY_NONE, {"unicode": letter.unicode_at(0)})


## Types a name, and chooses a type that is so many Tabs away.
func _name_skill(p: Line, skill: String, tabs: int) -> void:
	_type(p, skill)
	for i: int in tabs:
		p.key(KEY_TAB)
	p.key(KEY_ENTER)
	while p.focus() != p.node("SendButton") and p.focus() != p.node("NameBox"):
		p.key(KEY_TAB)
	p.key(KEY_ENTER)


func _write(p: Line, text: String) -> void:
	_type(p, text)
	p.key(KEY_ENTER, {"ctrl_pressed": true})


## Only keys, from the first question to the roll after the succession.
func test_case_94_every_text_of_23_9() -> String:
	# succession_states.gd has the record of 11.2 written by hand, and
	# test_game_succession_section_11.gd compares it with the spec.
	var by_hand := States.section_11()
	var shown := by_hand.shown()
	var sheet := shown.lines("RecordSheet")
	var problem := shown.finish()

	var p := before_turn_7()
	p.roll()
	var roll := ["d10: 2   d6: 1", "Move: +1, forward from prompt 4.",
			"You land on prompt 5, second entry."]
	p.eq("RollArea in turn 7", p.lines("RollArea"), roll)
	p.say_all([TURN_7, "project_1"])
	_row(p, 1)
	_name_skill(p, "Mend a Spine", 1)
	_row(p, 2)
	_name_skill(p, "Hear Paper Breathe", 2)
	_row(p, 3)
	_name_skill(p, "Lie About the Till", 1)
	_row(p, 4)
	_write(p, TEACHER)
	_row(p, 5)
	_type(p, "The Bookshop")
	p.key(KEY_ENTER)
	_row(p, 6)
	_write(p, ATLAS)
	_row(p, 7)
	p.key(KEY_TAB)
	_type(p, "People Who Ask")
	p.key(KEY_ENTER)
	_row(p, 8)
	p.key(KEY_DOWN)
	p.key(KEY_ENTER)
	_row(p, 9)
	_write(p, KNOCK)
	_row(p, 10)
	p.key(KEY_TAB)
	_type(p, "Answer the Knocking")
	p.key(KEY_ENTER)

	p.check_shown("when it is over")
	p.eq("SuccessionArea", p.node("SuccessionArea"), null)
	p.eq("RollArea", p.lines("RollArea"), roll)
	p.eq("RequestArea", p.lines("RequestArea"), ["Your Experiment is in Answer the Knocking.",
			SLOT_LOST, SKIPPED, "Roll", "Someone has died of age", ""])
	p.eq("focus", p.focus(), p.node("RollButton"))
	p.has_line("TopBar", "Answered: 7 of 12")
	p.eq("marks", p.statuses(), ["Done", "Not paid: the wizard died"])
	p.eq("SlotsLine", p.text("SlotsLine"), "4 of 4 slots used")
	p.eq("SlotsBeganLine", p.text("SlotsBeganLine"), "The line began with 5.")
	p.eq("HeirLine", p.text("HeirLine"), NO_HEIR)
	p.eq("name", p.lines("RecordSheet").slice(0, 3), ["Record sheet", "Name", "Wren"])
	p.eq("sheet", p.lines("RecordSheet"), sheet)
	p.eq("history", p.screen.game.history(), by_hand.state["history"])
	p.eq("line", p.screen.game.line(), by_hand.state["line"])

	p.key(KEY_ENTER)
	p.check_shown("after the next roll")
	p.eq("the next press rolls", [p.asked().is_empty(), p.lines("RollArea") == roll], [false, false])
	p.eq("nothing of it is left", p.happened(), [])
	return problem + p.finish()


# --- Case 123 ---


func _rows_of_the_line(p: Line) -> Array:
	return p.screen.find_children("WizardRow*", "Label", true, false).map(
			func(label: Label) -> String: return label.text)


func test_case_123_the_sheet_during_the_succession_and_after_it() -> String:
	var p := at_the_death()
	for when: String in ["at once", "after it"]:
		if when == "after it":
			p.say_all(ANSWERS)
		p.eq("top " + when, p.lines("RecordSheet").slice(1, 4),
				["Name", "Wren", "Concept of the first wizard"])
		p.eq("Wren among the Characters " + when, p.lines("RecordSheet").any(
				func(line: String) -> bool: return line.begins_with("Wren, a bookseller")), false)
		p.eq("HeirLine " + when, p.text("HeirLine"), NO_HEIR)
		p.eq("line " + when, _rows_of_the_line(p), [
				"1. The first wizard: died on prompt 5, second entry, unable to lose a Resource",
				"2. Wren: the wizard now"])
		p.eq("slots " + when, [p.text("SlotsLine"), p.text("SlotsBeganLine")],
				["5 of 5 slots used", null] if when == "at once"
				else ["4 of 4 slots used", "The line began with 5."])
	return p.finish()


# --- Case 121 ---


func test_case_121_played_on_to_the_end() -> String:
	var p := at_the_death()
	p.say_all(ANSWERS)
	var actions := 0
	while p.screen.game.state() != "game_over" and actions < 100 and p.problems.is_empty():
		actions += 1
		if p.screen.game.state() == "ready_to_roll":
			p.press("RollButton")
		else:
			p.answer_any()
	var summary: Dictionary = p.screen.game.summary()
	var expected := []
	for number: int in [1, 2]:
		expected.append("The first wizard" if number == 1 else "Wren, wizard 2 of the line")
		for line: Dictionary in summary["history"]:
			if line["wizard"] == number:
				expected.append_array([Wording.history_heading(line), line["text"]])
	p.eq("list", p.lines("HistoryList"), expected)
	p.eq("lines of the first wizard", summary["history"].filter(
			func(line: Dictionary) -> bool: return line["wizard"] == 1).size(), 7)
	p.eq("every line is there", expected.size(), 2 + 2 * summary["history"].size())
	return p.finish()


# --- "Continue" ---


## One question after an unpaid cost and one after "you die". The rest of case 130 is not
## here.
func test_continue_at_a_question_of_both_deaths() -> String:
	var problems := ""
	for how: String in ["unpaid_cost", "prompt_death"]:
		var p := at_the_death() if how == "unpaid_cost" else rolled([DIE, {"kind": "gain_resource"}])
		p.eq("death", p.screen.game.line()[0]["death"]["reason"], how)
		if how == "prompt_death":
			p.succeed("keep_project")
		var before := p.visible()
		var data: Dictionary = p.screen.game.to_data()
		p.eq("there is something to compare", p.standing().has(null), false)
		var standing := p.standing()
		p = p.closed()
		p.eq("ContinueLine", p.text("ContinueLine").begins_with("Wren. Prompts answered: "), true)
		p.go_on()
		p.eq("SuccessionArea", p.standing(), standing)
		p.eq("everything on the screen", p.visible(), before)
		p.eq("the state of the rules", p.screen.game.to_data(), data)
		p.succeed()
		problems += p.finish()
	return problems


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
