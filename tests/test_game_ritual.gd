extends RefCounted
## The turn engine on the real pack: both worked examples of
## hub/specs/prompts-and-movement.md, section 12, every prompt entry, and whole
## games. Also the cases of hub/specs/prompt-pack-format.md that need a game.

const Shared := preload("res://tests/test_game.gd")
const RITUAL := "res://assets/packs/ritual"
const PACK_SPEC := "res://hub/specs/prompt-pack-format.md"
const FILES: Array[String] = ["pack.json", "prompts.json", "wizard.json"]
const GAMES := 60

const LOSE_CONTAINER := {"kind": "lose_container"}
const LOSE_ENTRY := {"kind": "lose_entry"}
const WRITE_EXPERIMENT := {"kind": "create_entry", "entry_kind": "experiment"}

var _script_errors := Shared.ScriptErrors.new()


func _load(folder: String) -> Dictionary:
	return PackLoader.new().load_pack(folder)["pack"]


## The real pack with one of its entries as prompt 1's only one, so that a roll of
## 0 reaches it with the ready-made wizard.
func _pack_with(row: String) -> Dictionary:
	var pack := _load(RITUAL)
	pack["prompts"][0]["entries"] = [_entry(pack, row)]
	return pack


## "3b" is the second entry of prompt 3.
func _entry(pack: Dictionary, row: String) -> Dictionary:
	return pack["prompts"][row[0].to_int() - 1]["entries"]["abc".find(row[1])]


func _rows() -> Array:
	var rows := []
	for prompt: Dictionary in _load(RITUAL)["prompts"]:
		for i: int in prompt["entries"].size():
			rows.append("%d%s" % [prompt["number"], "abc"[i]])
	return rows


# --- Worked examples ---


func test_example_12_1_prompt_1_first_entry() -> String:
	var p := Shared.Play.new(_load(RITUAL))
	p.roll(4, 4)
	p.asks("choose_entry", ["until_the_ink_moves", "warding_an_empty_room"], {"step": 1})
	p.say("until_the_ink_moves")
	p.has("until_the_ink_moves", "state", "lost")
	p.has("learn_to_read_the_grimoire", "state", "active")
	p.has("learn_to_read_the_grimoire", "entries", [])
	p.asks("choose_trait", ["dana"], {"step": 2})
	p.eq("options in full", p.options(), [{"id": "dana", "action": "kill"}])
	p.say("dana")
	p.has("dana", "alive", false)
	p.asks("create_trait", [], {"step": 3, "trait_kind": "skill", "type": ""})
	p.say({"name": "Lie to Firemen", "type": "mundane"})
	p.has("skill_1", "checked", false)
	p.asks("write_entry", [], {"step": 4, "entry_kind": "encounter"})
	p.say("I tell the firemen it was the boiler; Marcus drives me to the funeral.")
	p.has("encounter_1", "state", "pending")
	p.eq("history", p.g.history(), [{
		"turn": 1, "prompt": 1, "entry": 1, "id": "encounter_1", "kind": "encounter",
		"text": "I tell the firemen it was the boiler; Marcus drives me to the funeral.",
		"wizard": 1,
	}])
	p.asks("place_entry", ["family", "the_office", "new"], {"step": 4})
	p.say("the_office")
	p.has("the_office", "entries", ["a_report_i_forgot", "encounter_1"])
	p.ready(1)
	return p.finish()


func _example_12_2() -> Shared.Play:
	var pack := _load(RITUAL)
	pack["wizard"]["projects"][1]["entries"].append({"id": "second", "text": "It knocks twice."})
	var p := Shared.Play.new(pack)
	p.checked(["draw_a_warding_circle", "patient_book_magic"])
	p.at(3, {3: 2}, 6)
	var rolled: Dictionary = p.roll(1, 1)["roll"]
	p.eq("shown", [rolled.get("prompt"), rolled.get("entry")], [3, 3])
	p.asks("write_entry", [], {"step": 1, "entry_kind": "experiment"})
	p.say("I leave the ward open; the knocking comes in and sits down.")
	p.eq("turn and entry", p.g.history().map(func(line: Dictionary) -> Array:
			return [line["turn"], line["entry"]]), [[7, 3]])
	p.asks("place_entry", ["learn_to_read_the_grimoire", "prove_it_was_real", "new"])
	return p


