extends RefCounted
## Whether the data of a save fits: that everything real does, and case 61 of
## hub/specs/save-and-resume.md, section 12. Each field and rule of 8.2 on its own
## is in test_save_check_rules.gd, which uses the helpers at the end of this file.

const Shared := preload("res://tests/test_game.gd")
const State := preload("res://tests/test_game_state.gd")
const Files := preload("res://tests/test_save_files.gd")
const CreationData := preload("res://tests/test_creation_data.gd")
const RITUAL := "res://assets/packs/ritual"

const TEXT := "The lamp hums; \"nobody\" lit it."
const CHECK := {"kind": "check_skill"}
const LOSE_RESOURCE := {"kind": "lose_resource"}
const WRITE_EXPERIMENT := {"kind": "create_entry", "entry_kind": "experiment"}
const WRITE_ENCOUNTER := {"kind": "create_entry", "entry_kind": "encounter"}
const LOSE_PROJECT := {"kind": "lose_container", "container_kind": "project"}
const MOVE_TWO := {
	"kind": "move_entry", "entry_kind": "experiment", "from": ["active"], "up_to": 2,
}
const HUM := {"name": "Hum", "type": "magical"}
## Every kind of prompts-and-movement.md, 10.2.
const REQUEST_KINDS := [
	"accept_optional", "choose_entry", "choose_entry_kind", "choose_option", "choose_trait",
	"create_character", "create_trait", "drop_archived", "give_up_container", "pay_cost",
	"place_entry", "save_entry", "uncheck_after_completion", "write_entry",
]

var _script_errors := Shared.ScriptErrors.new()


# --- Everything real fits ---


func _whole_games(wizard: Dictionary, lines: Array, answers_from: int) -> String:
	var problems := ""
	for with_seed: int in range(1, 11):
		var answers := RandomNumberGenerator.new()
		answers.seed = answers_from + with_seed
		var p := Checked.new(ritual(), with_seed, wizard, lines)
		var actions := 0
		while p.g.state() != "game_over" and p.problems.is_empty() and actions < 1000:
			if p.g.state() == "answering":
				p.say(Shared.Play.legal_answer(p.g.request(),
						func(size: int) -> int: return answers.randi_range(0, size - 1)))
			else:
				var old: Array = p.g.can_die_of_age()
				if old.size() > 1 and answers.randi_range(0, 3) == 0:
					p.age(old[0])
				p.roll_dice()
			actions += 1
		p.eq("the game is over", p.g.state(), "game_over")
		p.eq("every action was checked", p.checks > actions, true)
		problems += p.finish()
	return problems


func test_whole_games_of_the_ready_made_wizard() -> String:
	return _whole_games({}, [], 3000)


func test_whole_games_of_the_created_wizard() -> String:
	return _whole_games(CreationData.WIZARD, CreationData.STARTING_LINES, 4000)


func test_every_question_of_creation() -> String:
	var c := Files.Check.new()
	var pack := ritual()
	var s := CreationData.new_one(pack["creation"], limits())
	var seen := []
	for i in CreationData.IDS.size() + 1:
		seen.append(s.c.draft()["open"])
		for reread: bool in [false, true]:
			_fits_through_bytes(c, "at %s" % seen.back(), creation_data(s.c.draft(), pack, reread))
		if i < CreationData.IDS.size():
			s.say(CreationData.DRAFT_ROW_22["answers"][seen.back()])
	c.same("questions seen", seen, CreationData.IDS + ["review"])
	# Every one opened again from the look over.
	for id: String in CreationData.IDS:
		s.go(id)
		_fits_through_bytes(c, "back at %s" % id, creation_data(s.c.draft(), pack))
	return c.text() + s.finish()


func test_every_kind_of_request() -> String:
	var problems := ""
	var seen := {}
	for p: Checked in games_at_requests():
		seen[p.g.request().get("kind")] = true
		p.play_on()
		problems += p.finish()
	var kinds := seen.keys()
	kinds.sort()
	return problems if kinds == REQUEST_KINDS else problems + "seen: %s" % [kinds]


func test_every_ending() -> String:
	var problems := ""
	var games := ended_games()
	for reason: String in games:
		games[reason].ended(reason.get_slice(" ", 0))
		problems += games[reason].finish()
	return problems


