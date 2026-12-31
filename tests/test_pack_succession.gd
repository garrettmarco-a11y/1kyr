extends RefCounted
## Loading succession.json and the step `die`. Case numbers are those of
## hub/specs/succession.md, section 13. "SP" is the test pack of test_pack_loader.gd with
## the file of section 4.2 beside it, which is read from the spec.

const PackTests := preload("res://tests/test_pack_loader.gd")
const RitualTests := preload("res://tests/test_ritual_pack.gd")
const Shared := preload("res://tests/test_game.gd")
const SPEC := "res://hub/specs/succession.md"

const FILE := "succession.json"
const DIE := {"kind": "die"}
const LAST_ENTRY := "prompt 2 > entry 1"

var _script_errors := Shared.ScriptErrors.new()
var _packs := PackTests.new()


# --- Helpers, for other tests too ---


## The Ritual data of section 4.2, as a parser gives it: with floats.
static func written() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(SPEC).replace("\r", "") \
			.get_slice("\n### 4.2 ", 1).get_slice("\n```json\n", 1).get_slice("\n```", 0))


## The same as a loaded pack holds it.
static func loaded() -> Dictionary:
	var data := written()
	for group: Dictionary in data["skills"]["ask"]:
		group["count"] = int(group["count"])
	return data


func _sp() -> Dictionary:
	var files: Dictionary = _packs._tp()
	files[FILE] = written()
	return files


## Gives the last prompt entry of the pack these steps.
func _with_steps(files: Dictionary, steps: Array) -> Dictionary:
	files["prompts.json"]["prompts"][1]["entries"][0]["steps"] = steps
	return files


## Loads the pack and compares its field `succession`.
func _loads_as(files: Dictionary, expected: Variant) -> String:
	var problem: String = _packs._fails(files)
	if problem != "":
		return problem
	return _packs._all([[_packs._get_in(_packs._load(files), ["pack", "succession"]), expected]])


# --- Good packs ---


func test_case_99_the_file_of_4_2() -> String:
	var expected := loaded()
	var problem := _loads_as(_sp(), expected)
	if problem != "":
		return problem
	var pack: Dictionary = _packs._load(_sp())["pack"]
	# Written out once, so that a spec that was misread is noticed.
	return _packs._all([
		[pack["succession"]["skills"]["ask"], [{"count": 3}]],
		[typeof(pack["succession"]["skills"]["ask"][0]["count"]), TYPE_INT],
		[pack["succession"]["encounters"].size(), 2],
		[pack["succession"]["experiment"], {"text": "Create a new Experiment."}],
		[SaveCheckForms.fits(pack["succession"], "succession data"), true],
	])


func test_case_100_no_file() -> String:
	return _loads_as(_packs._tp(), null)


func test_case_105_the_ritual_pack_has_the_file() -> String:
	var result := PackLoader.new().load_pack("res://assets/packs/ritual")
	return _packs._all([[result["errors"], []],
			[_packs._get_in(result, ["pack", "succession"]), loaded()]])


func test_case_101_only_the_required_fields() -> String:
	var files := _sp()
	files[FILE] = {
		"skills": {"ask": [{"count": 1}]}, "encounters": [{"text": "About a bell."}], "experiment": {},
	}
	return _loads_as(files, {
		"text": "", "skills": {"text": "", "ask": [{"count": 1}]},
		"encounters": [{"text": "About a bell."}], "experiment": {"text": ""},
	})


func test_texts_are_trimmed_and_groups_kept_in_order() -> String:
	var files := _sp()
	files[FILE] = {
		"text": "  Somebody\ntakes over. ",
		"skills": {"text": "   ", "ask": [
			{"count": 1000, "type": "magical"}, {"count": 1.0}, {"type": "mundane", "count": 2}]},
		"encounters": [{"text": "\tOne. "}, {"text": "Two."}, {"text": "Three."}],
		"experiment": {"text": " Try it.\n"},
	}
	return _loads_as(files, {
		"text": "Somebody\ntakes over.",
		"skills": {"text": "", "ask": [
			{"count": 1000, "type": "magical"}, {"count": 1}, {"count": 2, "type": "mundane"}]},
		"encounters": [{"text": "One."}, {"text": "Two."}, {"text": "Three."}],
		"experiment": {"text": "Try it."},
	})


# --- The step ---


