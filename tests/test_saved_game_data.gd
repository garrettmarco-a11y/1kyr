extends RefCounted
## The saved data itself: its fields, its own copies of the pack and the limits, and
## what the start screen reads from it. Case numbers are those of
## hub/specs/save-and-resume.md, section 12.

const State := preload("res://tests/test_game_state.gd")
const CreationData := preload("res://tests/test_creation_data.gd")
const Reload := preload("res://tests/test_saved_game_reload.gd")
const Filed := Reload.Filed
const Making := Reload.Making

## Makes the packs. It also notices script errors while it exists.
var _make := State.new()


# --- Changed packs and numbers: cases 74, 75, 77 and 78 ---


## A copy of the real pack in a folder of its own.
func _copied_pack() -> Reload.Files.Folder:
	var folder := Reload.Files.Folder.new()
	for file_name: String in ["pack.json", "prompts.json", "wizard.json", "creation.json"]:
		folder.write(file_name, FileAccess.get_file_as_bytes(Reload.RITUAL.path_join(file_name)))
	return folder


func _load(folder: Reload.Files.Folder) -> Dictionary:
	return PackLoader.new().load_pack(folder.path)["pack"]


## Changes one file of the copied pack. change is given its content.
func _edit(folder: Reload.Files.Folder, file_name: String, change: Callable) -> void:
	var content: Variant = JSON.parse_string(
			FileAccess.get_file_as_string(folder.path.path_join(file_name)))
	change.call(content)
	folder.write(file_name, JSON.stringify(content).to_utf8_buffer())


func test_case_74_75_a_changed_pack() -> String:
	var folder := _copied_pack()
	var p := Filed.new(_load(folder))
	var old_entry: Dictionary = p.pack["prompts"][0]["entries"][0].duplicate(true)
	p.disk.files.save(p.data())
	_edit(folder, "prompts.json", func(content: Dictionary) -> void:
		content["prompts"][0]["entries"][0] = {"text": "New text.", "steps": [{"kind": "gain_skill"}]}
		content["prompts"].resize(7))
	var new_pack := _load(folder)
	p.eq("prompts in the new pack", new_pack["prompts"].size(), 7)

	p.reload()
	p.roll(1, 1)
	p.eq("old entry", p.pack["prompts"][0]["entries"][0], old_entry)
	p.asks("choose_entry", ["until_the_ink_moves", "warding_an_empty_room"], {"step_kind": "lose_entry"})
	p.play_on()
	p.reload()
	p.eq("prompt 8", p.roll(8, 1)["roll"].get("prompt"), 8)

	# Case 75.
	var another := Filed.new(new_pack)
	another.reload()
	another.roll(1, 1)
	another.eq("new text", another.pack["prompts"][0]["entries"][0]["text"], "New text.")
	another.asks("create_trait", [], {"trait_kind": "skill"})
	return p.finish() + another.finish()


func test_case_77_changed_creation_data() -> String:
	var folder := _copied_pack()
	var m := Making.new(_load(folder))
	m.say({"name": "Ines"})
	m.disk.files.save(m.data())
	_edit(folder, "creation.json", func(content: Dictionary) -> void:
		for step: Dictionary in content["steps"]:
			if step["kind"] == "skills":
				step["ask"] = [{"count": 5}])
	var another := Making.new(_load(folder))
	another.eq("questions of a new one", another.c.questions().size(), 19)
	m.reload()
	m.eq("questions", m.c.questions().size(), 17)
	return m.finish() + another.finish()


func test_case_78_limits_of_its_own() -> String:
	var entries := []
	entries.resize(20)
	entries.fill([State.WRITE_ENCOUNTER])
	var pack: Dictionary = _make._one_prompt(entries)
	pack["prompt_limit"] = null
	pack["wizard"]["projects"] = _make._containers("project", [1, 1, 1])
	var changed := {"MAX_ACTIVE_CONTAINERS": 6, "ENTRY_TEXT_MAX_LENGTH": 600, "FORWARD_DIE_SIDES": 4}
	var expected := changed.merged(SavedGame.new_limits())
	var p := Filed.new(pack, 1, {}, [], changed)
	var highest := 0
	for turn: int in entries.size():
		p.reload()
		highest = maxi(highest, p.roll_dice()["roll"].get("forward_die", 99))
		p.reload()
		if turn == 0:
			p.refuses("a".repeat(601), "text_too_long")
			p.say("a".repeat(600))
			p.reload()
			p.say({"option": "new", "name": "A sixth"})
			p.eq("containers", p.g.record()["containers"].size(), 6)
		else:
			p.play_on()
		p.eq("limits in the data", p.data()["limits"], expected)
	p.eq("highest d10", highest, 4)
	return p.finish()