## A Project completed by the first of two moves: what is to be asked after the
## uncheck waits in `completion.then`, and stays there once it is asked.
func test_a_question_that_waits_for_the_uncheck() -> String:
	var pack := one_prompt([[CHECK, MOVE_TWO]])
	pack["wizard"]["projects"][1]["entries"].append({"id": "second", "text": "It knocks twice."})
	pack["wizard"]["projects"].append(
			{"id": "third", "name": "Third", "entries": [{"id": "third_1", "text": "A line."}]})
	var p := Checked.new(pack)
	p.roll()
	p.say_all(["draw_a_warding_circle", "until_the_ink_moves", "prove_it_was_real"])
	var then: Dictionary = p.g.to_data()["completion"]["then"]
	p.eq("waiting", [p.g.request()["kind"], then["result"], then["question"].has("step")],
			["uncheck_after_completion", "question", false])
	p.say("none")
	p.eq("asked", p.g.request()["kind"], "choose_entry")
	p.play_on()
	return p.finish()


## The rules number new traits without a look at the containers.
func test_a_trait_with_the_id_of_a_container() -> String:
	var pack := one_prompt([[{"kind": "gain_skill"}]])
	pack["wizard"]["projects"][0]["id"] = "skill_1"
	var p := Checked.new(pack)
	p.roll()
	p.say(HUM)
	p.eq("ids", [p.g.record()["traits"].any(func(item: Dictionary) -> bool:
			return item["id"] == "skill_1")], [true])
	p.play_on()
	return p.finish()


func test_other_packs() -> String:
	var pack := ritual()
	pack["creation"] = null
	pack["prompt_limit"] = null
	pack["wraps"] = false
	var p := Checked.new(pack)
	p.roll()
	p.play_on()
	# Somebody dies of age before the first roll, and somebody after it.
	var q := Checked.new(ritual())
	q.age("dana")
	q.roll()
	q.play_on()
	q.age("marcus")
	return p.finish() + q.finish()


func test_other_limits_and_a_record_over_them() -> String:
	var c := Files.Check.new()
	var data := playing().data()
	for limit: String in data["limits"]:
		data["limits"][limit] += 3
	_fits_through_bytes(c, "higher limits", data)
	for limit: String in data["limits"]:
		data["limits"][limit] = 0
	_fits_through_bytes(c, "a record over every limit", data)
	return c.text()


# --- Case 61, through a real file ---


func test_case_61_whole_files_with_wrong_contents() -> String:
	var c := Files.Check.new()
	var folder := Files.Folder.new()
	var program := SaveFiles.new(folder.path, SaveCheck.fits)
	var good := playing().data()
	var making := creation_data(CreationData.full_draft())
	for data: Dictionary in [good, making]:
		folder.write("game.sav", Files.bytes_of(data))
		c.same("unchanged", program.look()["result"], "ready")

	var bad := {}
	var change := func(what: String, from: Dictionary, how: Callable) -> void:
		bad[what] = from.duplicate(true)
		how.call(bad[what])
	change.call("game left out", good, func(d: Dictionary) -> void: d.erase("game"))
	change.call("an extra field", good, func(d: Dictionary) -> void: d["extra"] = 1)
	change.call("count as text", good, func(d: Dictionary) -> void: d["game"]["count"] = "0")
	change.call("asleep", good, func(d: Dictionary) -> void: d["game"]["state"] = "asleep")
	change.call("marker of 99", good, func(d: Dictionary) -> void:
		d["game"]["movement"]["marker"] = 99)
	change.call("unknown id in archive", good, func(d: Dictionary) -> void:
		d["game"]["containers"]["archive"].append("nobody"))
	change.call("no request", good, func(d: Dictionary) -> void: d["game"]["request"] = {})
	change.call("random.state x", good, func(d: Dictionary) -> void: d["random"]["state"] = "x")
	change.call("draft and game", good, func(d: Dictionary) -> void:
		d["draft"] = making["draft"].duplicate(true))
	change.call("game and draft", making, func(d: Dictionary) -> void:
		d["game"] = good["game"].duplicate(true))
	change.call("a draft with a gap", making, func(d: Dictionary) -> void:
		d["draft"]["answers"].erase("skill_1"))
	for what: String in bad:
		folder.write("game.sav", Files.bytes_of(bad[what]))
		var before := folder.files()
		var looked := program.look()
		c.same(what, [looked["result"], looked["data"]], ["damaged", null])
		c.same(what + ", files", folder.files(), before)
	return c.text()