func test_case_102_die_wherever_a_step_may_stand() -> String:
	var steps := [
		DIE,
		{"kind": "choice", "pick": 1, "options": [[DIE], [{"kind": "gain_skill"}, DIE]]},
		{"kind": "optional", "steps": [DIE]},
		{"kind": "condition", "when": "project_completed", "steps": [{"kind": "optional", "steps": [DIE]}]},
		DIE,
	]
	var expected := steps.duplicate(true)
	expected[1]["pick"] = 1
	for files: Dictionary in [_sp(), _packs._tp()]:
		_with_steps(files, steps)
		var problem: String = _packs._fails(files)
		if problem == "":
			problem = _packs._all([
					[_packs._get_in(_packs._load(files)["pack"], PackTests.LAST_STEPS), expected]])
		if problem != "":
			return "%s: %s" % [files.keys(), problem]
	return ""


func test_case_103_die_with_another_field() -> String:
	var more := {"kind": "die", "type": "magical"}
	var problem: String = _packs._fails(_with_steps(_sp(), [more]),
			[["prompts.json", "unknown_field", LAST_ENTRY + " > step 1 > type"]], ["type", "kind"])
	if problem != "":
		return problem
	return _packs._fails(_with_steps(_sp(), [{"kind": "optional", "steps": [DIE, more]}]),
			[["prompts.json", "unknown_field", LAST_ENTRY + " > step 1 > step 2 > type"]])


# --- Case 104: the rows of the table in 4.3, in its order ---


func test_case_104_the_file_cannot_be_read() -> String:
	# A folder in its place is there and cannot be read, on every system.
	var folder: String = _packs._write(_packs._tp())
	var in_the_way := folder.path_join(FILE)
	DirAccess.make_dir_absolute(in_the_way)
	var result: Dictionary = _packs._load_folder(folder)
	DirAccess.remove_absolute(in_the_way)
	_packs._remove(folder)
	return _packs._compare(result, [[FILE, "missing_file", ""]], ["/" + FILE])


func test_case_104_no_json_or_no_object() -> String:
	for row: Array in [["{\n\"text\": [\n}", "bad_json", "line 3"], ["", "bad_json", "line 1"],
			["[]", "bad_type", ""], ["null", "bad_type", ""]]:
		var files := _sp()
		files[FILE] = row[0]
		var problem: String = _packs._fails(files, [[FILE, row[1], row[2]]])
		if problem != "":
			return "%s: %s" % [row, problem]
	return ""


func _set_in(path: Array, value: Variant) -> Callable:
	return func(data: Dictionary) -> void:
		var holder: Variant = data
		for part: Variant in path.slice(0, -1):
			holder = holder[part]
		holder[path[-1]] = value


func _erase_in(path: Array) -> Callable:
	return func(data: Dictionary) -> void:
		var holder: Variant = data
		for part: Variant in path.slice(0, -1):
			holder = holder[part]
		holder.erase(path[-1])


## Each row is [change to the file of 4.2, code, place, what the message names]. The
## change must give exactly that one error.
func _each_change(rows: Array) -> String:
	for i in rows.size():
		var row: Array = rows[i]
		var files := _sp()
		row[0].call(files[FILE])
		var problem: String = _packs._fails(files, [[FILE, row[1], row[2]]],
				row[3] if row.size() > 3 else [])
		if problem != "":
			return "row %d: %s" % [i + 1, problem]
	return ""


func test_case_104_missing_fields_and_empty_lists() -> String:
	return _each_change([
		[_erase_in(["skills"]), "missing_field", "skills", ["skills"]],
		[_erase_in(["encounters"]), "missing_field", "encounters", ["encounters"]],
		[_erase_in(["experiment"]), "missing_field", "experiment", ["experiment"]],
		[_erase_in(["skills", "ask"]), "missing_field", "skills > ask"],
		[_erase_in(["encounters", 1, "text"]), "missing_field", "encounter 2 > text"],
		[_set_in(["skills", "ask"], [{"count": 1}, {"type": "magical"}]), "missing_field", "skills > ask 2 > count"],
		[_set_in(["skills", "ask"], []), "empty_list", "skills > ask"],
		[_set_in(["encounters"], []), "empty_list", "encounters"],
	])


