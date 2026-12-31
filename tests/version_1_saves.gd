extends RefCounted
## The saves of version 1 in tests/version_1/, and how each was reached. There are no
## tests in this file. test_save_version_1.gd opens the files and compares each with a
## game that is played to the same place now and never closed.
##
## The files were written by write_all() with the program as it was at commit a315175,
## the last one that wrote version 1. It cannot write them again with a later one, and
## says so. The pack is made up for these files, so they hold none of the Ritual
## prompts, and no change to the real pack concerns them.

const Reload := preload("res://tests/test_saved_game_reload.gd")
const FOLDER := "res://tests/version_1"

const CHECK := {"kind": "check_skill"}
const LOSE_RESOURCE := {"kind": "lose_resource"}
const GAIN_SKILL := {"kind": "gain_skill"}
const WRITE_EXPERIMENT := {"kind": "create_entry", "entry_kind": "experiment"}
const WRITE_ENCOUNTER := {"kind": "create_entry", "entry_kind": "encounter"}
const LOSE_PROJECT := {"kind": "lose_container", "container_kind": "project"}
const LOSE_RELATIONSHIP := {"kind": "lose_container", "container_kind": "relationship"}

const TEXT := "I count the lamps “twice”; one is new."
const HUM := {"name": "Hum", "type": "magical"}

const WIZARD := {
	"concept": "a lamplighter who counts too well.",
	"characters": [
		{"id": "bo", "name": "Bo", "description": "", "type": "mundane", "disposition": "friendly", "is_heir": false},
		{"id": "edda", "name": "Edda", "description": "", "type": "mundane", "disposition": "neutral", "is_heir": false},
		{"id": "wren", "name": "Wren", "description": "", "type": "magical", "disposition": "friendly", "is_heir": true},
	],
	"skills": [
		{"id": "climb", "name": "Climb", "type": "mundane"},
		{"id": "call_moths", "name": "Call Moths", "type": "magical"},
	],
	"resources": [
		{"id": "ladder", "name": "A Ladder", "type": "mundane", "stationary": false},
		{"id": "tower", "name": "The Gas Tower", "type": "mundane", "stationary": true},
	],
	"traditions": [{"id": "wick_lore", "name": "Wick Lore", "linked_id": "call_moths"}],
	"relationships": [
		{"id": "crew", "name": "The Crew", "entries": [{"id": "crew_1", "text": "Bo lends me gloves."}]},
		{"id": "stairs", "name": "The Stairs", "entries": [{"id": "stairs_1", "text": "Edda asks for the rent."}]},
	],
	"projects": [
		{"id": "map", "name": "Map the Dark", "entries": [{"id": "map_1", "text": "I draw a street that is not there."}]},
		{"id": "flame", "name": "Keep One Flame", "entries": [{"id": "flame_1", "text": "It burns under water."}]},
	],
}

const CREATION := {"steps": [
	{"kind": "name", "text": ""},
	{"kind": "concept", "text": "Who are you?"},
	{"kind": "characters", "text": "", "ask": [
		{"count": 1, "type": "mundane"}, {"count": 1, "type": "magical", "is_heir": true}]},
	{"kind": "skills", "text": "", "ask": [{"count": 2}]},
	{"kind": "resources", "text": "", "ask": [{"count": 1}]},
	{"kind": "tradition", "text": "", "linked_text": "", "linked_kinds": ["character", "skill"]},
	{"kind": "entries", "text": "", "ask": [{"count": 1, "entry_kind": "encounter"}, {"count": 1}]},
]}


## One prompt with these entries. There is no prompt limit unless one is given.
static func pack(entries: Array, limit: Variant = null) -> Dictionary:
	return {
		"name": "Lamps", "wraps": true, "prompt_limit": limit,
		"prompts": [{"number": 1, "entries": entries.map(
				func(steps: Array) -> Dictionary: return {"text": "A lamp.", "steps": steps})}],
		"wizard": WIZARD.duplicate(true), "creation": CREATION.duplicate(true),
	}


