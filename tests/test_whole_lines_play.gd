extends RefCounted
## What the tests of whole lines of wizards share: a game that knows what a succession must
## leave on the record. There are no tests in this file. test_whole_lines.gd,
## test_practice_rules.gd and those named test_saved_succession... use it.
##
## The words "Bare", "usual answers", "Spread", P(n) and R(n) are those of section 13 of
## hub/specs/succession.md. The starts are in test_game_succession.gd.

const Lines := preload("res://tests/test_game_succession.gd")
const Shared := preload("res://tests/test_game.gd")
const Reload := preload("res://tests/test_saved_game_reload.gd")
const States := preload("res://tests/succession_states.gd")

const NO_SLOT_TO_LOSE := "no_slot_to_lose"

## Cases 66 and 89: how many games, with seeds from 1. The generator that picks the
## answers has the seed ANSWERS plus that of the game. With this number some lines have
## three wizards, and some successions cost a slot and others nothing.
const GAMES := 10
const ANSWERS := 4000


## A Line with a seed of its own, whose dice may be rolled. At each death it notes the
## record, and at the end of the succession it checks the table of 5.8 against it. It
## works out the price from 5.6 itself, and what was answered from the answers.
class Player extends "res://tests/test_game_succession.gd".Line:
	## Answers in place of the usual ones, by the kind of question. One that is not
	## offered is not given.
	var instead := {}
	## The price of each succession so far; "line" if the line ended instead.
	var prices := []
	## The kind of every question that was answered.
	var asked_kinds := []

	var _before := {}  # the record before the action
	var _death := {}  # what was noted at the death, and answered since; {} outside one

	func _init(with_pack: Dictionary, with_seed: int = 1, with_wizard: Dictionary = {},
			lines: Array = [], with_limits: Dictionary = {}) -> void:
		super(with_pack, with_wizard, lines, with_limits)
		rng.seed = with_seed
		_untouched = _never_changed()

	# Playing.

	func roll(forward_die: int = 1, back_die: int = 1) -> Dictionary:
		_before = g.record()
		super(forward_die, back_die)
		_follow({}, null)
		return last

	## Only this may change the generator: Line looks at it after every action.
	func roll_dice() -> Dictionary:
		_before = g.record()
		var result: Dictionary = g.roll()
		_untouched["generator"] = rng.state
		_accept("roll", result)
		_follow({}, null)
		return last

	func say(value: Variant) -> Dictionary:
		_before = g.record()
		var asked: Dictionary = g.request()
		super(value)
		asked_kinds.append(asked.get("kind", ""))
		_follow(asked, value)
		return last

	## The usual answer to any question. A new Magical Character is made the Heir.
	func next_answer() -> Variant:
		var asked: Dictionary = g.request()
		if option_ids(asked).has(instead.get(asked["kind"])):
			return instead[asked["kind"]]
		if asked["step_kind"] == "succession":
			return usual_answer()
		return with_heir(asked, legal_answer(asked, func(_size: int) -> int: return 0))

	## A legal answer picked by another generator, with the same rule for the Heir.
	static func picked_answer(asked: Dictionary, answers: RandomNumberGenerator) -> Variant:
		return with_heir(asked, legal_answer(asked,
				func(size: int) -> int: return answers.randi_range(0, size - 1)))

	static func with_heir(asked: Dictionary, value: Variant) -> Variant:
		if asked.get("may_be_heir", false) and value["type"] == "magical":
			value["is_heir"] = true
		return value

	## Gives next_answer() until this question is open. step is that of the succession, or
	## 0 for a question of the prompt.
	func to(kind: String, step: int = 0, number: int = 1, wizards: int = 2) -> void:
		while g.state() == "answering" and problems.is_empty():
			var asked: Dictionary = g.request()
			if [asked["kind"], asked.get("succession_step", 0), asked.get("number", 1), g.line().size()] \
					== [kind, step, number, wizards]:
				return
			say(next_answer())
		problems.append("%s %d of step %d was not asked of wizard %d" % [kind, number, step, wizards])

	func to_the_end_of_the_prompt() -> void:
		while g.state() == "answering" and problems.is_empty():
			say(next_answer())

	# What a succession leaves behind.

	func _follow(asked: Dictionary, value: Variant) -> void:
		if not problems.is_empty():
			return
		if not _death.is_empty():
			_note_answer(asked, value)
			var over := over_event()
			if not over.is_empty():
				prices.append(over["price"])
				_check_table(over["price"])
				_death = {}
			elif g.state() == "game_over":
				prices.append("line")
				eq("why a succession ended the game", g.summary()["reason"], NO_SLOT_TO_LOSE)
				_check_table("line")
				_death = {}
		if last["events"].any(func(event: Dictionary) -> bool:
				return event["event"] == "wizard" and event["change"] == "took_over"):
			_note_death()

	func _note_death() -> void:
		var events: Array = last["events"]
		var number: int = g.line().size()
		var at := events.find({"event": "wizard", "number": number, "change": "took_over"})
		eq("the event of the Heir is there", at >= 0, true)
		# The record at the death is the one now, without steps 1 and 2.
		var record: Dictionary = g.record()
		for event: Dictionary in events.slice(at + 1):
			eq("what goes at once", [event["event"], event.get("action")], ["trait", "lose"])
			_in(record["traits"], event["id"])["lost"] = false
		_in(record["traits"], g.line()[-1]["character_id"]).merge(
				{"is_heir": true, "became_wizard": false}, true)
		if events[0]["event"] == "wizard":
			eq("the record at the death", record, _before)
		_death = {
			"record": record, "archive": record["archive"].duplicate(), "place": {
				"turn": g.count() + 1, "prompt": g.marker(), "entry": g.to_data()["visit"]["entry"],
				"wizard": number,
			},
			"skills": [], "encounters": [], "experiment": "", "kept": "", "saving": "",
			"tradition": "", "unchecked": "", "given_up": [], "completed": [],
		}

	func _note_answer(asked: Dictionary, value: Variant) -> void:
		for event: Dictionary in last["events"]:
			if event["event"] == "container" and event["change"] in ["given_up", "completed"]:
				_death[event["change"]].append(event["id"])
		match asked["kind"]:
			"create_trait":
				_death["skills"].append(last["events"][0]["id"])
			"write_entry":
				var written: Dictionary = g.history()[-1]
				eq("whose line it is", written.merged(_death["place"], true), written)
				if asked["succession_step"] == 3:
					_death["encounters"].append(written["id"])
				else:
					_death["experiment"] = written["id"]
			"keep_project":
				_death["kept"] = value
			"choose_trait":
				_death["tradition"] = value
			"uncheck_after_completion":
				_death["unchecked"] = value
			"save_entry":
				_death["saving"] = value
				if value != "none" and g.request().get("kind", "") != "drop_archived":
					_death["archive"].append(value)
			"drop_archived":
				if value != "none":
					_death["archive"].erase(value)
					_death["archive"].append(_death["saving"])

	func _check_table(price: String) -> void:
		var was: Dictionary = _death["record"]
		var now: Dictionary = g.record()

		var expected_price := "slot" if was["slots"] > 2 else "line"
		if not _death["completed"].is_empty():
			expected_price = "none"
		elif was["traits"].filter(func(item: Dictionary) -> bool:
				return item["kind"] == "tradition" and not item["lost"]).size() >= 2:
			expected_price = "tradition"
		eq("the price", price, expected_price)
		eq("a Tradition was asked for", _death["tradition"] != "", price == "tradition")
		eq("slots", now["slots"], was["slots"] - (1 if price == "slot" else 0))

		# Traits: those there were, changed as the steps say, and the new Skills.
		var expected: Array = was["traits"].duplicate(true)
		for item: Dictionary in expected:
			if item["kind"] == "skill":
				item["lost"] = true
		_in(expected, g.line()[-1]["character_id"]).merge({"is_heir": false, "became_wizard": true}, true)
		if _death["tradition"] != "":
			_in(expected, _death["tradition"])["lost"] = true
		if not _death["unchecked"] in ["", "none"]:
			_in(expected, _death["unchecked"])["checked"] = false
		eq("the traits there were", now["traits"].filter(func(item: Dictionary) -> bool:
				return not item["id"] in _death["skills"]), expected)
		eq("held Skills", held("skill"), _death["skills"])
		for id: String in _death["skills"]:
			has(id, "checked", false)
		eq("Heirs", now["traits"].filter(func(item: Dictionary) -> bool:
				return item.get("is_heir", false)), [])

		eq("Archive", now["archive"], _death["archive"])
		_check_containers(was, now)

	func _check_containers(was: Dictionary, now: Dictionary) -> void:
		var new_ones: Array = now["containers"].slice(was["containers"].size()).map(
				func(box: Dictionary) -> String: return box["id"])
		for old: Dictionary in was["containers"]:
			var state: String = old["state"]
			if state == "active" and old["id"] != _death["kept"]:
				state = "lost"
			elif old["id"] == _death["kept"]:
				state = _state_of(old["id"])
			has(old["id"], "state", state)
			if old["state"] == "completed":
				eq("a completed Project", item(old["id"]), old)
		for id: String in new_ones:
			has(id, "state", _state_of(id))

		var relationships := active("relationship")
		eq("active Relationships are 1 or 2 new ones", relationships.size() in [1, 2] \
				and relationships.all(func(id: String) -> bool: return new_ones.has(id)), true)
		eq("active Projects are the kept one and a new one", active("project").all(
				func(id: String) -> bool: return id == _death["kept"] or new_ones.has(id)), true)
		eq("completed at most one", _death["completed"].size() <= 1, true)

		# Every entry that is on the record where it was, lost, or saved.
		eq("Encounters written", _death["encounters"].size(), 2)
		for entry: Dictionary in now["entries"]:
			var id: String = entry["id"]
			var box := item(entry["container_id"])
			var expected: String = "archived" if _death["archive"].has(id) else box["state"]
			var before := _in(was["entries"], id)
			if not before.is_empty() and before["state"] != "active":
				# Not in a container at the death: it can only leave the Archive.
				expected = before["state"]
				if expected == "archived" and not _death["archive"].has(id):
					expected = "lost"
			has(id, "state", expected)
			eq("%s is in its container" % id, box["entries"].has(id), expected in ["active", "completed"])
		for id: String in _death["encounters"]:
			eq("%s went in a new Relationship" % id, new_ones.has(item(id)["container_id"]), true)
			has(item(id)["container_id"], "kind", "relationship")
		var project: String = item(_death["experiment"])["container_id"]
		eq("the Experiment went in the kept Project or a new one",
				project == _death["kept"] or new_ones.has(project), true)
		has(project, "kind", "project")

	func _state_of(id: String) -> String:
		if _death["given_up"].has(id):
			return "lost"
		return "completed" if _death["completed"].has(id) else "active"

	static func _in(items: Array, id: String) -> Dictionary:
		for found: Dictionary in items:
			if found["id"] == id:
				return found
		return {}