func test_example_12_2_prompt_3_third_entry() -> String:
	var p := _example_12_2()
	p.say("prove_it_was_real")
	p.has("prove_it_was_real", "state", "completed")
	p.asks("uncheck_after_completion", ["draw_a_warding_circle", "patient_book_magic", "none"],
			{"step": 1})
	p.say("draw_a_warding_circle")
	p.asks("create_trait", [], {"step": 2, "trait_kind": "tradition"})
	p.say({"name": "The Open Door"})
	p.eq("request 5", p.g.request(), {"kind": "pay_cost", "step_kind": "check_skill", "step": 3,
		"options": [
			{"id": "read_the_room", "action": "check", "substitute": false},
			{"id": "work_through_the_night", "action": "check", "substitute": false},
			{"id": "draw_a_warding_circle", "action": "check", "substitute": false},
			{"id": "tradition_1", "action": "check", "substitute": true},
		]})
	p.say("draw_a_warding_circle")
	p.asks("pay_cost", ["rented_apartment", "savings_account", "fountain_pen", "grimoire",
			"tradition_1"], {"step": 4})
	p.say("savings_account")
	p.has("savings_account", "lost", true)
	p.ready(7)

	# Had the Experiment gone into the other Project:
	var q := _example_12_2()
	q.say("learn_to_read_the_grimoire")
	q.eq("steps", q.steps(), [[1, "create_entry", "done"], [2, "condition", "skipped"]])
	q.asks("pay_cost", ["read_the_room", "work_through_the_night"], {"step": 3})
	return p.finish() + q.finish()


# --- Every prompt entry ---


func test_all_22_entries_are_reached_by_rolls_and_finished() -> String:
	var rows := _rows()
	if rows.size() != 22:
		return "expected 22 entries, found %d" % rows.size()
	for row: String in rows:
		var p := Shared.Play.new(_load(RITUAL))
		p.roll(row[0].to_int(), 1)
		p.play_on()
		for i: int in "abc".find(row[1]):
			p.roll(1, 1)
			p.play_on()
		p.eq("shown", [p.last.get("error"), p.g.marker(), p.g._entry],
				["", row[0].to_int(), "abc".find(row[1]) + 1])
		p.ready("abc".find(row[1]) + 1)
		p.eq("a new sentence from this entry", p.g.history().any(
				func(line: Dictionary) -> bool: return line["turn"] == p.g.count()), true)
		if p.finish() != "":
			return "%s: %s" % [row, p.finish()]
	return ""


## Plays an entry once. answers maps a request kind to the answers given to it in
## turn; anything else gets the first legal answer. Adds what was picked, accepted
## and judged to seen.
func _play_entry(row: String, setup: Callable, answers: Dictionary, seen: Dictionary) -> String:
	var p := Shared.Play.new(_pack_with(row))
	setup.call(p)
	p.roll()
	var events: Array = p.last["events"].duplicate()
	var left := answers.duplicate(true)
	while p.g.state() == "answering" and p.problems.is_empty():
		var asked: Dictionary = p.g.request()
		var value: Variant = Shared.Play.legal_answer(asked, func(_size: int) -> int: return 0)
		if not left.get(asked["kind"], []).is_empty():
			value = left[asked["kind"]].pop_front()
		if asked["kind"] in ["choose_option", "accept_optional"]:
			seen["%s step %d %s %s" % [row, asked["step"], asked["step_kind"], value]] = true
		p.say(value)
		events.append_array(p.last["events"])
	for event: Dictionary in events:
		if event["event"] == "step" and event["step_kind"] == "condition":
			seen["%s step %d condition %s" % [row, event["step"], event["result"] == "done"]] = true
	for kind: String in left:
		p.eq("answers to %s not used" % kind, left[kind], [])
	p.ready(1)
	p.eq("a new sentence", p.g.history().size() >= 1, true)
	return p.finish()


## Everything that has to be played for a list of steps, in the words of seen.
func _wanted(row: String, position: int, step: Dictionary) -> Array:
	var wanted := []
	var place := "%s step %d %s " % [row, position, step["kind"]]
	match step["kind"]:
		"choice":
			for i: int in step["options"].size():
				wanted.append(place + str(i + 1))
				for inner: Dictionary in step["options"][i]:
					wanted.append_array(_wanted(row, position, inner))
		"optional", "condition":
			wanted.append_array([place + "yes", place + "no"] if step["kind"] == "optional"
					else [place + "true", place + "false"])
			for inner: Dictionary in step["steps"]:
				wanted.append_array(_wanted(row, position, inner))
	return wanted