## The same with a wizard who has no trait that could pay, but Wren is living.
static func poor(entries: Array) -> Dictionary:
	var made := pack(entries)
	for list: String in ["skills", "resources", "traditions"]:
		made["wizard"][list] = []
	return made


static func _containers(kind: String, sizes: Array) -> Array:
	var made := []
	for i: int in sizes.size():
		var id := "old_%s_%d" % [kind, i + 1]
		made.append({"id": id, "name": id, "entries": range(sizes[i]).map(
				func(n: int) -> Dictionary: return {"id": "%s_%d" % [id, n], "text": "Old."})})
	return made


## Every game that was saved: file name to its pack and what the player did. "roll"
## uses the known dice 1 and 1, "dice" draws them; anything else is an answer.
static func games() -> Dictionary:
	var choice := {"kind": "choice", "pick": 2, "options": [[CHECK], [LOSE_RESOURCE]]}
	var nearly := pack([[CHECK, WRITE_EXPERIMENT]])
	nearly["wizard"]["projects"][1]["entries"].append({"id": "flame_2", "text": "It hums."})
	var full := pack([[WRITE_EXPERIMENT]])
	full["wizard"]["relationships"] = _containers("relationship", [1, 1, 1, 1, 1])
	full["wizard"]["projects"] = []
	var alone := pack([[WRITE_ENCOUNTER]])
	alone["wizard"]["relationships"] = _containers("relationship", [3])
	alone["wizard"]["projects"] = _containers("project", [1, 1, 1, 1])
	var move := {"kind": "move_entry", "entry_kind": "experiment", "from": ["active"], "up_to": 2}

	var archive := []
	for turn: int in range(1, 6):
		var given_up: String = ["map", "flame", "project_1", "project_2", "project_3"][turn - 1]
		var saved: String = ["map_1", "flame_1", "experiment_1", "experiment_2", "experiment_3"][turn - 1]
		archive.append_array(["roll", given_up, saved])
		if turn < 5:
			archive.append_array(["experiment", TEXT, {"option": "new", "name": "Project %d" % turn}])

	return {
		"request_choose_option": [pack([[choice]]), ["roll", 1, "climb"]],
		"request_accept_optional": [pack([[{"kind": "optional", "steps": [CHECK]}]]), ["roll"]],
		"request_pay_cost": [pack([[CHECK]]), ["roll"]],
		"request_choose_trait": [pack([[{"kind": "kill_character"}]]), ["roll"]],
		"request_uncheck_after_completion": [nearly, ["roll", "call_moths", TEXT, "flame"]],
		"request_create_trait": [pack([[{"kind": "gain_resource"}]]), ["roll"]],
		"request_create_character": [
			pack([[{"kind": "kill_character", "disposition": "hostile"}]]), ["roll"]],
		"request_choose_entry_kind": [pack([[]]), ["roll"]],
		"request_write_entry": [pack([[WRITE_ENCOUNTER]]), ["roll"]],
		"request_give_up_container": [full, ["roll", TEXT]],
		"request_save_entry": [pack([[LOSE_RELATIONSHIP]]), ["roll", "crew"]],
		"request_drop_archived": [pack([[LOSE_PROJECT], [LOSE_PROJECT], [LOSE_PROJECT],
				[LOSE_PROJECT], [LOSE_PROJECT]]), archive],
		"request_choose_entry": [pack([[move]]), ["roll", "map_1", "flame"]],
		"request_place_entry": [pack([[WRITE_ENCOUNTER]]), ["roll", TEXT]],

		"before_the_first_roll": [pack([[CHECK], [], [WRITE_ENCOUNTER], []], 3), []],
		"between_two_prompts": [pack([[{"kind": "create_character"}], [CHECK], []]),
				["dice", {"name": "Ivo", "type": "magical", "disposition": "neutral"},
				"encounter", TEXT, "crew"]],
		# The next answers lead to a cost that nothing can pay.
		"before_an_unpaid_cost": [poor([[GAIN_SKILL, CHECK, CHECK]]), ["roll"]],

		"ended_unpaid_cost": [poor([[], [GAIN_SKILL, CHECK, LOSE_RESOURCE]]),
				["roll", "encounter", TEXT, "crew", "roll", HUM, "skill_1"]],
		"ended_unpaid_cost_in_a_choice": [
			poor([[{"kind": "choice", "pick": 1, "options": [[CHECK], [LOSE_RESOURCE]]}]]), ["roll"]],
		"ended_last_relationship_lost": [alone, ["roll", TEXT, "old_relationship_1", "none"]],
		"ended_prompt_limit": [pack([[WRITE_ENCOUNTER]], 1), ["roll", TEXT, "crew"]],
		"ended_no_entries_left": [pack([[WRITE_ENCOUNTER]]), ["roll", TEXT, "crew", "roll"]],
	}


