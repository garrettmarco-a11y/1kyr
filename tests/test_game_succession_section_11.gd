extends RefCounted
## Case 112 of hub/specs/succession.md: the whole of section 11, with its rolls and answers
## on the Ritual prompts. After every action the class Line of test_game_succession.gd
## checks that the data fits a save and that a game made from it shows the same request.

const Lines := preload("res://tests/test_game_succession.gd")
const Shared := preload("res://tests/test_game.gd")
const SPEC := "res://hub/specs/succession.md"
const Line := Lines.Line

const LEARN := "learn_to_read_the_grimoire"
const PROVE := "prove_it_was_real"
## The ten answers of 11.2, with what each request must be.
const QUESTIONS := [
	[2, "create_trait", 1, 3, [], {"name": "Mend a Spine", "type": "mundane"}],
	[2, "create_trait", 2, 3, [], {"name": "Hear Paper Breathe", "type": "magical"}],
	[2, "create_trait", 3, 3, [], {"name": "Lie About the Till", "type": "mundane"}],
	[3, "write_entry", 1, 2, [], "I open the shop with my teacher's keys; nobody asks whose they were."],
	[3, "place_entry", 1, 2, ["new"], {"option": "new", "name": "The Bookshop"}],
	[3, "write_entry", 2, 2, [], "Marcus comes for a forwarding address; I sell him an atlas."],
	[3, "place_entry", 2, 2, ["relationship_2", "new"], {"option": "new", "name": "People Who Ask"}],
	[4, "keep_project", 1, 1, [LEARN, PROVE, "project_1"], PROVE],
	[4, "write_entry", 1, 1, [], "I knock first this time; the empty room is polite about it."],
	[4, "place_entry", 1, 1, [PROVE, "new"], {"option": "new", "name": "Answer the Knocking"}],
]

var _script_errors := Shared.ScriptErrors.new()


## The first JSON block after this text in the spec, with whole numbers.
func _printed(after: String) -> Variant:
	var spec := FileAccess.get_file_as_string(SPEC).replace("\r", "")
	return Lines.State.Saved.whole_numbers(JSON.parse_string(
			spec.get_slice(after, 1).get_slice("```json\n", 1).get_slice("\n```", 0)))


## Turns 1 to 7 of 11.1, up to the death.
func _at_the_death() -> Line:
	var ritual := Lines.States.Reload.ritual()
	ritual["succession"] = Lines.States.DATA.duplicate(true)
	var wizard: Dictionary = ritual["wizard"].duplicate(true)
	wizard["skills"] = []
	wizard["resources"] = wizard["resources"].filter(
			func(item: Dictionary) -> bool: return item["id"] == "grimoire")
	var p := Line.new(ritual, wizard)
	for turn: Array in [
		[5, 1, 5, 1, [{"name": "Orla Finch", "type": "magical", "disposition": "neutral"}, 2, "grimoire",
			"Orla sells me a jar of quiet at the night market.", {"option": "new", "name": "The Night Market"},
			{"name": "A Jar of Quiet", "type": "magical"}]],
		[1, 3, 3, 1, ["Dana asks what I did this week; I tell her the plot of a film.", "family",
			{"name": "Listen Through Walls", "type": "magical"}]],
		[2, 2, 3, 2, ["relationship_1", "encounter_1", "experiment",
			"I ward the room again, from the inside this time.", PROVE]],
		[2, 1, 4, 1, [1, "I read the grimoire aloud to the jar; the page comes up blank.", LEARN, 1, "resource_1"]],
		[3, 3, 4, 2, [{"name": "The Lodger", "type": "magical", "disposition": "hostile"},
			"I leave out a saucer of silence and wait for the Lodger to feed.",
			{"option": "new", "name": "Starve the Lodger"}, "skill_1"]],
		[3, 3, 4, 3, ["patient_book_magic", "dana", "encounter",
			"At the funeral Marcus asks how she fell; I say I was at work.", "the_office"]],
		[2, 1, 5, 2, ["The jar opens by itself at three; I measure the quiet it lets out.", "project_1"]],
	]:
		var rolled: Dictionary = p.roll(turn[0], turn[1])["roll"]
		p.eq("prompt and entry", [rolled["prompt"], rolled["entry"]], [turn[2], turn[3]])
		p.say_all(turn[4])
	return p


func _answer(p: Line, from: int, to: int) -> void:
	for i: int in range(from, to + 1):
		var row: Array = QUESTIONS[i - 1]
		p.asks_in(row[0], row[1], row[4], {"step": 2, "number": row[2], "total": row[3]})
		p.say(row[5])


## Each as name, kind and entries.
func _boxes(p: Line, state: String) -> Array:
	return p.g.record()["containers"].filter(
			func(box: Dictionary) -> bool: return box["state"] == state).map(
			func(box: Dictionary) -> Array: return [box["name"], box["kind"], box["entries"]])


## Each as name, checked and lost, or alive, is_heir and became_wizard.
func _traits(p: Line, kind: String) -> Array:
	var fields: Array = {
		"skill": ["name", "checked", "lost"], "resource": ["name", "lost"],
		"tradition": ["name", "checked", "lost"], "character": ["name", "alive", "is_heir", "became_wizard"],
	}[kind]
	return p.g.record()["traits"].filter(
			func(item: Dictionary) -> bool: return item["kind"] == kind).map(
			func(item: Dictionary) -> Array:
				return fields.map(func(field: String) -> Variant: return item[field]))


