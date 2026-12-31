extends RefCounted
## Games started from a created wizard and its starting lines. Case numbers are
## those of hub/specs/wizard-creation.md, section 13. The wizard and the lines of
## case 2 are read from section 12 of that file.

const Shared := preload("res://tests/test_game.gd")
const State := preload("res://tests/test_game_state.gd")
const GameScript := preload("res://scripts/sim/game.gd")
const CreationData := preload("res://tests/test_creation_data.gd")
const RITUAL := "res://assets/packs/ritual"
const SPEC := "res://hub/specs/wizard-creation.md"

const LOSE_ENCOUNTER := {"kind": "lose_entry", "entry_kind": "encounter"}
const WRITE_ENCOUNTER := {"kind": "create_entry", "entry_kind": "encounter"}

var _script_errors := Shared.ScriptErrors.new()


# --- Wizards and packs ---


func _printed(heading: String) -> Variant:
	var spec := FileAccess.get_file_as_string(SPEC).get_slice("\n## 12.", 1)
	var block := spec.get_slice(heading, 1).get_slice("```json", 1).get_slice("```", 0)
	return State.Saved.whole_numbers(JSON.parse_string(block))


## The created wizard of case 2.
func _created() -> Dictionary:
	return _printed("**The created wizard:**")


func _lines() -> Array:
	return _printed("**The starting lines,**")


## The same as the game holds them: it gives each to the first wizard.
func _lines_in_play() -> Array:
	return CreationData.with_wizard(_lines())


## Case 4: the linked trait is a Skill.
func _linked_skill() -> Dictionary:
	var wizard := _created()
	wizard["characters"].pop_back()
	wizard["skills"].append({"id": "skill_4", "name": "Hum", "type": "magical"})
	wizard["traditions"][0]["linked_id"] = "skill_4"
	return wizard


## Case 5: the linked trait is a stationary Resource.
func _linked_resource() -> Dictionary:
	var wizard := _created()
	wizard["characters"].pop_back()
	wizard["resources"].append({
		"id": "resource_4", "name": "The Ninth Table", "type": "magical", "stationary": true,
	})
	wizard["traditions"][0]["linked_id"] = "resource_4"
	return wizard


## Case 6: every starting entry is an Encounter.
func _only_encounters() -> Dictionary:
	var wizard := _created()
	wizard["relationships"] = [
		_box("relationship_1", "The Night Shift", "encounter_1", "Tomas brings me coffee at four."),
		_box("relationship_2", "Make the Sums Hold", "encounter_2", "The harbour bell rings once."),
		_box("relationship_3", "Harbour Street", "encounter_3", "Widow Halloran counts my lamps."),
		_box("relationship_4", "What the Fog Wants", "encounter_4", "Pim and I call fog."),
	]
	wizard["projects"] = []
	return wizard


## Case 7: entries 2 to 4 are Experiments.
func _one_encounter() -> Dictionary:
	var wizard := _created()
	wizard["relationships"] = [
		_box("relationship_1", "The Night Shift", "encounter_1", "Tomas brings me coffee at four."),
	]
	wizard["projects"] = [
		_box("project_1", "Make the Sums Hold", "experiment_1", "The harbour bell rings once."),
		_box("project_2", "Harbour Street", "experiment_2", "Widow Halloran counts my lamps."),
		_box("project_3", "What the Fog Wants", "experiment_3", "Pim and I call fog."),
	]
	return wizard


func _box(id: String, display_name: String, entry_id: String, text: String) -> Dictionary:
	return {"id": id, "name": display_name, "entries": [{"id": entry_id, "text": text}]}


## Case number to wizard.
func _wizards() -> Dictionary:
	return {
		2: _created(), 4: _linked_skill(), 5: _linked_resource(), 6: _only_encounters(),
		7: _one_encounter(),
	}


func _ritual() -> Dictionary:
	return PackLoader.new().load_pack(RITUAL)["pack"]


## The real pack, with one prompt that has these entries.
func _one_prompt(entries: Array, limit: int = 12) -> Dictionary:
	var pack := _ritual()
	pack["prompts"] = [{"number": 1, "entries": entries.map(
			func(steps: Array) -> Dictionary: return {"text": "Text.", "steps": steps})}]
	pack["prompt_limit"] = limit
	return pack