# --- The script ---


func test_the_scripts_use_nothing_they_should_not() -> String:
	var problems := ""
	for file: String in ["save_check.gd", "save_check_forms.gd"]:
		var text := FileAccess.get_file_as_string("res://scripts/sim/" + file)
		for word: String in ["user://", "Balance", "PackLoader", "Node", "load("]:
			if text == "" or text.contains(word):
				problems += "%s has %s; " % [file, word]
	return problems


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()


# --- Helpers, for the other test file too ---


static func ritual() -> Dictionary:
	return PackLoader.new().load_pack(RITUAL)["pack"]


## All 15 limits.
static func limits() -> Dictionary:
	var all := {}
	var constants: Dictionary = (Balance as Script).get_script_constant_map()
	for limit: String in constants:
		if limit != "PACK_NUMBER_MAX":
			all[limit] = constants[limit]
	return all


static func creation_data(draft: Dictionary, pack: Dictionary = ritual(),
		reread := false) -> Dictionary:
	return {
		"phase": "creation", "pack": pack, "limits": limits(),
		"random": {"seed": "1", "state": "-5114255963836862429"}, "draft": draft,
		"wizard": null, "game": null, "screen": {"reread_entries": reread},
	}


## The data as it comes back from the bytes of a save, or null if it does not fit.
static func through_bytes(data: Dictionary) -> Variant:
	return SaveFilesFormat.check_bytes(Files.bytes_of(data), SaveCheck.fits)["data"]


static func _fits_through_bytes(c: Files.Check, what: String, data: Dictionary) -> void:
	c.same(what, through_bytes(data), data)


## The real pack and wizard, with one prompt that has these entries. Without succession
## data, so that a death ends the game although Wren is the Heir.
static func one_prompt(entries: Array) -> Dictionary:
	var pack := ritual()
	pack["prompts"] = [{"number": 1, "entries": entries.map(
			func(steps: Array) -> Dictionary: return {"text": "Text.", "steps": steps})}]
	pack["succession"] = null
	return pack


static func _at(pack: Dictionary, answers: Array) -> Checked:
	var p := Checked.new(pack)
	p.roll()
	p.say_all(answers)
	return p


static func _containers(kind: String, sizes: Array) -> Array:
	var made := []
	for i: int in sizes.size():
		var id := "%s_of_old_%d" % [kind, i + 1]
		made.append({"id": id, "name": id, "entries": range(sizes[i]).map(
				func(n: int) -> Dictionary: return {"id": "%s_%d" % [id, n], "text": "Old."})})
	return made


## The real pack in the middle of its second prompt.
static func playing() -> Checked:
	var p := Checked.new(ritual())
	p.roll(8, 1)
	p.play_on()
	p.roll(10, 5)
	p.say(Shared.Play.legal_answer(p.g.request(), func(_size: int) -> int: return 0))
	p.eq("still answering", p.g.state(), "answering")
	return p


## A game at each kind of request, as in cases 1 to 14.
static func games_at_requests() -> Array[Checked]:
	var choice := {"kind": "choice", "pick": 2, "options": [[CHECK], [LOSE_RESOURCE]]}
	var nearly := one_prompt([[CHECK, WRITE_EXPERIMENT]])
	nearly["wizard"]["projects"][1]["entries"].append({"id": "second", "text": "It knocks twice."})
	var full := one_prompt([[WRITE_EXPERIMENT]])
	full["wizard"]["relationships"] = _containers("relationship", [1, 1, 1, 1, 1])
	full["wizard"]["projects"] = []
	var games: Array[Checked] = [
		_at(one_prompt([[choice]]), [1, "read_the_room"]),
		_at(one_prompt([[{"kind": "optional", "steps": [choice]}]]), []),
		_at(one_prompt([[{"kind": "optional", "steps": [choice]}]]), ["yes", 1]),
		_at(one_prompt([[CHECK]]), []),
		_at(one_prompt([[{"kind": "kill_character"}]]), []),
		_at(nearly, ["draw_a_warding_circle", TEXT, "prove_it_was_real"]),
		_at(one_prompt([[{"kind": "gain_resource"}]]), []),
		_at(one_prompt([[{"kind": "kill_character", "disposition": "hostile"}]]), []),
		_at(one_prompt([[]]), []),
		_at(one_prompt([[WRITE_ENCOUNTER]]), []),
		_at(full, [TEXT]),
		_at(one_prompt([[{"kind": "lose_container", "container_kind": "relationship"}]]), ["family"]),
		_at(one_prompt([[MOVE_TWO]]), ["until_the_ink_moves", "prove_it_was_real"]),
		_at(one_prompt([[WRITE_ENCOUNTER]]), [TEXT]),
	]
	var steps := [LOSE_PROJECT]
	var p := Checked.new(one_prompt([steps, steps, steps, steps, steps]))
	for turn: int in range(1, 6):
		p.roll()
		p.say(p.options()[0]["id"])
		p.say(p.options()[0])
		if turn < 5:
			p.say_all(["experiment", TEXT, {"option": "new", "name": "Project %d" % turn}])
	games.append(p)
	return games


