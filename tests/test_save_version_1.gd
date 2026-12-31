extends RefCounted
## Saves of version 1, opened by the game that writes version 2: cases 91 to 94 and 96
## of hub/specs/succession.md, section 13, and the table of 9.2. The files, and how each
## game was reached, are in version_1_saves.gd.

const Saves := preload("res://tests/version_1_saves.gd")
const Files := preload("res://tests/test_save_files.gd")
const Reload := preload("res://tests/test_saved_game_reload.gd")
const Shared := preload("res://tests/test_game.gd")
const State := preload("res://tests/test_game_state.gd")

## What a pack has now and had not in version 1.
const NEW_IN_PACK := {"succession": null}
const NEW_WIZARD := {"name": "", "character_id": "", "death": {}}
const DAMAGED := {"result": "damaged", "data": null}

var _script_errors := Shared.ScriptErrors.new()


func _version(bytes: PackedByteArray) -> String:
	return bytes.slice(0, bytes.find(0x0A)).get_string_from_ascii().get_slice(" ", 1)


## A folder that holds this file as its saved game.
func _disk(name: String) -> Reload.Disk:
	var disk := Reload.Disk.new()
	disk.folder.write("game.sav", Saves.bytes_of(name))
	disk.files = SaveFiles.new(disk.folder.path, SaveCheck.fits)
	return disk


## "Continue" on that folder: what go_on() returns, with "generator" added.
func _continued(c: Files.Check, name: String, disk: Reload.Disk) -> Dictionary:
	var before := disk.folder.files()
	var looked := disk.files.look()
	c.same(name + ", look", looked["result"], "ready")
	if looked["result"] != "ready":
		return {}
	c.same(name + ", continue", disk.files.continue_game(looked["sha256"])["error"], "")
	var generator := Reload.Disk.other_generator()
	var back := SavedGame.go_on(looked["data"], generator)
	c.same(name + ", go on", back["error"], "")
	c.same(name + ", the file after opening", disk.folder.files(), before)
	back["generator"] = generator
	return back


## The game of the file, in the same form as one that was never closed.
func _opened(c: Files.Check, name: String) -> Reload.Filed:
	var disk := _disk(name)
	var back := _continued(c, name, disk)
	if back.is_empty():
		return null
	var p := Reload.Filed.new(back["pack"], 1, back["game"].wizard())
	p.g = back["game"]
	p.rng = back["generator"]
	p.limits = back["limits"]
	p.screen = back["screen"]
	p.disk = disk
	return p


## Plays both to the end with the same answers. The first saves every action.
func _play_both(c: Files.Check, name: String, p: Reload.Filed, open: Reload.Filed) -> void:
	var actions := 0
	while open.g.state() != "game_over" and p.problems.is_empty() and actions < 100:
		var what := "%s, action %d" % [name, actions]
		if open.g.state() == "ready_to_roll":
			p.eq(what, p.roll_dice(), open.roll_dice())
		else:
			var value: Variant = Shared.Play.legal_answer(open.g.request(),
					func(_size: int) -> int: return 0)
			p.eq(what, p.say(value), open.say(value))
		c.same(what + ", saved", p.disk.files.save(p.data()), {"error": ""})
		c.same(what + ", files", p.disk.folder.files().keys(), ["game.sav"])
		c.same(what + ", version", _version(p.disk.folder.files()["game.sav"]), "2")
		p.reload()
		p.eq("everything after " + what, p.look(), open.look())
		actions += 1
	p.eq(name + " is over", p.g.state(), "game_over")
	c.same(name + ", played on", actions > 0, true)
	c.same(name, p.finish() + open.finish(), "")


