extends RefCounted
## The Stage 1 pack, compared with its spec. The expected texts, steps and wizard
## are read from the spec itself, so they are not written out a third time here.
## Case numbers are those of hub/specs/prompt-pack-format.md, section 11.

const PACK := "res://assets/packs/ritual"
const SPEC := "res://hub/specs/prompt-pack-format.md"
const FILES: Array[String] = ["pack.json", "prompts.json", "wizard.json"]


func test_case_01_settings_and_size() -> String:
	var result: Dictionary = PackLoader.new().load_pack(PACK)
	if result["pack"] == null:
		return "errors: %s" % [result["errors"]]
	var pack: Dictionary = result["pack"]
	var sizes := []
	for prompt: Dictionary in pack["prompts"]:
		sizes.append(prompt["entries"].size())
	return _same([pack["name"], pack["wraps"], pack["prompt_limit"], sizes, result["errors"]],
			["Thousand Year Ritual", true, 12, [3, 1, 3, 3, 3, 3, 3, 3], []])


func test_case_02_texts_and_steps_equal_the_table() -> String:
	var rows := _spec_rows()
	if rows.size() != 22:
		return "expected 22 rows in the spec, found %d" % rows.size()
	var found := {}
	for prompt: Dictionary in _pack()["prompts"]:
		for i: int in prompt["entries"].size():
			found["%d%s" % [prompt["number"], "abc"[i]]] = prompt["entries"][i]
	if found.keys() != rows.keys():
		return "expected entries %s, got %s" % [rows.keys(), found.keys()]
	for row: String in rows:
		var problem := _same(found[row], rows[row])
		if problem != "":
			return "%s: %s" % [row, problem]
	if not found["8c"]["text"].contains("paramour"):
		return "8c does not hold \"paramour\""
	var misspelt := RegEx.create_from_string("(?i)\\bparamor\\b")
	if misspelt.search(FileAccess.get_file_as_string(PACK + "/prompts.json")) != null:
		return "\"paramor\" is in the pack"
	return ""


func test_case_03_wizard_equals_the_spec() -> String:
	var spec := FileAccess.get_file_as_string(SPEC)
	var block := spec.get_slice("### 7.3", 1).get_slice("```json", 1).get_slice("```", 0)
	var expected: Variant = JSON.parse_string(block)
	if not expected is Dictionary:
		return "no wizard found in the spec"
	for character: Dictionary in expected["characters"]:
		character.merge({"description": "", "is_heir": false})
	for resource: Dictionary in expected["resources"]:
		resource.merge({"stationary": false})
	var wizard: Dictionary = _pack()["wizard"]
	var problem := _same(wizard, expected)
	if problem != "":
		return problem
	var sizes := []
	for list: String in ["characters", "skills", "resources", "traditions", "relationships",
			"projects"]:
		sizes.append(wizard[list].size())
	for container: Dictionary in wizard["relationships"] + wizard["projects"]:
		sizes.append(container["entries"].size())
	var heirs := []
	for character: Dictionary in wizard["characters"]:
		if character["is_heir"]:
			heirs.append(character["id"])
	var stationary := []
	for resource: Dictionary in wizard["resources"]:
		if resource["stationary"]:
			stationary.append(resource["id"])
	return _same([sizes, heirs, stationary, wizard["traditions"][0]["linked_id"]],
			[[3, 3, 4, 1, 2, 2, 1, 1, 1, 1], ["wren"], ["rented_apartment"], "grimoire"])


## The loading part of cases 52 and 53. The roll comes with the turn engine.
func test_case_52_and_53_a_changed_prompt_needs_no_script() -> String:
	var prompts: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string(PACK + "/prompts.json"))
	prompts["prompts"][1]["entries"][0] = {
		"text": "A letter arrives. Who sent it?",
		"steps": [{"kind": "gain_skill", "type": "mundane"}],
	}
	var changed := _load_with_prompts(prompts)
	if changed["pack"] == null:
		return "errors: %s" % [changed["errors"]]
	var problem := _same(changed["pack"]["prompts"][1]["entries"][0], {
		"text": "A letter arrives. Who sent it?",
		"steps": [{"kind": "gain_skill", "type": "mundane"}],
	})
	if problem != "":
		return "case 52: " + problem
	problem = _same(_pack()["prompts"][1]["entries"][0], _spec_rows()["2a"])
	return "" if problem == "" else "case 53: " + problem