# --- The start screen: case 88 ---


func _about(what: String, data: Dictionary, expected: Dictionary) -> String:
	var before := data.duplicate(true)
	var said := SavedGame.about(data)
	var problems := ""
	if said != expected or State.Saved.not_plain(said) != "":
		problems += "%s: expected %s, got %s\n    " % [what, expected, said]
	if data != before:
		problems += "%s: the data was changed\n    " % what
	return problems


func test_case_88_what_the_start_screen_says() -> String:
	var ritual := Reload.ritual()
	var problems := ""
	var m := Making.new(ritual, 1)
	problems += _about("a new creation", m.data(), {
		"kind": "creation", "position": 1, "positions": 17, "name": "", "count": 0, "limit": null,
	})
	m = Making.new(ritual, 1, CreationData.at("character_3").c.draft())
	problems += _about("creation at question 5", m.data(), {
		"kind": "creation", "position": 5, "positions": 17, "name": "Ines Marlow", "count": 0,
		"limit": null,
	})
	m = Making.new(ritual, 1, CreationData.full_draft())
	problems += _about("the look over", m.data(), {
		"kind": "creation", "position": 0, "positions": 0, "name": "Ines Marlow", "count": 0,
		"limit": null,
	})
	m.go("character_3")
	problems += _about("back at question 5", m.data(), {
		"kind": "creation", "position": 5, "positions": 17, "name": "Ines Marlow", "count": 0,
		"limit": null,
	})
	m.go("review")

	var p := m.begin_game()
	for turn: int in 3:
		p.roll()
		p.play_on()
	p.roll()
	problems += _about("a game in progress", p.data(), {
		"kind": "game", "position": 0, "positions": 0, "name": "Ines Marlow", "count": 3, "limit": 12,
	})
	p = Filed.new(ritual)
	problems += _about("the ready-made wizard", p.data(), {
		"kind": "game", "position": 0, "positions": 0, "name": "", "count": 0, "limit": 12,
	})

	var short: Dictionary = _make._one_prompt([[], []])
	short["prompt_limit"] = 2
	p = Filed.new(short, 1, CreationData.WIZARD, CreationData.STARTING_LINES)
	for turn: int in 2:
		p.roll()
		p.play_on()
	p.ended("prompt_limit")
	problems += _about("a finished game", p.data(), {
		"kind": "finished", "position": 0, "positions": 0, "name": "Ines Marlow", "count": 2, "limit": 2,
	})

	short["prompt_limit"] = null
	p = Filed.new(short)
	p.roll()
	p.play_on()
	problems += _about("a pack without a limit", p.data(), {
		"kind": "game", "position": 0, "positions": 0, "name": "", "count": 1, "limit": null,
	})
	# The same from a file.
	p.reload()
	problems += _about("from a file", p.disk.files.look()["data"], SavedGame.about(p.data()))
	return problems + p.finish() + m.finish()


## The name is that of the last wizard of the line. The rules cannot make a second one
## yet, so the line is written by hand.
func test_case_88_the_last_wizard_of_the_line() -> String:
	var problems := ""
	for wizard: Dictionary in [{}, CreationData.WIZARD]:
		var p := Filed.new(Reload.ritual(), 1, wizard)
		var data := p.data()
		data["game"]["count"] = 7
		data["game"]["line"].append({"name": "Wren", "character_id": "wren", "death": {}})
		var expected := {"kind": "game", "position": 0, "positions": 0, "name": "Wren", "count": 7,
				"limit": 12}
		problems += _about("two wizards", data, expected)
		data["game"]["state"] = "game_over"
		problems += _about("two wizards, finished", data, expected.merged({"kind": "finished"}, true))
		problems += p.finish()
	return problems


# --- The names of the fields ---


func _section(number: String) -> String:
	return FileAccess.get_file_as_string(State.SPEC).replace("\r", "") \
			.get_slice("\n### %s " % number, 1).get_slice("\n### ", 0)


## The words in a text that stand in backticks and fit the form.
func _named(text: String, form: String) -> Array:
	var found := []
	for hit: RegExMatch in RegEx.create_from_string("`(%s)`" % form).search_all(text):
		found.append(hit.get_string(1))
	return found


func _sorted(list: Array) -> Array:
	var sorted := list.duplicate()
	sorted.sort()
	return sorted