func test_the_files_are_those_of_version_1() -> String:
	var c := Files.Check.new()
	var found := Array(DirAccess.get_files_at(Saves.FOLDER)).filter(
			func(file_name: String) -> bool: return file_name.ends_with(".sav"))
	var expected := Saves.names().map(func(name: String) -> String: return name + ".sav")
	expected.sort()
	found.sort()
	c.same("files", found, expected)
	for name: String in Saves.names():
		# The checksum in it says that every byte survived the checkout.
		c.same(name + " is whole", SaveFilesFormat.is_whole(Saves.bytes_of(name)), true)
		c.same(name + ", version", _version(Saves.bytes_of(name)), "1")
	return c.text()


# --- Cases 91 and 92 ---


func _case_91(names: Array) -> String:
	var c := Files.Check.new()
	for name: String in names:
		var p := _opened(c, name)
		if p == null:
			continue
		var open := Saves.created(NEW_IN_PACK) if name == Saves.CREATED \
				else Saves.played(name, NEW_IN_PACK)
		if name.begins_with("request_"):
			c.same(name, p.g.request()["kind"], name.trim_prefix("request_"))
		p.eq("everything in " + name, p.look(), open.look())
		p.eq("the line in " + name, p.g.line(),
				[NEW_WIZARD.merged({"name": p.wizard.get("name", "")}, true)])
		_play_both(c, name, p, open)
	return c.text()


func test_case_91_at_each_request() -> String:
	var names := Saves.names().filter(
			func(name: String) -> bool: return name.begins_with("request_"))
	return _case_91(names) if names.size() == 14 else "%d requests" % names.size()


func test_case_91_between_two_actions() -> String:
	return _case_91(["before_the_first_roll", "between_two_prompts", Saves.CREATED])


func test_case_91_in_creation() -> String:
	var c := Files.Check.new()
	for name: String in Saves.CREATIONS:
		var disk := _disk(name)
		var back := _continued(c, name, disk)
		if back.is_empty():
			continue
		var m := Reload.Making.new(back["pack"], 1)
		m.c = back["creation"]
		m.limits = back["limits"]
		m.rng = back["generator"]
		m.screen = back["screen"]
		m.disk = disk
		var open := Saves.making(Saves.CREATIONS[name], NEW_IN_PACK)
		m.eq("everything in " + name, m.look(), open.look())
		for value: Dictionary in Saves.ANSWERS.slice(Saves.CREATIONS[name]):
			m.eq("result of %s" % value, m.say(value), open.say(value))
			m.reload()
			c.same(name + ", version", _version(disk.folder.files()["game.sav"]), "2")
			m.eq("everything after %s" % value, m.look(), open.look())
		var p := m.begin_game()
		var never_closed := open.begin_game()
		p.eq("the line", p.g.line(), [NEW_WIZARD.merged({"name": "Ottilie Vance"}, true)])
		_play_both(c, name, p, never_closed)
	return c.text()


func test_case_92_an_unpaid_cost_with_wren_living() -> String:
	var c := Files.Check.new()
	var name := "before_an_unpaid_cost"
	var p := _opened(c, name)
	if p == null:
		return c.text()
	_play_both(c, name, p, Saves.played(name, NEW_IN_PACK))
	p.ended("unpaid_cost")
	p.has("wren", "alive", true)
	p.has("wren", "is_heir", true)
	p.has("wren", "became_wizard", false)
	p.eq("the line", p.g.line(), [NEW_WIZARD.merged({"death": {
		"reason": "unpaid_cost",
		"cause": {"reason": "unpaid_cost", "step_kind": "check_skill", "filters": {}},
		"prompt": 1, "entry": 1, "turn": 1,
	}}, true)])
	p.eq("no succession", p.g.to_data()["succession"], {})
	return c.text() + p.finish()


# --- Case 93 ---