func test_case_54_a_ninth_prompt() -> String:
	var prompts: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string(PACK + "/prompts.json"))
	prompts["prompts"].append(
			{"number": 9, "entries": [{"text": "A ninth bell.", "steps": []}]})
	var result := _load_with_prompts(prompts)
	if result["pack"] == null:
		return "errors: %s" % [result["errors"]]
	return _same([result["pack"]["prompts"].size(), result["pack"]["prompts"][8]["number"]], [9, 9])


func test_case_55_no_prompt_text_in_scripts() -> String:
	var scripts := _scripts_in("res://scripts")
	if not scripts.has("res://scripts/sim/pack_loader.gd"):
		return "the search did not reach the loader"
	var openings := []
	for prompt: Dictionary in _pack()["prompts"]:
		for entry: Dictionary in prompt["entries"]:
			openings.append(entry["text"].left(30))
	if openings.size() != 22:
		return "expected 22 texts, got %d" % openings.size()
	for path: String in scripts:
		var source := FileAccess.get_file_as_string(path)
		for opening: String in openings:
			if source.contains(opening):
				return "%s holds \"%s\"" % [path, opening]
	return ""


# --- Helpers ---

func _pack() -> Dictionary:
	return PackLoader.new().load_pack(PACK)["pack"]


## Section 8 of the spec: "1a" to the entry as it should be loaded.
func _spec_rows() -> Dictionary:
	var row_form := RegEx.create_from_string("^\\| (\\d[abc]) \\| (.*?) \\| (.*) \\|$")
	var step_form := RegEx.create_from_string("^\\d+\\. `(.*)`$")
	var rows := {}
	for line in FileAccess.get_file_as_string(SPEC).split("\n"):
		var row := row_form.search(line)
		if row == null:
			continue
		var steps := []
		for part in row.get_string(3).split("<br>"):
			var step: Dictionary = JSON.parse_string(step_form.search(part).get_string(1))
			if step["kind"] == "create_character":
				step.merge({"if_none_fits": false})
			steps.append(_with_ints(step))
		rows[row.get_string(1)] = {"text": row.get_string(2), "steps": steps}
	return rows


## Godot parses every number in JSON as a float; every one in the spec is whole.
func _with_ints(value: Variant) -> Variant:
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


## Loads a copy of the pack under user:// that has these prompts instead.
func _load_with_prompts(prompts: Dictionary) -> Dictionary:
	var folder := "user://test_ritual_pack_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	for file_name in FILES:
		var text := FileAccess.get_file_as_string(PACK.path_join(file_name))
		if file_name == "prompts.json":
			text = JSON.stringify(prompts, "  ", false)
		var file := FileAccess.open(folder.path_join(file_name), FileAccess.WRITE)
		file.store_string(text)
		file.close()
	var result: Dictionary = PackLoader.new().load_pack(folder)
	for file_name in FILES:
		DirAccess.remove_absolute(folder.path_join(file_name))
	DirAccess.remove_absolute(folder)
	return result


func _scripts_in(folder: String) -> Array:
	var found := []
	for file_name in DirAccess.get_files_at(folder):
		if file_name.ends_with(".gd"):
			found.append(folder.path_join(file_name))
	for child in DirAccess.get_directories_at(folder):
		found.append_array(_scripts_in(folder.path_join(child)))
	return found


## Compares values with their types: 2 and 2.0 are different here.
func _same(found: Variant, expected: Variant) -> String:
	if typeof(found) == typeof(expected) and var_to_str(_sorted(found)) == var_to_str(_sorted(expected)):
		return ""
	return "expected %s, got %s" % [expected, found]


## The order of the fields in an object does not matter; the order in a list does.
func _sorted(value: Variant) -> Variant:
	if value is Array:
		return value.map(_sorted)
	if value is Dictionary:
		var keys: Array = value.keys()
		keys.sort()
		var result := {}
		for key: String in keys:
			result[key] = _sorted(value[key])
		return result
	return value