## A game that has ended for each reason, by what it is.
static func ended_games() -> Dictionary:
	var poor := one_prompt([[{"kind": "gain_skill"}, CHECK, CHECK]])
	for list: String in ["skills", "resources", "traditions"]:
		poor["wizard"][list] = []
	var in_choice := poor.duplicate(true)
	in_choice["prompts"][0]["entries"][0]["steps"] = [
		{"kind": "choice", "pick": 1, "options": [[CHECK], [LOSE_RESOURCE]]},
	]
	var filtered := poor.duplicate(true)
	filtered["prompts"][0]["entries"][0]["steps"] = [{"kind": "check_skill", "type": "magical"}]
	var alone := one_prompt([[WRITE_ENCOUNTER]])
	alone["wizard"]["relationships"] = _containers("relationship", [3])
	alone["wizard"]["projects"] = _containers("project", [1, 1, 1, 1])
	var short := one_prompt([[WRITE_ENCOUNTER], []])
	short["prompt_limit"] = 1
	var games := {
		"unpaid_cost": _at(poor, [HUM, "skill_1"]),
		"unpaid_cost in a choice": _at(in_choice, []),
		"unpaid_cost with a filter": _at(filtered, []),
		"last_relationship_lost": _at(alone, [TEXT, "relationship_of_old_1", "none"]),
		"prompt_limit": _at(short, []),
		"no_entries_left": _at(one_prompt([[WRITE_ENCOUNTER]]), []),
	}
	games["prompt_limit"].play_on()
	games["no_entries_left"].play_on()
	games["no_entries_left"].roll()
	return games


## A game whose data must fit after every action, and come back the same from the
## bytes of a save. It keeps what the screen is given, as a program would.
class Checked extends "res://tests/test_game_state.gd".Saved:
	var screen := {"roll": {}, "visit_events": [], "last_events": []}
	var checks := 0

	func _init(with_pack: Dictionary, with_seed: int = 1, with_wizard: Dictionary = {},
			lines: Array = []) -> void:
		super(with_pack, with_seed, with_wizard, lines)
		check("the start")

	func age(id: String) -> void:
		_accept("age", g.declare_dead_of_age(id))

	## All the data of a save, put together by hand.
	func data() -> Dictionary:
		var all_limits: Dictionary = load("res://tests/test_save_check.gd").limits()
		return {
			"phase": "game", "pack": pack, "limits": all_limits.merged(g.limits(), true),
			"random": {"seed": str(rng.seed), "state": str(rng.state)}, "draft": null,
			"wizard": g.wizard(), "game": g.to_data(), "screen": screen,
		}.duplicate(true)

	func check(what: String) -> void:
		checks += 1
		var now := data()
		var before := now.duplicate(true)
		eq("fits after " + what, SaveCheck.fits(now), true)
		eq("the data after checking " + what, now, before)
		eq("through bytes after " + what, SaveFilesFormat.check_bytes(
				SaveFilesFormat.make_bytes(now)["bytes"], SaveCheck.fits), {"result": "ready", "data": now})

	func _accept(what: String, result: Dictionary) -> Dictionary:
		super(what, result)
		if last.has("roll") and not last["roll"].is_empty():
			screen["roll"] = last["roll"].duplicate(true)
			screen["visit_events"] = []
		screen["visit_events"].append_array(last["events"].duplicate(true))
		screen["last_events"] = last["events"].duplicate(true)
		check(what)
		return last