# --- Two games side by side ---


## p was reloaded and open was never saved. Plays both to the end of the prompt with the
## same answers, those that open would give. Then the next roll must be the same too.
static func finish_both(p: Player, open: Player) -> void:
	while open.g.state() == "answering" and p.problems.is_empty() and open.problems.is_empty():
		var value: Variant = open.next_answer()
		p.eq("result of %s" % [value], p.say(value), open.say(value))
	p.eq("everything at the end of the prompt", p.look(), open.look())
	same_next_roll(p, open)


## What the dice give next, or the generator itself if there is no roll to come.
static func same_next_roll(p: Player, open: Player) -> void:
	if open.g.state() == "ready_to_roll":
		p.eq("the next roll", p.roll_dice(), open.roll_dice())
		p.eq("everything after the next roll", p.look(), open.look())
	else:
		p.eq("what the generator gives next", p.rng.randi(), open.rng.randi())


# --- Packs ---


## The Ritual pack with the data of 4.2, whether or not it has the file.
static func ritual() -> Dictionary:
	var pack := Reload.ritual()
	pack["succession"] = States.DATA.duplicate(true)
	return pack


## The pack of case 66: every second prompt entry has "die" in front.
static func deadly_ritual() -> Dictionary:
	var pack := ritual()
	var number := 0
	for prompt: Dictionary in pack["prompts"]:
		for entry: Dictionary in prompt["entries"]:
			number += 1
			if number % 2 == 0:
				entry["steps"].push_front(Lines.DIE.duplicate())
	return pack


## The pack of case 61: a death, then three times a new Heir and a death.
static func five_wizards() -> Dictionary:
	var wizard := States.Shared.ritual_wizard()
	wizard["traditions"] = []
	var again := [Lines.MAKE_MAGICAL, Lines.DIE]
	return Lines.pack([[Lines.DIE], again, again, again], wizard)