func test_case_93_finished_games() -> String:
	var c := Files.Check.new()
	var costs := [{"kind": "check_skill"}, {"kind": "lose_resource"}]
	var deaths := {
		"unpaid_cost": {
			"reason": "unpaid_cost",
			"cause": {"reason": "unpaid_cost", "step_kind": "lose_resource", "filters": {}},
			"prompt": 1, "entry": 2, "turn": 2,
		},
		"unpaid_cost_in_a_choice": {
			"reason": "unpaid_cost",
			"cause": {"reason": "unpaid_cost", "step_kind": "choice", "filters": {}, "costs": costs},
			"prompt": 1, "entry": 1, "turn": 1,
		},
	}
	for reason: String in ["unpaid_cost", "unpaid_cost_in_a_choice", "last_relationship_lost",
			"prompt_limit", "no_entries_left"]:
		var name := "ended_" + reason
		var p := _opened(c, name)
		if p == null:
			continue
		p.ended(reason.trim_suffix("_in_a_choice"))
		p.eq("everything in " + name, p.look(), Saves.played(name, NEW_IN_PACK).look())
		p.eq("death in " + name, p.g.summary()["line"],
				[NEW_WIZARD.merged({"death": deaths.get(reason, {})}, true)])
		p.refused("rolling", p.g.roll, "game_over")
		p.refused("answering", p.g.answer.bind("none"), "game_over")
		c.same(name + " stays version 1", p.disk.folder.files(), {"game.sav": Saves.bytes_of(name)})
		c.same(name, p.finish(), "")
	return c.text()


# --- Case 94 ---


func test_case_94_version_3() -> String:
	var c := Files.Check.new()
	for name: String in ["between_two_prompts", "creation_look_over"]:
		var disk := _disk(name)
		var body := JSON.stringify(disk.files.look()["data"])
		disk.folder.write("game.sav", Files.with_header(body, "2"))
		c.same("the same as version 2", disk.files.look()["result"], "ready")
		disk.folder.write("game.sav", Files.with_header(body, "3"))
		var before := disk.folder.files()
		var looked := disk.files.look()
		c.same(name, [looked["result"], looked["data"]], ["wrong_version", null])
		c.same(name + ", files", disk.folder.files(), before)
	return c.text()


# --- Case 96, and the table of 9.2 ---


## The data in a file, as it stands there.
func _data(name: String) -> Dictionary:
	var bytes := Saves.bytes_of(name)
	return State.Saved.through_json(
			JSON.parse_string(bytes.slice(bytes.find(0x0A) + 1).get_string_from_utf8()))


func _judged(data: Dictionary, version: String = "1") -> Dictionary:
	return SaveFilesFormat.check_bytes(Files.with_header(JSON.stringify(data), version), SaveCheck.fits)


## Each change on its own to the data of this file, under a right header of version 1.
func _damaged(c: Files.Check, name: String, changes: Dictionary) -> void:
	c.same(name, _judged(_data(name))["result"], "ready")
	for what: String in changes:
		var data := _data(name)
		changes[what].call(data)
		c.same("%s: %s changes something" % [name, what], data != _data(name), true)
		c.same("%s: %s" % [name, what], _judged(data), DAMAGED)


func _set_in(path: String, value: Variant) -> Callable:
	return func(data: Dictionary) -> void:
		var parts := path.split("/")
		var holder: Variant = data
		for part: String in parts.slice(0, -1):
			holder = holder[part.to_int() if holder is Array else part]
		holder[parts[-1].to_int() if holder is Array else parts[-1]] = value


func test_case_96_a_new_field_is_there_already() -> String:
	var c := Files.Check.new()
	_damaged(c, "between_two_prompts", {
		"pack.succession": _set_in("pack/succession", null),
		"MIN_LINE_SLOTS": _set_in("limits/MIN_LINE_SLOTS", 2),
		"line": _set_in("game/line", [NEW_WIZARD]),
		"succession": _set_in("game/succession", {}),
		"wizard in a history line": _set_in("game/history/0/wizard", 1),
		"became_wizard": func(d: Dictionary) -> void:
			d["game"]["traits"]["list"][-1]["became_wizard"] = false,
		"became_wizard on a Skill": func(d: Dictionary) -> void:
			d["game"]["traits"]["list"][0]["became_wizard"] = false,
		"slots": _set_in("game/containers/slots", 5),
		"margin_ignored": _set_in("game/visit/margin_ignored", 0),
	})
	_damaged(c, "creation_at_question_5", {
		"pack.succession": _set_in("pack/succession", null),
		"MIN_LINE_SLOTS": _set_in("limits/MIN_LINE_SLOTS", 2),
	})
	return c.text()


