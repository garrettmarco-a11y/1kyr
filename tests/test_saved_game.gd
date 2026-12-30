extends RefCounted
## Games that are saved to a file and gone on with. Case numbers are those of
## hub/specs/save-and-resume.md, section 12. What "reload" does and checks is in
## test_saved_game_reload.gd. Creation is in test_saved_game_creation.gd; packs,
## limits, the start screen and the data itself are in test_saved_game_data.gd.

const Shared := preload("res://tests/test_game.gd")
const State := preload("res://tests/test_game_state.gd")
const Reload := preload("res://tests/test_saved_game_reload.gd")
const Filed := Reload.Filed

const TEXT := State.TEXT

## Makes the packs. It also notices script errors while it exists.
var _make := State.new()


# --- Every request: cases 1 to 14 ---


## Brings two games to the same request, reloads one, and gives both the same answer.
## Then both are played to the end of the visit, one reloading each time.
func _at_request(pack: Dictionary, reach: Array, kind: String, fields: Dictionary,
		answer: Variant) -> String:
	var p := Filed.new(pack)
	var open := Filed.new(pack)
	for game: Filed in [p, open]:
		game.roll()
		game.say_all(reach)
	p.eq("request", p.g.request().get("kind"), kind)
	for field: String in fields:
		p.eq("%s of the request" % field, p.g.request().get(field), fields[field])
	return _go_on_with_both(p, open, answer)


func _go_on_with_both(p: Filed, open: Filed, answer: Variant) -> String:
	p.reload()
	p.eq("result of the answer", p.say(answer), open.say(answer))
	p.eq("everything after the answer", p.look(), open.look())
	while open.g.state() == "answering" and p.finish() + open.finish() == "":
		var next: Variant = Shared.Play.legal_answer(open.g.request(), func(_size: int) -> int: return 0)
		p.reload()
		p.eq("result of %s" % [next], p.say(next), open.say(next))
		p.eq("everything after %s" % [next], p.look(), open.look())
	p.reload()
	return p.finish() + open.finish()


func test_case_01_choose_option() -> String:
	return _at_request(_make._one_prompt([[_make._choice(2, [State.CHECK, State.LOSE_RESOURCE])]]),
			[1, "read_the_room"], "choose_option", {"picks_left": 1}, 2)


func test_case_02_accept_optional() -> String:
	return _at_request(_make._one_prompt([[_make._optional(State.CHECK)]]), [], "accept_optional",
			{}, "yes")


func test_case_03_pay_cost() -> String:
	return _at_request(_make._one_prompt([[State.CHECK]]), [], "pay_cost", {}, "patient_book_magic")


func test_case_04_choose_trait() -> String:
	return _at_request(_make._one_prompt([[State.KILL]]), [], "choose_trait", {}, "dana")


func test_case_05_uncheck_after_completion() -> String:
	return _at_request(_make._nearly_complete([State.CHECK, State.WRITE_EXPERIMENT]),
			["draw_a_warding_circle", TEXT, "prove_it_was_real"], "uncheck_after_completion",
			{"project_id": "prove_it_was_real"}, "draw_a_warding_circle")


func test_case_06_create_trait() -> String:
	return _at_request(_make._one_prompt([[State.GAIN_RESOURCE]]), [], "create_trait",
			{"trait_kind": "resource"}, {"name": "A Bell", "type": "mundane", "stationary": true})


func test_case_07_create_character() -> String:
	return _at_request(_make._one_prompt([[State.KILL_HOSTILE]]), [], "create_character",
			{"to_be_killed": true}, {"name": "Ash", "type": "magical", "disposition": "hostile"})


func test_case_08_choose_entry_kind() -> String:
	return _at_request(_make._one_prompt([[]]), [], "choose_entry_kind",
			{"step_kind": "closing_entry"}, "encounter")


func test_case_09_write_entry() -> String:
	return _at_request(_make._one_prompt([[State.WRITE_ENCOUNTER]]), [], "write_entry", {}, TEXT)


func test_case_10_give_up_container() -> String:
	var pack: Dictionary = _make._one_prompt([[State.WRITE_EXPERIMENT]])
	pack["wizard"]["relationships"] = _make._containers("relationship", [1, 1, 1, 1, 1])
	pack["wizard"]["projects"] = []
	return _at_request(pack, [TEXT], "give_up_container",
			{"no_room": true, "entry_id": "experiment_1"}, "relationship_of_old_2")


func test_case_11_save_entry() -> String:
	return _at_request(_make._one_prompt([[State.LOSE_RELATIONSHIP]]), ["family"], "save_entry",
			{"container_id": "family", "options": ["chalk_on_the_floorboards", "none"]},
			"chalk_on_the_floorboards")