func _play(pack: Dictionary, with_seed: int = 1) -> State.Saved:
	return State.Saved.new(pack, with_seed, _created(), _lines())


# --- Playing a created wizard ---


func test_case_03_the_record_at_the_start() -> String:
	var p := _play(_ritual())
	var record: Dictionary = p.g.record()
	var kinds := {}
	for item: Dictionary in record["traits"] + record["containers"] + record["entries"]:
		kinds[item["kind"]] = kinds.get(item["kind"], 0) + 1
		p.eq("%s is checked or lost" % item["id"],
				[item.get("checked", false), item.get("lost", false)], [false, false])
		p.eq("%s lives" % item["id"], [item.get("alive", true), item.get("death_cause", "")], [true, ""])
		p.eq("%s is active" % item["id"], item.get("state", "active"), "active")
		p.eq("%s is the Heir" % item["id"], item.get("is_heir", false), item["id"] == "character_3")
	p.eq("numbers", kinds, {
		"character": 4, "skill": 3, "resource": 3, "tradition": 1, "relationship": 2,
		"project": 2, "encounter": 2, "experiment": 2,
	})
	for container: Dictionary in record["containers"]:
		p.eq("entries of " + container["id"], container["entries"].size(), 1)
	p.has("tradition_1", "linked_id", "character_4")
	p.has("tradition_1", "type", "magical")
	p.has("resource_1", "stationary", true)
	p.eq("order of the entries", record["entries"].map(
			func(entry: Dictionary) -> String: return entry["id"]),
			["encounter_1", "encounter_2", "experiment_1", "experiment_2"])
	p.eq("Archive", record["archive"], [])
	p.eq("slots", p.g._containers.slots_used(), 4)
	p.eq("marker", p.g.marker(), 1)
	p.eq("used", p.g._movement.used_counts(), [0, 0, 0, 0, 0, 0, 0, 0])
	p.ready(0)
	p.eq("wizard", p.g.wizard(), _created())
	return p.finish()


func test_case_69_every_prompt_entry_can_be_finished() -> String:
	var problems := ""
	var pack := _ritual()
	var wizards := _wizards()
	var played := 0
	for number: int in wizards:
		for prompt: Dictionary in pack["prompts"]:
			for entry: Dictionary in prompt["entries"]:
				var p := State.Saved.new(_one_prompt([entry["steps"]], 1), 1, wizards[number])
				p.roll(1, 1)
				while p.g.state() == "answering" and p.problems.is_empty():
					var asked: Dictionary = p.g.request()
					var typed: bool = asked["kind"] in ["write_entry", "create_trait", "create_character"]
					p.eq("%s has an option" % asked["kind"], typed or not asked["options"].is_empty(), true)
					if p.problems.is_empty():
						p.say(Shared.Play.legal_answer(asked, func(_size: int) -> int: return 0))
				p.ended("prompt_limit")
				p.eq("count", p.g.count(), 1)
				played += 1
				if p.finish() != "":
					problems += "wizard %d, prompt %d: %s\n    " % [number, prompt["number"], p.finish()]
	return problems if played == 5 * 22 else "played %d" % played


func test_case_70_whole_games() -> String:
	var problems := ""
	for with_seed: int in range(1, 11):
		var answers := RandomNumberGenerator.new()
		answers.seed = 2000 + with_seed
		var p := _play(_ritual(), with_seed)
		var actions := 0
		while p.g.state() != "game_over" and p.problems.is_empty() and actions < 1000:
			if p.g.state() == "ready_to_roll":
				p.roll_dice()
			else:
				p.say(Shared.Play.legal_answer(p.g.request(),
						func(size: int) -> int: return answers.randi_range(0, size - 1)))
			actions += 1
		p.eq("reason is known", p.g.summary().get("reason") in Shared.REASONS, true)
		p.eq("starting lines", p.g.history().slice(0, 4), _lines_in_play())
		p.reload()
		problems += p.finish()
	return problems