func test_case_104_values() -> String:
	var count := ["skills", "ask", 0, "count"]
	var type := ["skills", "ask", 0, "type"]
	return _each_change([
		[_set_in(count, 0), "bad_value", "skills > ask 1 > count", ["0 ", "1000"]],
		[_set_in(count, -1), "bad_value", "skills > ask 1 > count", ["-1"]],
		[_set_in(count, 1.5), "bad_value", "skills > ask 1 > count", ["1.5"]],
		[_set_in(count, 1001), "bad_value", "skills > ask 1 > count", ["1001"]],
		[_set_in(count, "3"), "bad_type", "skills > ask 1 > count", ["whole number"]],
		[_set_in(count, true), "bad_type", "skills > ask 1 > count"],
		[_set_in(count, null), "bad_type", "skills > ask 1 > count"],
		[_set_in(type, "magic"), "bad_value", "skills > ask 1 > type", ["magic", "mundane", "magical"]],
		[_set_in(type, "Magical"), "bad_value", "skills > ask 1 > type"],
		[_set_in(["encounters", 0, "text"], ""), "bad_value", "encounter 1 > text"],
		[_set_in(["encounters", 1, "text"], " \n\t"), "bad_value", "encounter 2 > text"],
	])


func test_case_104_wrong_types_and_unknown_fields() -> String:
	return _each_change([
		[_set_in(["text"], 1), "bad_type", "text"],
		[_set_in(["text"], null), "bad_type", "text"],
		[_set_in(["skills"], []), "bad_type", "skills"],
		[_set_in(["skills", "text"], 1), "bad_type", "skills > text"],
		[_set_in(["skills", "ask"], {"count": 3}), "bad_type", "skills > ask"],
		[_set_in(["skills", "ask"], [3]), "bad_type", "skills > ask 1"],
		[_set_in(["skills", "ask", 0, "type"], null), "bad_type", "skills > ask 1 > type"],
		[_set_in(["encounters"], {}), "bad_type", "encounters"],
		[_set_in(["encounters", 1], "About a bell."), "bad_type", "encounter 2"],
		[_set_in(["encounters", 0, "text"], null), "bad_type", "encounter 1 > text"],
		[_set_in(["experiment"], "Try it."), "bad_type", "experiment"],
		[_set_in(["experiment", "text"], []), "bad_type", "experiment > text"],
		[_set_in(["title"], "Bells"), "unknown_field", "title", ["title", "encounters"]],
		[_set_in(["skills", "count"], 3), "unknown_field", "skills > count", ["ask, text"]],
		[_set_in(["skills", "ask", 0, "is_heir"], true), "unknown_field", "skills > ask 1 > is_heir", ["count, type"]],
		[_set_in(["encounters", 0, "count"], 1), "unknown_field", "encounter 1 > count"],
		[_set_in(["experiment", "count"], 1), "unknown_field", "experiment > count"],
	])


func test_every_error_in_order_and_after_the_other_files() -> String:
	var files := _sp()
	files["creation.json"] = "[]"
	files["wizard.json"]["skills"][0]["id"] = "ada"
	files[FILE] = {
		"zeta": 1, "experiment": {"text": 1}, "encounters": [{}, {"text": ""}],
		"skills": {"ask": [{"count": 0, "type": "magic"}], "text": 2}, "text": 3,
	}
	var problem: String = _packs._fails(files, [
		["wizard.json", "duplicate_id", "skill 1 > id"],
		["creation.json", "bad_type", ""],
		[FILE, "unknown_field", "zeta"],
		[FILE, "bad_type", "text"],
		[FILE, "bad_value", "skills > ask 1 > count"],
		[FILE, "bad_value", "skills > ask 1 > type"],
		[FILE, "bad_type", "skills > text"],
		[FILE, "missing_field", "encounter 1 > text"],
		[FILE, "bad_value", "encounter 2 > text"],
		[FILE, "bad_type", "experiment > text"],
	])
	if problem != "":
		return problem
	files = _sp()
	files[FILE] = {}
	return _packs._fails(files, [[FILE, "missing_field", "skills"],
			[FILE, "missing_field", "encounters"], [FILE, "missing_field", "experiment"]])


# --- The scripts ---


func test_case_106_no_text_of_4_2_in_the_scripts() -> String:
	var data := written()
	var texts := [data["text"], data["skills"]["text"], data["experiment"]["text"]]
	for encounter: Dictionary in data["encounters"]:
		texts.append(encounter["text"])
	var scripts: Array = RitualTests.new()._scripts_in("res://scripts")
	if texts.size() != 5 or not scripts.has("res://scripts/sim/pack_loader.gd"):
		return "looked for %d texts in %d scripts" % [texts.size(), scripts.size()]
	for path: String in scripts:
		var source := FileAccess.get_file_as_string(path)
		for text: String in texts:
			if source.contains(text.left(30)):
				return "%s holds \"%s\"" % [path, text.left(30)]
	return ""


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