func test_every_option_answer_and_condition_is_played() -> String:
	var as_it_is := func(_p: Shared.Play) -> void: pass
	var checked := func(p: Shared.Play) -> void: p.checked(["read_the_room"])
	var nearly_done := func(p: Shared.Play) -> void:
		p.arrange(WRITE_EXPERIMENT, ["It knocks twice.", "prove_it_was_real"])
	var one_lost := func(p: Shared.Play) -> void:
		p.arrange(LOSE_ENTRY, ["until_the_ink_moves"])
	var one_archived := func(p: Shared.Play) -> void:
		p.arrange(LOSE_CONTAINER, ["learn_to_read_the_grimoire", "until_the_ink_moves"])
	var plays := [
		["1b", as_it_is, {"choose_option": [1]}],
		["1b", as_it_is, {"choose_option": [2]}],
		["1c", nearly_done, {"choose_entry": ["until_the_ink_moves"],
				"place_entry": ["prove_it_was_real"]}],
		["1c", as_it_is, {"choose_entry": ["none"]}],
		["3b", one_archived, {"accept_optional": ["yes"], "choose_option": [1]}],
		# One Experiment regained makes two, which is as many as the Relationships.
		["3b", one_lost, {"accept_optional": ["yes"], "choose_option": [2]}],
		["3b", one_lost, {"accept_optional": ["no"], "give_up_container": ["family"]}],
		["3c", nearly_done, {"place_entry": ["prove_it_was_real"]}],
		["3c", nearly_done, {"place_entry": ["learn_to_read_the_grimoire"]}],
		["4a", checked, {"choose_option": [1, 1]}],
		["4a", checked, {"choose_option": [2, 2]}],
		["4c", as_it_is, {"choose_trait": ["wren"]}],
		["4c", as_it_is, {"choose_trait": ["marcus"]}],
		["5a", as_it_is, {"choose_option": [1]}],
		["5a", as_it_is, {"choose_option": [2]}],
		["5c", as_it_is, {"choose_option": [1]}],
		["5c", as_it_is, {"choose_option": [2]}],
		["7c", as_it_is, {"choose_option": [1, 1]}],
		["7c", as_it_is, {"choose_option": [2, 1]}],
	]
	for row: String in _rows():
		plays.append([row, as_it_is, {}])
	var seen := {}
	for play: Array in plays:
		var problem := _play_entry(play[0], play[1], play[2], seen)
		if problem != "":
			return "%s with %s: %s" % [play[0], play[2], problem]
	var pack := _load(RITUAL)
	var wanted := []
	for row: String in _rows():
		var steps: Array = _entry(pack, row)["steps"]
		for i: int in steps.size():
			wanted.append_array(_wanted(row, i + 1, steps[i]))
	if wanted.size() < 20:
		return "only %d things to play were found in the pack" % wanted.size()
	var missing := wanted.filter(func(key: String) -> bool: return not seen.has(key))
	return "" if missing.is_empty() else "never played: %s" % [missing]


## The entries that need a closing entry, as listed in section 9.
func test_which_entries_ask_for_a_closing_entry() -> String:
	var closing := []
	for row: String in _rows():
		var p := Shared.Play.new(_pack_with(row))
		if row == "4a":
			p.checked(["read_the_room"])
		p.roll()
		var asked_for_one := false
		while p.g.state() == "answering" and p.problems.is_empty():
			var asked: Dictionary = p.g.request()
			asked_for_one = asked_for_one or asked["step_kind"] == "closing_entry"
			p.say(2 if row == "4a" and asked["kind"] == "choose_option"
					else Shared.Play.legal_answer(asked, func(_size: int) -> int: return 0))
		if p.finish() != "":
			return "%s: %s" % [row, p.finish()]
		if asked_for_one:
			closing.append(row)
	var expected := ["1b", "1c", "2a", "3b", "4a", "5c", "6c", "7c", "8a", "8b", "8c"]
	return "" if closing == expected else "expected %s, got %s" % [expected, closing]


# --- Whole games ---


func test_whole_games_from_different_seeds() -> String:
	var pack := _load(RITUAL)
	var untouched := pack.duplicate(true)
	var answers := RandomNumberGenerator.new()
	var pick := func(size: int) -> int: return answers.randi_range(0, size - 1)
	for game_seed: int in range(1, GAMES + 1):
		answers.seed = game_seed * 1000
		var p := Shared.Play.new(pack, game_seed)
		var actions := 0
		# Play checks after every action that a request is open exactly while answering.
		while p.g.state() != "game_over" and p.problems.is_empty() and actions < 1000:
			actions += 1
			if p.g.state() == "ready_to_roll":
				p.roll_dice()
			else:
				p.say(Shared.Play.legal_answer(p.g.request(), pick))
		var summary: Dictionary = p.g.summary()
		p.eq("the reason is a known one", Shared.REASONS.has(summary.get("reason")), true)
		p.eq("at most 12 prompts", p.g.count() <= 12, true)
		p.eq("the limit", summary.get("reason") == "prompt_limit", p.g.count() == 12)
		p.eq("a sentence for each prompt", p.g.history().size() >= p.g.count(), true)
		p.eq("the pack", pack, untouched)
		if p.finish() != "":
			return "seed %d: %s" % [game_seed, p.finish()]
	return ""


