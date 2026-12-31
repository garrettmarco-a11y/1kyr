extends RefCounted
## The files of the practice pack, compared with their specs, which are read here so that
## nothing is written out a second time. Case numbers are those of
## hub/specs/practice-pack.md, section 10.

const Game := preload("res://scripts/sim/game.gd")
const Errors := preload("res://tests/test_game.gd").ScriptErrors
const Check := preload("res://tests/test_save_files.gd").Check

const PACK := "res://assets/packs/practice"
const RITUAL := "res://assets/packs/ritual"
const SPEC := "res://hub/specs/practice-pack.md"
const SUCCESSION_SPEC := "res://hub/specs/succession.md"
const FILES: Array[String] = ["pack.json", "prompts.json", "succession.json", "wizard.json"]
const LIMITS := {"FORWARD_DIE_SIDES": 10, "BACK_DIE_SIDES": 6}

var _script_errors := Errors.new()


# --- Helpers ---


## The JSON under a heading of a spec, or null.
static func _block(spec: String, heading: String) -> Variant:
	var text := FileAccess.get_file_as_string(spec)
	return JSON.parse_string(text.get_slice("\n" + heading, 1).get_slice("```json", 1) \
			.get_slice("```", 0))


static func _file(file_name: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(PACK.path_join(file_name)))


## Godot reads every number in JSON as a float; every one here is whole.
static func _with_ints(value: Variant) -> Variant:
	if value is float:
		return int(value)
	if value is Array:
		return value.map(_with_ints)
	if value is Dictionary:
		var result := {}
		for key: String in value:
			result[key] = _with_ints(value[key])
		return result
	return value


## The loaded pack, or {} with a line about the mistakes.
static func _load(c: Check) -> Dictionary:
	var loaded := PackLoader.new().load_pack(PACK)
	c.same("errors", loaded["errors"], [])
	return loaded["pack"] if loaded["pack"] != null else {}


# --- The files ---


func test_case_01_it_loads() -> String:
	var c := Check.new()
	var pack := _load(c)
	if pack.is_empty():
		return c.text()
	c.same("files", Array(DirAccess.get_files_at(PACK)), FILES)
	c.same("name", pack["name"], "Practice Game (not your real game)")
	c.same("wraps", pack["wraps"], true)
	c.same("limit", pack["prompt_limit"], 5)
	c.same("entries of each prompt", pack["prompts"].map(
			func(prompt: Dictionary) -> int: return prompt["entries"].size()), [5])
	c.same("creation", pack["creation"], null)
	c.same("there is succession data", pack["succession"] is Dictionary, true)
	return c.text()


func test_case_02_it_equals_the_spec() -> String:
	var c := Check.new()
	var pack := _load(c)
	if pack.is_empty():
		return c.text()
	var settings: Dictionary = _block(SPEC, "### 2.1")
	var prompts: Dictionary = _block(SPEC, "### 2.2")
	var wizard: Dictionary = _block(SPEC, "### 2.3")
	c.same("entries in the spec", prompts["prompts"][0]["entries"].size(), 5)
	c.same("pack.json", _file("pack.json"), settings)
	c.same("prompts.json", _file("prompts.json"), prompts)
	c.same("wizard.json", _file("wizard.json"), wizard)
	# As it is loaded, with what was left out filled in.
	prompts = _with_ints(prompts)
	prompts["prompts"][0]["entries"][2]["steps"][0]["if_none_fits"] = false
	for i in 5:
		c.same("loaded entry %d" % (i + 1), pack["prompts"][0]["entries"][i],
				prompts["prompts"][0]["entries"][i])
	for character: Dictionary in wizard["characters"]:
		character.merge({"is_heir": false})
	for resource: Dictionary in wizard["resources"]:
		resource.merge({"stationary": false})
	for field: String in wizard:
		c.same("loaded " + field, pack["wizard"][field], wizard[field])
	return c.text()


