extends RefCounted
## The play screen with games it did not start itself: a created wizard, limits
## that are not those of balance.gd, and games that are already under way. Part 1
## of hub/specs/play-screen.md, section 22. Case numbers are those of 13.2.

const Shared := preload("res://tests/test_play_screen.gd")
const Layout := preload("res://tests/test_play_screen_layout.gd")
const Saved := preload("res://tests/test_game_state.gd").Saved
const Game := preload("res://scripts/sim/game.gd")
const CREATION_SPEC := "res://hub/specs/wizard-creation.md"
const WRITE_ENCOUNTER := Shared.WRITE_ENCOUNTER
const LOSE_PROJECT := {"kind": "lose_container", "container_kind": "project"}
const AREAS := ["TopBar", "RollArea", "PromptArea", "RequestArea", "RecordSheet"]
## Every number the screen shows, and none as in balance.gd.
const LIMITS := {
	"MAX_ACTIVE_CONTAINERS": 6,
	"MAX_ENTRIES_PER_CONTAINER": 4,
	"MAX_ARCHIVE_ENTRIES": 2,
	"TRAIT_NAME_MAX_LENGTH": 40,
	"CONTAINER_NAME_MAX_LENGTH": 30,
	"ENTRY_TEXT_MAX_LENGTH": 600,
}

var _script_errors := Shared.Errors.new()
var _layout := Layout.new()


# --- Helpers ---


## The JSON after a heading in the worked example of wizard-creation.md.
func _printed(heading: String) -> Variant:
	var example := FileAccess.get_file_as_string(CREATION_SPEC).get_slice("\n## 12.", 1)
	var block := example.get_slice(heading, 1).get_slice("```json", 1).get_slice("```", 0)
	return Saved.whole_numbers(JSON.parse_string(block))


func _ines() -> Dictionary:
	return _printed("**The created wizard:**")


func _starting_lines() -> Array:
	return _printed("**The starting lines,**")


## The screen on a pack, showing a game made here from the same pack.
func _shown(folder: String, wizard: Dictionary, lines: Array = [],
		limits: Dictionary = {}) -> Shared.Play:
	var p := Shared.Play.new(folder)
	var pack: Dictionary = PackLoader.new().load_pack(folder)["pack"]
	p.screen.show_game(Game.new(pack, p.rng, wizard, lines, limits), pack)
	return p


## The lines of the sheet after a heading, as many as asked for.
func _after(p: Shared.Play, heading: String, how_many: int) -> Array:
	var lines := p.lines("RecordSheet")
	var from := lines.find(heading) + 1
	return lines.slice(from, from + how_many)


# --- The scripts ---


func test_no_script_of_the_interface_reads_balance() -> String:
	var searched := 0
	for file: String in DirAccess.get_files_at("res://scripts/ui"):
		if file.ends_with(".gd"):
			searched += 1
			if "Balance" in FileAccess.get_file_as_string("res://scripts/ui/" + file):
				return "%s uses Balance" % file
	return "" if searched >= 7 else "only %d files were searched" % searched


# --- A created wizard ---


func test_created_wizard_before_the_first_roll() -> String:
	var wizard := _ines()
	var p := _shown(Shared.RITUAL, wizard, _starting_lines())
	p.check_shown("at the start")
	p.eq("prompt area", p.lines("PromptArea"), ["Your wizard", "Ines Marlow", wizard["concept"],
			"Your Characters, Skills, Resources and first entries are on the record sheet."
			+ " Roll to find your first prompt."])
	p.eq("roll", p.lines("RollArea"), ["No roll yet. You start on prompt 1."])
	p.eq("top of the sheet", p.lines("RecordSheet").slice(0, 7), ["Record sheet", "Name",
			"Ines Marlow", "Concept", wizard["concept"], "Projects and Relationships",
			"4 of 5 slots used"])
	p.eq("Tradition", _after(p, "Traditions (all Magical)", 1),
			["[ ] Tidal Arithmetic - linked to The Drowned Clerk"])
	p.eq("Characters", _after(p, "Characters", 5), [
			"Tomas Reik - Mundane, friendly", "Widow Halloran - Mundane, hostile",
			"Pim - Magical, neutral, Heir", "The Drowned Clerk - Magical, hostile", "Heir: Pim"])
	p.has_line("TopBar", "Answered: 0 of 12")
	p.eq("focus", p.focus(), p.node("RollButton"))
	return p.finish()