func test_case_96_what_the_new_fields_need_is_not_there() -> String:
	var c := Files.Check.new()
	var changes := {}
	for path: String in ["pack", "limits", "game", "wizard", "phase", "limits/MAX_ACTIVE_CONTAINERS",
			"game/ending", "game/visit", "game/history", "game/history/0", "game/containers",
			"game/traits", "game/traits/list", "game/traits/list/0", "game/traits/list/0/kind",
			"wizard/name", "game/ending/reason"]:
		for value: Variant in [null, "x", 1, [], [1], {"x": 1}]:
			# What is right for these two in some game.
			if not (value is String and path in ["wizard/name", "phase"]) \
					and not (value is int and path == "limits/MAX_ACTIVE_CONTAINERS") \
					and not (value is Array and value.is_empty() and path == "game/history"):
				changes["%s = %s" % [path, value]] = _set_in(path, value)
		var parts := path.split("/")
		if path != "wizard/name" and path != "game/ending/reason" and not parts[-1].is_valid_int():
			changes[path + " left out"] = func(d: Dictionary) -> void:
				var holder: Variant = d
				for part: String in parts.slice(0, -1):
					holder = holder[part.to_int() if holder is Array else part]
				holder.erase(parts[-1])
	# A list without traits fits as far as the forms go.
	changes.erase("game/traits/list = []")
	_damaged(c, "between_two_prompts", changes)
	changes = {}
	for field: String in ["reason", "cause", "prompt", "entry", "count"]:
		changes[field + " left out"] = func(d: Dictionary) -> void: d["game"]["ending"].erase(field)
		changes[field + " of another type"] = _set_in("game/ending/" + field, [])
	_damaged(c, "ended_unpaid_cost", changes)
	_damaged(c, "creation_look_over", {
		"no limits": func(d: Dictionary) -> void: d.erase("limits"),
		"no pack": func(d: Dictionary) -> void: d.erase("pack"),
	})
	return c.text()


## The table of 9.2, written out.
func test_what_each_new_field_gets() -> String:
	var c := Files.Check.new()
	var given := _data(Saves.CREATED)
	given["limits"]["MAX_ACTIVE_CONTAINERS"] = 6
	var before := given.duplicate(true)
	var expected := given.duplicate(true)
	expected["pack"]["succession"] = null
	expected["limits"]["MIN_LINE_SLOTS"] = 2
	expected["game"]["line"] = [NEW_WIZARD.merged({"name": "Ottilie Vance"}, true)]
	expected["game"]["succession"] = {}
	for line: Dictionary in expected["game"]["history"]:
		line["wizard"] = 1
	for item: Dictionary in expected["game"]["traits"]["list"]:
		if item["kind"] == "character":
			item["became_wizard"] = false
	expected["game"]["containers"]["slots"] = 6
	expected["game"]["visit"]["margin_ignored"] = 0
	c.same("history lines", expected["game"]["history"].size(), 3)
	c.same("upgraded", SaveUpgrade.to_version_2(given), expected)
	c.same("what was given", given, before)
	c.same("through a file", _judged(given), {"result": "ready", "data": expected})

	given = _data("creation_look_over")
	expected = given.duplicate(true)
	expected["pack"]["succession"] = null
	expected["limits"]["MIN_LINE_SLOTS"] = 2
	c.same("creation", SaveUpgrade.to_version_2(given), expected)
	# Without the upgrade it is no version 2, and version 2 is not upgraded.
	c.same("version 1 data called version 2", _judged(given, "2"), DAMAGED)
	c.same("version 2 data called version 1", _judged(expected), DAMAGED)
	return c.text()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