## The answers that make a wizard, in order.
const ANSWERS := [
	{"name": "Ottilie Vance"}, {"text": "She lights the harbour lamps."},
	{"name": "Bo", "disposition": "friendly"}, {"name": "Wren", "disposition": "neutral"},
	{"name": "Climb", "type": "mundane"}, {"name": "Call Moths", "type": "magical"},
	{"name": "A Ladder", "type": "mundane"}, {"name": "Wick Lore"},
	{"kind": "skill", "name": "Trim the Dark", "type": "magical"},
	{"text": "Bo lends me gloves.", "container_name": "The Crew"},
	{"kind": "experiment", "text": "It burns under water.", "container_name": "Keep One Flame"},
]
## Every wizard that was being made: file name to how many answers were given.
const CREATIONS := {"creation_new": 0, "creation_at_question_5": 4, "creation_look_over": 11}
## The game of the wizard who was made, after its first prompt.
const CREATED := "created_wizard_between_two_prompts"


## The game with this name, played to where it was saved. More fields may be given
## that the pack has by now.
static func played(name: String, more: Dictionary = {}) -> Reload.Filed:
	var game: Array = games()[name]
	var p := Reload.Filed.new(game[0].merged(more), 5)
	_play(p, game[1])
	return p


static func _play(p: Reload.Filed, actions: Array) -> void:
	for action: Variant in actions:
		if action is String and action == "roll":
			p.roll()
		elif action is String and action == "dice":
			p.roll_dice()
		else:
			p.say(action)


static func creation_pack(more: Dictionary = {}) -> Dictionary:
	return pack([[CHECK], [WRITE_EXPERIMENT], []], 3).merged(more)


static func making(answers: int, more: Dictionary = {}) -> Reload.Making:
	var m := Reload.Making.new(creation_pack(more), 5)
	for value: Dictionary in ANSWERS.slice(0, answers):
		m.say(value)
	return m


static func created(more: Dictionary = {}) -> Reload.Filed:
	var p := making(ANSWERS.size(), more).begin_game()
	_play(p, ["roll", "skill_1", "encounter", TEXT, "relationship_1"])
	return p


## Every file name, without its ending.
static func names() -> Array:
	return games().keys() + CREATIONS.keys() + [CREATED]


static func bytes_of(name: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(FOLDER.path_join(name + ".sav"))


## Writes every file into the folder. Returns what went wrong, or "".
static func write_all(folder: String) -> String:
	if SaveFilesFormat.VERSION != 1:
		return "only the program that saved as version 1 can write these files"
	var problems := ""
	for name: String in names():
		var data := {}
		if CREATIONS.has(name):
			var m := making(CREATIONS[name])
			problems += m.finish()
			data = m.data()
		else:
			var p := created() if name == CREATED else played(name)
			problems += p.finish()
			data = p.data()
		var file := FileAccess.open(folder.path_join(name + ".sav"), FileAccess.WRITE)
		file.store_buffer(SaveFilesFormat.make_bytes(data)["bytes"])
		file.close()
	return problems