func test_case_112_the_whole_of_section_11() -> String:
	var p := _at_the_death()
	# The record at the death. What step 1 and the loss of the Skill changed is said there.
	p.eq("count and slots", [p.g.count(), p.slots(), p.active().size()], [6, 5, 5])
	p.eq("active", _boxes(p, "active"), [
		["Family", "relationship", ["chalk_on_the_floorboards", "encounter_2"]],
		["The Office", "relationship", ["a_report_i_forgot", "encounter_3"]],
		["Learn to Read the Grimoire", "project", ["until_the_ink_moves", "experiment_2"]],
		["Prove It Was Real", "project", ["warding_an_empty_room", "experiment_1"]],
		["Starve the Lodger", "project", ["experiment_3", "experiment_4"]],
	])
	p.eq("lost", _boxes(p, "lost"), [["The Night Market", "relationship", []]])
	p.eq("Archive", p.g.record()["archive"], ["encounter_1"])
	p.eq("Skills", _traits(p, "skill"), [["Listen Through Walls", true, true]])
	p.eq("Characters", _traits(p, "character"), [
		["Dana", false, false, false], ["Marcus", true, false, false], ["Wren", true, false, true],
		["Orla Finch", true, false, false], ["The Lodger", true, false, false],
	])
	p.eq("noted", p.g.succession(), {
		"stage": "skills", "number": 1, "traditions_held": 1, "margin_at_death": -4,
		"goes_on": false, "project_completed": false,
	})
	var kept := ["resource", "tradition", "character"].map(
			func(kind: String) -> Array: return _traits(p, kind))

	_answer(p, 1, 3)
	p.eq("after answer 3", _boxes(p, "lost").map(func(box: Array) -> String: return box[0]),
			["Family", "The Office", "The Night Market"])
	_answer(p, 4, 4)
	p.has("encounter_4", "state", "pending")
	p.eq("history line", p.g.history().back(), {
		"turn": 7, "prompt": 5, "entry": 2, "id": "encounter_4", "kind": "encounter",
		"text": QUESTIONS[3][5], "wizard": 2,
	})
	_answer(p, 5, 6)
	p.eq("the save at question 7", p.data()["game"]["succession"],
			_printed("**`game.succession` in the save,** while question 7 is open:"))
	_answer(p, 7, 10)

	p.ready(7)
	p.eq("last events", p.last["events"].slice(-2), [{"event": "slots", "slots": 4},
			{"event": "succession_over", "price": "slot", "steps_left": false}])
	p.eq("slots", [p.slots(), p.active().size()], [4, 4])
	p.eq("active", _boxes(p, "active"), [
		["Prove It Was Real", "project", ["warding_an_empty_room", "experiment_1"]],
		["The Bookshop", "relationship", ["encounter_4"]],
		["People Who Ask", "relationship", ["encounter_5"]],
		["Answer the Knocking", "project", ["experiment_5"]],
	])
	p.eq("lost", _boxes(p, "lost").map(func(box: Array) -> String: return box[0]),
			["Family", "The Office", "Learn to Read the Grimoire", "The Night Market", "Starve the Lodger"])
	p.eq("lost entries", p.ids_of("entries", func(entry: Dictionary) -> bool: return entry["state"] == "lost"), [
		"chalk_on_the_floorboards", "a_report_i_forgot", "until_the_ink_moves", "encounter_2",
		"experiment_2", "experiment_3", "encounter_3", "experiment_4",
	])
	p.eq("Archive", p.g.record()["archive"], ["encounter_1"])
	p.eq("Skills", _traits(p, "skill"), [
		["Listen Through Walls", true, true], ["Mend a Spine", false, false],
		["Hear Paper Breathe", false, false], ["Lie About the Till", false, false],
	])
	p.eq("Skill ids", p.held("skill"), ["skill_2", "skill_3", "skill_4"])
	p.eq("Resources, Traditions and Characters", ["resource", "tradition", "character"].map(
			func(kind: String) -> Array: return _traits(p, kind)), kept)
	p.eq("Resources", _traits(p, "resource"), [["A Water-Stained Grimoire", true], ["A Jar of Quiet", true]])
	p.eq("Traditions", _traits(p, "tradition"), [["Patient Book-Magic", true, false]])
	p.eq("line", p.g.line(), _printed("**The line afterwards:**"))
	p.eq("history", p.g.history().map(func(line: Dictionary) -> Array:
		return [line["turn"], line["prompt"], line["entry"], line["id"], line["wizard"]]), [
			[1, 5, 1, "encounter_1", 1], [2, 3, 1, "encounter_2", 1], [3, 3, 2, "experiment_1", 1],
			[4, 4, 1, "experiment_2", 1], [5, 4, 2, "experiment_3", 1], [6, 4, 3, "encounter_3", 1],
			[7, 5, 2, "experiment_4", 1], [7, 5, 2, "encounter_4", 2], [7, 5, 2, "encounter_5", 2],
			[7, 5, 2, "experiment_5", 2],
		])

	# The screens were built on this state written by hand; the rules come to the same.
	var by_hand: Dictionary = Lines.States.section_11().state
	for part: String in ["count", "history", "line", "succession", "ending", "movement", "traits"]:
		p.eq("%s written by hand" % part, by_hand[part], p.g.to_data()[part])
	for part: String in ["containers", "entries", "archive", "slots"]:
		p.eq("%s written by hand" % part, by_hand["containers"][part], p.g.record()[part])
	return p.finish()


## 11.3, the first of the two other ways.
func test_section_11_3_the_project_is_completed() -> String:
	var p := _at_the_death()
	_answer(p, 1, 9)
	p.say(PROVE)
	p.asks_in(4, "uncheck_after_completion", ["patient_book_magic", "none"], {"project_id": PROVE})
	p.say("patient_book_magic")
	p.ready(7)
	p.eq("active", p.active(), ["relationship_2", "relationship_3"])
	p.eq("slots", p.slots(), 5)
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