func test_case_89_the_starting_entries_begin_the_list() -> String:
	var p := _shown(Shared.one_prompt([[WRITE_ENCOUNTER]], {}, 1), _ines(), _starting_lines())
	p.press("RollButton")
	p.check("while writing")
	p.write("The bell rings twice.")
	p.pick("relationship_1")
	p.check("at the end")
	p.eq("list", p.lines("HistoryList"), [
		"Before the first prompt - Encounter",
		"Tomas brings me coffee at four; I hide the wet numbers under my sleeve.",
		"Before the first prompt - Experiment",
		"The Drowned Clerk and I add the tide tables backwards until the harbour bell rings \"once\".",
		"Before the first prompt - Encounter",
		"Widow Halloran counts my lamps aloud from her window; I wave with the wrong hand.",
		"Before the first prompt - Experiment",
		"Pim and I call fog into the jar; it knocks to be let out.",
		"Prompt 1, first entry - Encounter",
		"The bell rings twice.",
	])
	p.has_line("EndArea", "Prompts answered: 1 of 1")
	p.has_line("TopBar", "Answered: 1 of 1")
	p.eq("name at the end", _after(p, "Name", 1), ["Ines Marlow"])

	for button: String in ["StartOverButton", "ReadyMadeButton", "PutAsideButton"]:
		p.press(button)
	p.check("after starting over")
	p.eq("the ready-made wizard has no name", "Name" in p.lines("RecordSheet"), false)
	p.has_line("PromptArea", Shared.ritual_wizard()["concept"])
	p.has_not("PromptArea", "Ines Marlow")
	p.eq("history", p.screen.game.history(), [])
	return p.finish()


func test_longest_concept_is_shown_whole() -> String:
	var wizard := _ines()
	wizard["name"] = "W".repeat(80)
	var concept := "She counts lamps along the quay.\n\n" + "W".repeat(300) + "\n"
	while concept.length() < 1500:
		concept += "The tide tables answer her at night.\n"
	concept = concept.left(1499) + "."
	wizard["concept"] = concept
	var p := _shown(Shared.RITUAL, wizard)
	p.eq("length", concept.length(), 1500)
	p.has_line("PromptArea", concept)
	p.has_line("RecordSheet", concept)
	# This also finds a label that does not show all of its lines.
	await _layout._measure(p, AREAS, "with the longest concept")
	for size: Vector2 in Layout.SIZES:
		p.screen.size = size
		await p.frame()
		await p.frame()
		for name: String in ["PromptArea", "RecordSheet"]:
			var area: ScrollContainer = p.node(name)
			for label: Label in area.find_children("*", "Label", true, false):
				if label.text == concept:
					var bottom := label.position.y + label.size.y
					p.eq("%s can be scrolled to the end of it" % name,
							area.get_v_scroll_bar().max_value >= bottom, true)
			p.eq("%s scrolls" % name,
					area.get_v_scroll_bar().max_value > area.get_v_scroll_bar().page, true)
			p.eq("%s starts at its top" % name, area.scroll_vertical, 0)
	return p.finish()


# --- Other limits ---