func test_case_12_drop_archived() -> String:
	var entries := []
	entries.resize(5)
	entries.fill([State.LOSE_PROJECT])
	var pack: Dictionary = _make._one_prompt(entries)
	var games := [Filed.new(pack), Filed.new(pack)]
	for p: Filed in games:
		for turn: int in range(1, 6):
			p.roll()
			p.say(p.options()[0]["id"])
			p.say(p.options()[0])
			if turn < 5:
				p.say_all(["experiment", TEXT, {"option": "new", "name": "Project %d" % turn}])
		p.eq("request", p.g.request().get("kind"), "drop_archived")
		p.eq("Archive", p.g.record()["archive"].size(), 4)
	return _go_on_with_both(games[0], games[1], games[0].options()[0])


func test_case_13_choose_entry() -> String:
	return _at_request(_make._one_prompt([[State.MOVE_TWO]]),
			["until_the_ink_moves", "prove_it_was_real"], "choose_entry",
			{"moves_left": 1, "options": ["warding_an_empty_room", "none"]}, "warding_an_empty_room")


func test_case_14_place_entry() -> String:
	return _at_request(_make._one_prompt([[State.WRITE_ENCOUNTER]]), [TEXT], "place_entry",
			{"options": ["family", "the_office", "new"]}, {"option": "new", "name": "The Tram Stop"})


# --- Between two actions ---


func test_case_15_before_the_first_roll() -> String:
	var p := Filed.new(Reload.ritual())
	p.reload()
	p.ready(0)
	p.eq("marker", p.g.marker(), 1)
	p.eq("no roll", p.screen, Reload.NEW_GAME_SCREEN)
	return p.finish()


func _after_one_prompt() -> Filed:
	var p := Filed.new(Reload.ritual(), 1)
	p.roll_dice()
	p.play_on()
	p.ready(1)
	return p


func test_case_16_the_next_roll_is_the_same() -> String:
	var p := _after_one_prompt()
	p.reload()
	p.eq("dice", _dice(p), [10, 5])
	return p.finish()


func test_case_17_dead_of_age() -> String:
	var p := _after_one_prompt()
	var expected: Dictionary = p.g.to_data()
	p._accept("age", p.g.declare_dead_of_age("marcus"))
	p.reload()
	for item: Dictionary in expected["traits"]["list"]:
		if item["id"] == "marcus":
			item.merge({"alive": false, "death_cause": "age"}, true)
	p.eq("nothing else changed", p.g.to_data(), expected)
	return p.finish()


## The data for the screen, in the middle of prompt 1c: its condition was skipped.
func test_case_26_the_screen_after_a_skipped_step() -> String:
	var p := Filed.new(Reload.ritual())
	for entry: String in ["1a", "1b"]:
		p.roll()
		p.play_on()
	p.roll(1, 1)
	p.eq("entry shown", p.screen["roll"].get("entry"), 3)
	p.say_all(["warding_an_empty_room", "learn_to_read_the_grimoire", "none"])
	p.asks("choose_entry_kind", ["experiment", "encounter"], {"step_kind": "closing_entry"})
	var before := p.screen.duplicate(true)
	p.reload()
	p.eq("screen", p.screen, before)
	p.eq("skipped", p.screen["visit_events"].any(func(event: Dictionary) -> bool:
			return event["event"] == "step" and event["result"] == "skipped"), true)
	p.eq("more on this visit than in the last action",
			p.screen["visit_events"].size() > p.screen["last_events"].size(), true)
	return p.finish()


# --- Whole games: case 27 ---


func test_case_27_a_reload_after_every_action() -> String:
	var problems := ""
	var pack := Reload.ritual()
	for with_seed: int in range(1, 11):
		var answers := RandomNumberGenerator.new()
		answers.seed = 1000 + with_seed
		var p := Filed.new(pack, with_seed)
		problems += play_both(p, Filed.new(pack, with_seed), answers)
	return problems


## Plays both to the end with the same answers, and reloads p after every action.
static func play_both(p: Filed, open: Filed, answers: RandomNumberGenerator) -> String:
	var pick := func(size: int) -> int: return answers.randi_range(0, size - 1)
	p.reload()
	var actions := 0
	while open.g.state() != "game_over" and p.problems.is_empty() and open.problems.is_empty() \
			and actions < 1000:
		var what := "action %d with seed %d" % [actions, open.rng.seed]
		if open.g.state() == "ready_to_roll":
			p.eq(what, p.roll_dice(), open.roll_dice())
		else:
			var value: Variant = Shared.Play.legal_answer(open.g.request(), pick)
			p.eq(what, p.say(value), open.say(value))
		p.reload()
		p.eq("everything after " + what, p.look(), open.look())
		actions += 1
	p.eq("the game is over", p.g.state(), "game_over")
	return p.finish() + open.finish()