# --- Cases of prompt-pack-format.md ---


func test_pack_case_04_a_new_game() -> String:
	var pack := _load(RITUAL)
	var p := Shared.Play.new(pack)
	var record: Dictionary = p.g.record()
	var ids := []
	for list: String in ["skills", "resources", "traditions", "characters"]:
		ids += pack["wizard"][list].map(func(given: Dictionary) -> String: return given["id"])
	p.eq("traits", record["traits"].map(func(held: Dictionary) -> String: return held["id"]), ids)
	for held: Dictionary in record["traits"]:
		p.eq("state of " + held["id"], [held.get("checked", false), held.get("lost", false),
				held.get("alive", true), held.get("death_cause", "")], [false, false, true, ""])
	p.has("patient_book_magic", "type", "magical")
	p.has("patient_book_magic", "linked_id", "grimoire")
	p.eq("containers", record["containers"].map(func(box: Dictionary) -> Array:
			return [box["id"], box["state"]]), [
		["family", "active"], ["the_office", "active"],
		["learn_to_read_the_grimoire", "active"], ["prove_it_was_real", "active"],
	])
	p.eq("entries", record["entries"].map(func(entry: Dictionary) -> Array:
			return [entry["id"], entry["state"]]), [
		["chalk_on_the_floorboards", "active"], ["a_report_i_forgot", "active"],
		["until_the_ink_moves", "active"], ["warding_an_empty_room", "active"],
	])
	p.eq("archive", record["archive"], [])
	p.eq("start", [p.g.marker(), p.g.count(), p.g.state()], [1, 0, "ready_to_roll"])
	return p.finish()


func _write_pack(name: String, contents: Dictionary) -> String:
	var folder := "user://test_game_packs_%d/" % OS.get_process_id() + name
	DirAccess.make_dir_recursive_absolute(folder)
	for file_name: String in contents:
		var file := FileAccess.open(folder.path_join(file_name), FileAccess.WRITE)
		file.store_string(contents[file_name])
		file.close()
	return folder


func test_pack_case_11_a_game_does_not_change_the_pack() -> String:
	# The test pack is read from section 11.1 of the spec.
	var section := FileAccess.get_file_as_string(PACK_SPEC).get_slice("### 11.1", 1)
	var contents := {}
	for i: int in FILES.size():
		contents[FILES[i]] = section.get_slice("```json", i + 1).get_slice("```", 0)
	var folder := _write_pack("tp", contents)
	var pack := _load(folder)
	var p := Shared.Play.new(pack)
	while p.g.state() != "game_over" and p.problems.is_empty():
		p.roll()
		p.play_on()
	p.ended("prompt_limit")
	p.eq("the pack", pack, _load(folder))
	return p.finish()


func test_pack_case_52_and_53_changing_a_prompt() -> String:
	var contents := {}
	for file_name: String in FILES:
		contents[file_name] = FileAccess.get_file_as_string(RITUAL.path_join(file_name))
	var prompts: Dictionary = JSON.parse_string(contents["prompts.json"])
	prompts["prompts"][1]["entries"][0] = {
		"text": "A letter arrives. Who sent it?",
		"steps": [{"kind": "gain_skill", "type": "mundane"}],
	}
	contents["prompts.json"] = JSON.stringify(prompts)
	var changed := _load(_write_pack("changed", contents))
	var p := Shared.Play.new(changed)
	var rolled: Dictionary = p.roll(5, 4)["roll"]
	p.eq("shown", [rolled.get("prompt"), rolled.get("entry")], [2, 1])
	p.eq("text", _entry(changed, "2a")["text"], "A letter arrives. Who sent it?")
	p.asks("create_trait", [], {"trait_kind": "skill", "type": "mundane"})

	var original := _load(RITUAL)
	var q := Shared.Play.new(original)
	q.roll(5, 4)
	q.eq("the draft's text", _entry(original, "2a")["text"].begins_with("You've used subtle"), true)
	q.asks("create_trait", [], {"trait_kind": "resource", "type": ""})
	return p.finish() + q.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