func test_every_limit_shown_is_that_of_the_game() -> String:
	var balance: Script = load("res://scripts/sim/balance.gd")
	for limit: String in LIMITS:
		if LIMITS[limit] == balance.get_script_constant_map()[limit]:
			return "%s is the same in balance.gd" % limit
	var steps := [Shared.GAIN, {"kind": "create_character"}, WRITE_ENCOUNTER, WRITE_ENCOUNTER,
			LOSE_PROJECT, LOSE_PROJECT, Shared.LOSE_ANY]
	var p := _shown(Shared.one_prompt([steps]),
			Shared.wizard_with({"ra": 3, "rb": 1, "pa": 1, "pb": 1}), [], LIMITS)
	p.has_line("RecordSheet", "4 of 6 slots used")
	p.eq("free slots", p.lines("RecordSheet").count("Free slot"), 2)
	p.has_line("RecordSheet", "Relationship: Name of ra (3 of 4)")
	p.eq("Archive", _after(p, "Archive", 1), ["0 of 2 entries"])
	p.press("RollButton")

	# Names of traits.
	for choices: Array in [["TypeChoice"], ["TypeChoice", "DispositionChoice"]]:
		p.node("NameBox").text = "n".repeat(41)
		for choice: String in choices:
			p.press_button(p.node(choice).get_child(0))
		p.press("SendButton")
		p.eq("error", p.node("ErrorLine").text,
				"Not accepted: That name is too long. The limit is 40 characters.")
		p.node("NameBox").text = "n".repeat(40)
		p.press("SendButton")

	# Texts, and the entries in a container.
	p.eq("empty box", p.node("CharacterCount").text, "0 of 600 characters")
	p.node("WritingBox").text = "t".repeat(601)
	p.eq("full box", p.node("CharacterCount").text, "601 of 600 characters: 1 too many")
	p.press("SendButton")
	p.eq("error", p.node("ErrorLine").text,
			"Not accepted: That is too long. The limit is 600 characters.")
	p.node("WritingBox").text = "t".repeat(600)
	p.eq("full box", p.node("CharacterCount").text, "600 of 600 characters")
	p.press("SendButton")
	p.eq("places", p.options().map(func(b: Button) -> String: return b.text),
			["Name of ra (3 of 4)", "Name of rb (1 of 4)"])
	p.pick("ra")
	p.has_line("RecordSheet", "Relationship: Name of ra (4 of 4, full)")

	# Names of containers, and the slots.
	p.write("One more.")
	p.node("NameBox").text = "n".repeat(31)
	p.press("SendButton")
	p.eq("error", p.node("ErrorLine").text,
			"Not accepted: That name is too long. The limit is 30 characters.")
	p.node("NameBox").text = "n".repeat(30)
	p.press("SendButton")
	p.has_line("RecordSheet", "5 of 6 slots used")

	# The Archive.
	for id: String in ["pa", "pb"]:
		p.pick(id)
		p.pick(id + "_1")
	p.eq("Archive", _after(p, "Archive", 1), ["2 of 2 entries"])
	p.pick("rb")
	p.pick("rb_1")
	p.has_line("RequestArea", "The Archive is full. Which entry makes room for this one?")
	p.pick("pa_1")
	p.eq("Archive", _after(p, "Archive", 1), ["2 of 2 entries"])
	p.check("at the end of the turn")
	return p.finish()


# --- Games under way ---


## What a save keeps for the screen.
func _screen_data(p: Shared.Play) -> Dictionary:
	return {"roll": p.screen._roll, "visit_events": p.screen._visit_events,
			"last_events": p.screen._last_events}.duplicate(true)


## A new screen that has already played another game, and then shows this one, made
## again from its data with the generator as it was. Then both do one more action.
func _shown_again(p: Shared.Play) -> Shared.Play:
	var q := Shared.Play.new(Shared.RITUAL, 99)
	q.press("RollButton")
	q.answer_all()
	q.press("RollButton")
	var pack: Dictionary = p.screen._pack.duplicate(true)
	var data := _screen_data(p)
	var given := data.duplicate(true)
	q.rng.seed = p.rng.seed
	q.rng.state = p.rng.state
	var again: Game = Game.from_data(pack, q.rng, p.screen.game.wizard(), p.screen.game.limits(),
			Saved.through_json(p.screen.game.to_data()))
	q.screen.show_game(again, pack, data)
	q.eq("game", q.screen.game, again)
	q.check_shown("when shown again")
	q.eq("all of the screen", q.everything(), p.everything())
	if again.state() == "ready_to_roll":
		q.eq("focus", q.focus(), q.node("RollButton"))
	# Both go on in the same way, and what was handed over does not grow with the game.
	for each: Shared.Play in [p, q]:
		if each.screen.game.state() == "ready_to_roll":
			each.press("RollButton")
		else:
			each.answer_any()
	q.eq("after the next action", q.everything(), p.everything())
	q.eq("the caller's data", data, given)
	return q