# --- Dice: cases 36 and 37 ---


func _dice(p: Filed) -> Array:
	var rolled: Dictionary = p.roll_dice()["roll"]
	return [rolled.get("forward_die"), rolled.get("back_die")]


func test_case_36_a_state_that_no_float_holds() -> String:
	var problems := ""
	var expected := {9007199254740993: [[1, 3], [6, 3], [7, 1]], 9007199254740992: [null, [10, 4]]}
	for state: int in expected:
		var p := Filed.new(Reload.ritual())
		p.rng.seed = 1
		p.rng.state = state
		p.reload()
		p.eq("state", p.rng.state, state)
		p.eq("state in the data", p.data()["random"], {"seed": "1", "state": str(state)})
		for dice: Variant in expected[state]:
			var rolled := _dice(p)
			if dice != null:
				p.eq("roll from state %d" % state, rolled, dice)
			p.play_on()
		problems += p.finish()
	return problems


func test_case_37_seeds_and_states_at_the_limits() -> String:
	var problems := ""
	var smallest := -9223372036854775807 - 1
	var written := {
		9223372036854775807: "9223372036854775807", smallest: "-9223372036854775808",
		-1: "-1", 0: "0",
	}
	for number: int in written:
		for with_seed: int in [1, number]:
			var p := Filed.new(Reload.ritual())
			p.rng.seed = with_seed
			p.rng.state = number
			p.reload()
			p.eq("seed", p.rng.seed, with_seed)
			p.eq("state", p.rng.state, number)
			p.eq("state as text", p.data()["random"]["state"], written[number])
			p.eq("seed as text", p.data()["random"]["seed"], written.get(with_seed, "1"))
			problems += p.finish()
	return problems


# --- Text in play: cases 40 and 41. Creation is in test_saved_game_creation.gd ---


func test_case_40_every_text_typed_in_play() -> String:
	var p := Filed.new(_make._one_prompt([[
		State.GAIN_SKILL, State.GAIN_RESOURCE, State.GAIN_TRADITION, {"kind": "create_character"},
		State.WRITE_ENCOUNTER, State.WRITE_EXPERIMENT,
	]]))
	var typed := typed_text()
	p.roll()
	for value: Variant in [
		{"name": typed, "type": "mundane"},
		{"name": typed, "type": "magical", "stationary": false},
		{"name": typed},
		{"name": typed, "type": "magical", "disposition": "neutral"},
		typed, {"option": "new", "name": typed}, typed, "prove_it_was_real",
	]:
		p.reload()
		p.say(value)
	p.reload()
	p.ready(1)
	for id: String in ["skill_1", "resource_1", "tradition_1", "character_1", "relationship_1"]:
		p.has(id, "name", typed)
	for id: String in ["encounter_1", "experiment_1"]:
		p.has(id, "text", typed)
	p.eq("history", p.g.history().map(func(line: Dictionary) -> String: return line["text"]),
			[typed, typed])
	return p.finish()


## The text of case 40, short enough for a name.
static func typed_text() -> String:
	var family := "".join([0x1F468, 0x200D, 0x1F469, 0x200D, 0x1F467].map(
			func(code: int) -> String: return String.chr(code)))
	return "\"Quote\" 'single' “curly” \\n \\v [b]  two\ttab\nline\n\nempty\rreturn" \
			+ "\u00e9e\u0301ß日本" + String.chr(0x1F600) + family


func test_case_41_a_vertical_tab_and_a_typed_one() -> String:
	var p := Filed.new(_make._one_prompt([[State.WRITE_ENCOUNTER]]))
	p.roll()
	p.asks("write_entry", [])
	p.reload()
	var typed := "one\u000btwo \\v three"
	p.say(typed)
	p.reload()
	p.has("encounter_1", "text", typed)
	p.eq("history", p.g.history()[0]["text"], typed)
	p.eq("Godot's parser", JSON.new().parse(p.disk.json()), OK)
	p.eq("both are in the file", p.disk.json().contains("one\\u000btwo \\\\v three"), true)
	return p.finish()


# --- The end: case 71 ---


func test_case_71_a_game_that_is_over() -> String:
	var problems := ""
	var games: Dictionary = _make._ended_games()
	for reason: String in games:
		var p := Filed.from(games[reason])
		p.ended(reason.get_slice(" ", 0))
		if reason == "last_relationship_lost":
			p.has("encounter_1", "state", "pending")
		var summary: Dictionary = p.g.summary()
		p.reload()
		p.eq("summary", p.g.summary(), summary)
		p.refused("rolling", p.g.roll, "game_over")
		p.refused("answering", p.g.answer.bind("none"), "game_over")
		problems += p.finish()
	return problems if games.size() == 5 else "only %d games" % games.size()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _make._script_errors.finish()