func test_the_fields_are_those_of_the_spec() -> String:
	var c := Reload.Files.Check.new()
	var fields: Dictionary = _make._table("2.2")
	var limits := _named(_section("2.3").get_slice("\n- ", 0), "[A-Z_]+")
	for limit: String in _make._added("`limits`"):
		if not limits.has(limit):
			limits.append(limit)
	var pack_row: String = Array(_section("2.2").split("\n")).filter(
			func(line: String) -> bool: return line.begins_with("| `pack` |"))[0]
	var pack_fields := _named(pack_row.get_slice("|", 3), "[a-z_]+").filter(
			func(word: String) -> bool: return word != "null")
	for field: String in _make._added("`pack`"):
		if not pack_fields.has(field):
			pack_fields.append(field)
	c.same("fields in the spec", fields.size(), 8)
	c.same("limits in the spec", limits.size(), 15)
	var m := Making.new(Reload.ritual())
	var p := Filed.new(Reload.ritual())
	# A game that was given no limits has the same fields.
	p.g = Reload.GameScript.new(p.pack, p.rng)
	var filled := {"creation": ["draft"], "game": ["game", "wizard"]}
	for data: Dictionary in [m.data(), p.data()]:
		var phase: String = data["phase"]
		c.same(phase + ", fields", _sorted(data.keys()), _sorted(fields.keys()))
		for field: String in ["draft", "game", "wizard"]:
			c.same("%s, %s is null" % [phase, field], data[field] == null, not field in filled[phase])
		for field: String in fields:
			if data[field] != null:
				c.same("%s, type of %s" % [phase, field], typeof(data[field]),
						State.TYPE_WORDS[fields[field]])
		c.same(phase + ", limits", _sorted(data["limits"].keys()), _sorted(limits))
		c.same(phase + ", limits of a new game", data["limits"], SavedGame.new_limits())
		c.same(phase + ", pack", _sorted(data["pack"].keys()), _sorted(pack_fields))
		c.same(phase + ", random", _sorted(data["random"].keys()), ["seed", "state"])
		for part: String in data["random"]:
			c.same("%s, %s" % [phase, part], typeof(data["random"][part]), TYPE_STRING)
		c.same(phase + ", not plain", State.Saved.not_plain(data), "")
	return c.text()


func test_the_limits_of_a_new_game_are_those_of_balance() -> String:
	var c := Reload.Files.Check.new()
	var constants: Dictionary = load("res://scripts/sim/balance.gd").get_script_constant_map().duplicate()
	constants.erase("PACK_NUMBER_MAX")
	c.same("limits", SavedGame.new_limits(), constants)
	SavedGame.new_limits().clear()
	c.same("handed out as a copy", SavedGame.new_limits(), constants)
	return c.text()


# --- Copies ---


func test_changing_the_data_changes_no_game() -> String:
	var problems := ""
	for saved: State.Saved in [_make._nested(), _make._completing()] + _make._ended_games().values():
		var p := Filed.from(saved)
		var before := p.look()
		var data := p.data()
		var generator := Reload.Disk.other_generator()
		var back := SavedGame.go_on(data, generator)
		p.eq("data after going on", data, before["saved"])
		_make._spoil(data)
		p.eq("the game it was taken from", p.look(), before)
		p.eq("what came with the other", [back["pack"], back["limits"], back["screen"]],
				[before["pack"], before["limits"], before["screen"]])

		var other := Filed.new(p.pack)
		other.g = back["game"]
		other.pack = back["pack"].duplicate(true)
		other.rng = generator
		other.screen = back["screen"].duplicate(true)
		p.eq("the game made from it", other.look(), before)
		for part: String in ["pack", "limits", "screen"]:
			_make._spoil(back[part])
		p.eq("after changing what came with it", other.look(), before)
		data = p.data()
		p.play_on()
		p.eq("data taken before playing on", data, before["saved"])
		p.eq("the other game after playing on", other.look(), before)
		problems += p.finish() + other.finish()
	return problems


# --- The script ---


func test_the_script_stands_alone() -> String:
	var c := Reload.Files.Check.new()
	var text := FileAccess.get_file_as_string("res://scripts/sim/saved_game.gd")
	c.same("it was read", text.contains("class_name SavedGame"), true)
	for word: String in ["user://", "Time.", "OS.", "Engine.", "randi", "randf", "randomize",
			"extends Node", ".tscn", "PackedScene", "FileAccess", "scripts/ui"]:
		c.same(word, text.contains(word), false)
	c.same("base", SavedGame.new() is RefCounted, true)
	return c.text()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _make._script_errors.finish()