func test_a_game_shown_later_looks_as_it_did() -> String:
	var p := _shown(Shared.RITUAL, _ines(), _starting_lines())
	var states := {}
	for action: int in 14:
		states[p.screen.game.state()] = true
		var q := _shown_again(p)
		var problem := q.finish()
		if problem != "" or not p.problems.is_empty():
			return "action %d: %s %s" % [action, problem, p.finish()]
	p.eq("states", states.size(), 2)
	return p.finish()


func test_a_finished_game_shown_later() -> String:
	var folder := Shared.one_prompt([[WRITE_ENCOUNTER]], {}, 1)
	var p := _shown(folder, _ines(), _starting_lines())
	p.press("RollButton")
	p.write("The bell rings twice.")
	p.pick("relationship_1")
	var finished: Game = p.screen.game
	var pack: Dictionary = p.screen._pack
	var before := [p.lines("TopBar"), p.lines("EndArea"), p.lines("RecordSheet")]
	p.press("StartOverButton")
	p.eq("EndArea", p.node("EndArea"), null)
	p.screen.show_game(finished, pack)
	p.check("when shown again")
	p.eq("the end", [p.lines("TopBar"), p.lines("EndArea"), p.lines("RecordSheet")], before)
	p.eq("focus", p.focus(), p.node("HistoryList"))
	return p.finish()


## The list and the warning are no part of the game, so they are gone.
func test_showing_a_game_closes_what_was_open() -> String:
	var p := Shared.Play.new()
	p.press("AgeButton")
	var pack: Dictionary = p.screen._pack
	p.screen.show_game(Game.new(pack, p.rng, _ines()), pack)
	p.check_shown("after the list")
	p.key(KEY_ESCAPE)
	p.eq("request area", p.lines("RequestArea").slice(0, 2), ["Roll", "Someone has died of age"])
	p.has_line("PromptArea", "Ines Marlow")
	return p.finish()


## Another pack than the one on the disk, as with an old save.
func test_the_pack_given_is_the_one_shown() -> String:
	var p := Shared.Play.new()
	var pack: Dictionary = p.screen._pack.duplicate(true)
	pack["name"] = "An Older Pack"
	pack["prompt_limit"] = 3
	for prompt: Dictionary in pack["prompts"]:
		for entry: Dictionary in prompt["entries"]:
			entry["text"] = "An older text."
	p.screen.show_game(Game.new(pack, p.rng), pack)
	p.has_line("TopBar", "An Older Pack")
	p.has_line("TopBar", "Answered: 0 of 3")
	p.press("RollButton")
	p.has_line("PromptArea", "An older text.")
	return p.finish()


# --- 18.5: the traits of a wizard that is being made ---


func test_trait_lines_of_a_created_wizard() -> String:
	var traits := Traits.new({}, _ines()).all_traits()
	var names := {}
	for item: Dictionary in traits:
		names[item["id"]] = item["name"]
	var lines := traits.map(func(item: Dictionary) -> String:
		return Wording.trait_line(item, names, "", true))
	var expected := [
		"[ ] Read the Tide Tables - Mundane", "[ ] Lie to Inspectors - Mundane",
		"[ ] Call Fog - Magical", "The Ferry Office - Mundane, stationary", "A Brass Key - Mundane",
		"A Jar of Still Water - Magical",
		"[ ] Tidal Arithmetic - Magical, linked to The Drowned Clerk",
		"Tomas Reik - Mundane, friendly", "Widow Halloran - Mundane, hostile",
		"Pim - Magical, neutral, Heir", "The Drowned Clerk - Magical, hostile",
	]
	return "" if lines == expected else "expected %s, got %s" % [expected, lines]


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	_layout._script_errors.finish()
	return _script_errors.finish()