func test_case_03_the_succession_is_that_of_the_ritual_pack() -> String:
	var c := Check.new()
	var bytes := FileAccess.get_file_as_bytes(PACK.path_join("succession.json"))
	c.same("it can be read", bytes.is_empty(), false)
	c.same("the same bytes", FileAccess.get_file_as_bytes(RITUAL.path_join("succession.json")), bytes)
	return c.text()


func test_the_succession_equals_its_spec() -> String:
	var c := Check.new()
	var pack := _load(c)
	var spec: Variant = _block(SUCCESSION_SPEC, "### 4.2")
	if pack.is_empty() or not spec is Dictionary:
		return "nothing to compare; " + c.text()
	c.same("file", _file("succession.json"), spec)
	c.same("loaded", pack["succession"], _with_ints(spec))
	c.same("Skills", pack["succession"]["skills"]["ask"], [{"count": 3}])
	c.same("Encounters", pack["succession"]["encounters"].size(), 2)
	return c.text()


func test_case_04_the_texts_are_its_own() -> String:
	var c := Check.new()
	var pack := _load(c)
	if pack.is_empty():
		return c.text()
	for entry: Dictionary in pack["prompts"][0]["entries"]:
		c.same("begins: " + entry["text"].left(40), entry["text"].begins_with("This is practice:"), true)
	var texts := []
	for prompt: Dictionary in PackLoader.new().load_pack(RITUAL)["pack"]["prompts"]:
		for entry: Dictionary in prompt["entries"]:
			texts.append(entry["text"])
	c.same("Ritual texts", texts.size(), 22)
	for file_name in FILES:
		var written := FileAccess.get_file_as_string(PACK.path_join(file_name))
		c.same(file_name + " can be read", written != "", true)
		for text: String in texts:
			# The whole text holds its beginning, so this looks for both.
			c.same("%s holds \"%s\"" % [file_name, text.left(30)], written.contains(text.left(30)), false)
	return c.text()


func test_case_05_the_ready_made_wizard() -> String:
	var c := Check.new()
	var pack := _load(c)
	if pack.is_empty():
		return c.text()
	var game := Game.new(pack, RandomNumberGenerator.new(), {}, [], SavedGame.new_limits())
	var record := game.record()
	c.same("active", record["containers"].filter(
			func(item: Dictionary) -> bool: return item["state"] == "active").size(), 4)
	c.same("slots", game.limits()["MAX_ACTIVE_CONTAINERS"], 5)
	var traditions := []
	var heirs := []
	for item: Dictionary in record["traits"]:
		c.same("%s is checked" % item["id"], item.get("checked", false), false)
		if item["kind"] == "tradition":
			traditions.append([item["id"], item["lost"]])
		if item.get("is_heir", false):
			heirs.append(item["id"])
	c.same("Traditions", traditions, [["lamp_lore", false], ["fog_speech", false]])
	c.same("Heirs", heirs, ["bram"])
	c.same("wizards in the line", game.line().map(
			func(wizard: Dictionary) -> String: return wizard["name"]), [""])
	return c.text()


func test_case_06_every_roll_leads_to_the_next_entry() -> String:
	var c := Check.new()
	var pack := _load(c)
	if pack.is_empty():
		return c.text()
	var counts: Array = pack["prompts"].map(
			func(prompt: Dictionary) -> int: return prompt["entries"].size())
	var rolls := 0
	for used in 5:
		for forward_die in range(1, 11):
			for back_die in range(1, 7):
				var movement := Movement.from_data(counts, pack["wraps"], RandomNumberGenerator.new(),
						LIMITS, {"marker": 1, "used": [used]})
				var rolled := movement.roll_known(forward_die, back_die)
				c.same("%d used, d10 %d, d6 %d" % [used, forward_die, back_die],
						[rolled["prompt"], rolled["entry"]], [1, used + 1])
				rolls += 1
	c.same("rolls", rolls, 300)
	return c.text()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