func test_case_71_new_ids() -> String:
	var p := _play(_one_prompt([[{"kind": "gain_skill"}, {"kind": "create_character"}, WRITE_ENCOUNTER]]))
	p.roll()
	p.say({"name": "Row in the Dark", "type": "mundane"})
	p.say({"name": "Oona", "type": "mundane", "disposition": "neutral"})
	p.say_all(["Oona rows; I count.", {"option": "new", "name": "The Oars"}])
	p.has("skill_4", "name", "Row in the Dark")
	p.has("character_5", "name", "Oona")
	p.has("encounter_3", "container_id", "relationship_3")
	p.has("relationship_3", "name", "The Oars")
	return p.finish()


func test_case_72_the_first_roll_is_the_same() -> String:
	var p := _play(_ritual())
	var ready_made := State.Saved.new(_ritual())
	p.eq("roll", p.roll_dice()["roll"], ready_made.roll_dice()["roll"])
	p.eq("generator", p.rng.state, ready_made.rng.state)
	return p.finish() + ready_made.finish()


# --- "What you wrote" ---


func test_case_73_the_history_begins_with_the_starting_lines() -> String:
	var p := _play(_ritual())
	p.eq("history", p.g.history(), _lines_in_play())
	p.eq("number of lines", p.g.history().size(), 4)
	for line: Dictionary in p.g.history():
		for field: String in ["turn", "prompt", "entry"]:
			p.eq(field, line[field], 0)
	p.reload()
	return p.finish()


func _turns(lines: Array) -> Array:
	return lines.map(func(line: Dictionary) -> int: return line["turn"])


func test_case_74_starting_lines_are_not_counted() -> String:
	var p := _play(_one_prompt([[], []], 2))
	p.roll()
	p.play_on()
	p.ready(1)
	p.roll()
	p.play_on()
	p.ended("prompt_limit")
	p.eq("count", p.g.summary().get("count"), 2)
	p.eq("turns", _turns(p.g.summary().get("history", [])), [0, 0, 0, 0, 1, 2])
	return p.finish()


func test_case_75_the_line_of_a_lost_entry_stays() -> String:
	var p := _play(_one_prompt([[LOSE_ENCOUNTER], []], 2))
	p.roll()
	p.say("encounter_1")
	p.play_on()
	p.roll()
	p.play_on()
	p.has("encounter_1", "state", "lost")
	p.eq("first line", p.g.summary().get("history", [{}])[0], _lines_in_play()[0])
	return p.finish()


func test_case_76_the_ready_made_wizard_has_no_lines() -> String:
	var p := State.Saved.new(_one_prompt([[], []], 2))
	p.eq("history", p.g.history(), [])
	for turn: int in 2:
		p.roll()
		p.play_on()
	p.ended("prompt_limit")
	p.eq("turns", _turns(p.g.summary().get("history", [])), [1, 2])
	return p.finish()


# --- What is passed in ---


func test_what_is_passed_in_is_copied() -> String:
	var pack := _one_prompt([[LOSE_ENCOUNTER, {"kind": "kill_character"}], []])
	var given := [pack, _created(), _lines(), {"MAX_ACTIVE_CONTAINERS": 6}]
	var as_given := given.duplicate(true)
	var p := State.Saved.new(pack)
	p.g = GameScript.new(given[0], p.rng, given[1], given[2], given[3])
	var untouched: Dictionary = p.g.to_data()
	given[0]["prompts"][0]["entries"][0]["steps"].clear()
	given[1]["skills"][0]["name"] = "Changed"
	given[1]["projects"].clear()
	given[2][0]["text"] = "Changed"
	given[3]["MAX_ACTIVE_CONTAINERS"] = 1
	p.eq("the game", p.g.to_data(), untouched)
	p.eq("its wizard", p.g.wizard(), as_given[1])
	p.eq("its limits", p.g.limits()["MAX_ACTIVE_CONTAINERS"], 6)

	given = as_given.duplicate(true)
	p.g = GameScript.new(given[0], p.rng, given[1], given[2], given[3])
	p.g.wizard()["skills"].clear()
	p.g.limits().clear()
	p.roll()
	p.asks("choose_entry", ["encounter_1", "encounter_2"])
	p.play_on()
	p.eq("what was passed in", given, as_given)
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
