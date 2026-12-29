extends RefCounted
## The pack loader, on a small made-up pack ("TP") and on broken copies of it.
## Case numbers are those of hub/specs/prompt-pack-format.md, section 11.

const P1E1 := "prompt 1 > entry 1"
const ABSENT := "<absent>"
const LAST_STEPS := ["prompts", 1, "entries", 0, "steps"]

const TP_SETTINGS := '{"name": "Test Pack", "wraps": true, "prompt_limit": 2}'
const TP_PROMPTS := """{
  "prompts": [
    {
      "number": 1,
      "entries": [
        {
          "text": "A bell rings under the floor. Who else hears it?",
          "steps": [
            {"kind": "check_skill", "type": "magical"},
            {"kind": "choice", "pick": 1, "options": [[{"kind": "gain_skill"}], [{"kind": "lose_resource"}]]},
            {"kind": "optional", "steps": [{"kind": "move_entry", "entry_kind": "experiment", "from": ["archived"]}]}
          ]
        }
      ]
    },
    {"number": 2, "entries": [{"text": "The bell stops.", "steps": []}]}
  ]
}"""
const TP_WIZARD := """{
  "concept": "a bell ringer",
  "characters": [
    {"id": "ada", "name": "Ada", "type": "mundane", "disposition": "neutral"},
    {"id": "bo", "name": "Bo", "type": "magical", "disposition": "friendly", "is_heir": true}
  ],
  "skills": [{"id": "count_the_hours", "name": "Count the Hours", "type": "mundane"}],
  "resources": [{"id": "rope", "name": "A Long Rope", "type": "mundane"}],
  "traditions": [{"id": "bell_lore", "name": "Bell Lore", "linked_id": "rope"}],
  "relationships": [{"id": "choir", "name": "The Choir", "entries": [{"id": "sang_late", "text": "We sing late; nobody asks why."}]}],
  "projects": [{"id": "tuning", "name": "Tune the Bell", "entries": [{"id": "first_note", "text": "I strike it once; the dogs lie down."}]}]
}"""

## Every example of sections 5.2, 6.1, 6.2 and 6.3.
const EXAMPLE_STEPS: Array[String] = [
	'{"kind": "check_skill", "type": "magical"}',
	'{"kind": "uncheck", "traits": ["skill", "tradition"], "type": "magical"}',
	'{"kind": "gain_skill", "type": "magical"}',
	'{"kind": "lose_skill"}',
	'{"kind": "gain_resource", "type": "magical"}',
	'{"kind": "lose_resource", "stationary": true}',
	'{"kind": "gain_tradition"}',
	'{"kind": "lose_tradition"}',
	'{"kind": "create_character", "type": "magical", "disposition": "hostile", "if_none_fits": true}',
	'{"kind": "kill_character", "type": "mundane", "disposition": "friendly"}',
	'{"kind": "create_entry", "entry_kind": "encounter"}',
	'{"kind": "lose_entry", "entry_kind": "experiment"}',
	'{"kind": "move_entry", "entry_kind": "experiment", "from": ["active", "archived"], "up_to": 2}',
	'{"kind": "regain_entry", "entry_kind": "experiment"}',
	'{"kind": "lose_container", "container_kind": "relationship"}',
	'{"kind": "choice", "pick": 2, "options": [[{"kind": "check_skill"}], [{"kind": "lose_resource"}]]}',
	'{"kind": "optional", "steps": [{"kind": "regain_entry", "entry_kind": "experiment"}]}',
	'{"kind": "condition", "when": "project_completed", "steps": [{"kind": "gain_tradition"}]}',
]


# --- Good packs ---

func test_case_05_test_pack_loads() -> String:
	var tp := _tp()
	var pack: Variant = _load(tp)["pack"]
	if pack == null:
		return _fails(tp)
	# The whole pack: the files, with ints for floats and the defaults filled in.
	var expected: Dictionary = tp["pack.json"]
	expected.merge(tp["prompts.json"])
	expected["wizard"] = tp["wizard.json"]
	expected["prompt_limit"] = 2
	expected["prompts"][0]["number"] = 1
	expected["prompts"][1]["number"] = 2
	_entry(expected["prompts"])["steps"][1]["pick"] = 1
	expected["wizard"]["characters"][0].merge({"description": "", "is_heir": false})
	expected["wizard"]["characters"][1].merge({"description": ""})
	expected["wizard"]["resources"][0].merge({"stationary": false})
	return _all([
		[_get_in(pack, ["wizard", "characters", 0, "is_heir"]), false],
		[_get_in(pack, ["wizard", "characters", 0, "description"]), ""],
		[_get_in(pack, ["wizard", "resources", 0, "stationary"]), false],
		[_get_in(pack, ["prompts", 0, "entries", 0, "steps", 2, "steps", 0, "up_to"]), ABSENT],
		[pack, expected],
	])


func test_case_06_prompt_limit_values() -> String:
	var tp := _tp()
	tp["pack.json"] = TP_SETTINGS.replace("2}", "2.0}")
	var whole: Dictionary = _load(tp)
	tp["pack.json"] = TP_SETTINGS.replace("2}", "null}")
	var none: Dictionary = _load(tp)
	if whole["pack"] == null or none["pack"] == null:
		return "did not load: %s %s" % [whole["errors"], none["errors"]]
	return _all([
		[_get_in(whole, ["pack", "prompt_limit"]), 2],
		[_get_in(none, ["pack", "prompt_limit"]), null],
	])


func test_case_07_every_example_step_loads() -> String:
	for text in EXAMPLE_STEPS:
		var tp := _tp()
		var step: Dictionary = JSON.parse_string(text)
		tp["prompts.json"]["prompts"][1]["entries"][0]["steps"] = [step]
		var pack: Variant = _load(tp)["pack"]
		if pack == null:
			return "%s: %s" % [text, _fails(tp)]
		for field: String in ["pick", "up_to"]:
			if step.has(field):
				step[field] = int(step[field])
		var problem := _all([[_get_in(pack, LAST_STEPS), [step]]])
		if problem != "":
			return "%s: %s" % [text, problem]
	return ""


func test_case_08_text_is_trimmed() -> String:
	var tp := _tp()
	tp["prompts.json"]["prompts"][1]["entries"][0]["text"] = "  The bell stops.  "
	var pack: Variant = _load(tp)["pack"]
	if pack == null:
		return _fails(tp)
	return _all([[_get_in(pack, ["prompts", 1, "entries", 0, "text"]), "The bell stops."]])


func test_case_09_pick_may_exceed_the_options() -> String:
	var tp := _tp()
	_step(tp, 1)["pick"] = 3
	return _fails(tp)


func test_case_10_other_files_are_ignored() -> String:
	var tp := _tp()
	tp["notes.txt"] = "Remember to rewrite the bell."
	return _fails(tp)


func test_only_if_none_fits_is_filled_in_on_steps() -> String:
	var tp := _tp()
	tp["prompts.json"]["prompts"][1]["entries"][0]["steps"] = [
		{"kind": "create_character"}, {"kind": "lose_resource"}]
	var pack: Variant = _load(tp)["pack"]
	if pack == null:
		return _fails(tp)
	return _all([[_get_in(pack, LAST_STEPS),
			[{"kind": "create_character", "if_none_fits": false}, {"kind": "lose_resource"}]]])


func test_steps_nest_deeply() -> String:
	var step := {"kind": "gain_skill"}
	for i in 60:
		step = {"kind": "choice", "pick": 1, "options": [[step], [{"kind": "lose_skill"}]]}
	return _fails(_with_first_step(step))


func test_a_second_load_starts_clean() -> String:
	var loader := PackLoader.new()
	var tp := _tp()
	var good := _write(tp)
	var first := _load_folder(good, loader)
	var broken := _load_folder("user://no_such_pack", loader)
	var again := _load_folder(good, loader)
	_remove(good)
	if first["pack"] == null:
		return _fails(tp)
	return _all([
		[first["errors"], []], [broken["errors"].size(), 3], [again["errors"], []],
		[again["pack"], first["pack"]],
	])


# --- Files ---

func test_case_12_missing_wizard_file() -> String:
	var tp := _tp()
	tp.erase("wizard.json")
	return _fails(tp, [["wizard.json", "missing_file", ""]], ["/wizard.json"])


func test_case_13_missing_folder() -> String:
	return _compare(_load_folder("user://no_such_pack"), [
		["pack.json", "missing_file", ""],
		["prompts.json", "missing_file", ""],
		["wizard.json", "missing_file", ""],
	], ["user://no_such_pack/pack.json"])


func test_case_14_bad_json() -> String:
	var tp := _tp()
	tp["prompts.json"] = "{\n\"prompts\": [\n}"
	return _fails(tp, [["prompts.json", "bad_json", "line 3"]])


func test_empty_file_is_bad_json() -> String:
	var tp := _tp()
	tp["pack.json"] = ""
	return _fails(tp, [["pack.json", "bad_json", "line 1"]])


func test_utf8_is_kept_and_anything_else_refused() -> String:
	var tp := _tp()
	tp["pack.json"] = TP_SETTINGS.replace("Test Pack", "Café — 魔")
	var pack: Variant = _load(tp)["pack"]
	var kept := _all([[_get_in(pack, ["name"]), "Café — 魔"]])
	if kept != "":
		return "UTF-8 text was not kept: " + kept
	tp["pack.json"] = PackedByteArray([0xEF, 0xBB, 0xBF]) + TP_SETTINGS.to_utf8_buffer()
	var problem := _fails(tp)
	if problem != "":
		return "with a byte order mark: " + problem
	# The P of "Pack" becomes an e with an accent as Latin-1 writes it.
	var latin := TP_SETTINGS.replace("{", "{\n").to_utf8_buffer()
	latin[latin.find("P".unicode_at(0))] = 0xE9
	tp["pack.json"] = latin
	return _fails(tp, [["pack.json", "bad_json", "line 2"]], ["UTF-8"])


func test_case_15_top_is_not_an_object() -> String:
	var tp := _tp()
	tp["pack.json"] = "[]"
	return _fails(tp, [["pack.json", "bad_type", ""]])


# --- Missing and unknown fields, unknown kinds ---

func test_case_16_wraps_missing() -> String:
	var tp := _tp()
	tp["pack.json"].erase("wraps")
	return _fails(tp, [["pack.json", "missing_field", "wraps"]], ["wraps"])


func test_case_17_text_missing() -> String:
	var tp := _tp()
	tp["prompts.json"]["prompts"][1]["entries"][0].erase("text")
	return _fails(tp, [["prompts.json", "missing_field", "prompt 2 > entry 1 > text"]], ["text"])


func test_case_18_kind_missing() -> String:
	var tp := _tp()
	_step(tp, 0).erase("kind")
	return _fails(tp, [["prompts.json", "missing_field", P1E1 + " > step 1 > kind"]])


func test_case_19_pick_missing() -> String:
	var tp := _tp()
	_step(tp, 1).erase("pick")
	return _fails(tp, [["prompts.json", "missing_field", P1E1 + " > step 2 > pick"]])


func test_case_20_from_missing() -> String:
	var tp := _tp()
	_step(tp, 2)["steps"][0].erase("from")
	return _fails(tp, [["prompts.json", "missing_field", P1E1 + " > step 3 > step 1 > from"]])


func test_case_21_disposition_missing() -> String:
	var tp := _tp()
	tp["wizard.json"]["characters"][0].erase("disposition")
	return _fails(tp, [["wizard.json", "missing_field", "character 1 > disposition"]])


func test_case_22_unknown_kind() -> String:
	var tp := _tp()
	_step(tp, 0)["kind"] = "chek_skill"
	return _fails(tp, [["prompts.json", "unknown_step_kind", P1E1 + " > step 1 > kind"]],
			["chek_skill"])


func test_case_23_unknown_kind_in_an_option() -> String:
	var tp := _tp()
	_step(tp, 1)["options"][1][0]["kind"] = "burn_resource"
	return _fails(tp, [["prompts.json", "unknown_step_kind",
			P1E1 + " > step 2 > option 2 > step 1 > kind"]], ["burn_resource"])


func test_case_27_field_of_another_kind() -> String:
	return _fails(_with_first_step({"kind": "check_skill", "disposition": "friendly"}),
			[["prompts.json", "unknown_field", P1E1 + " > step 1 > disposition"]], ["type"])


func test_case_28_misspelt_field() -> String:
	return _fails(_with_first_step({"kind": "check_skill", "tpye": "magical"}),
			[["prompts.json", "unknown_field", P1E1 + " > step 1 > tpye"]], ["tpye", "kind, type"])


func test_unknown_fields_everywhere_else() -> String:
	var tp := _tp()
	tp["pack.json"]["slots"] = 6
	tp["prompts.json"]["note"] = ""
	tp["prompts.json"]["prompts"][0]["title"] = ""
	tp["prompts.json"]["prompts"][0]["entries"][0]["id"] = ""
	var wizard: Dictionary = tp["wizard.json"]
	wizard["name"] = "Zed"
	wizard["characters"][0]["checked"] = false
	wizard["skills"][0]["stationary"] = true
	wizard["traditions"][0]["type"] = "magical"
	wizard["projects"][0]["kind"] = "project"
	wizard["projects"][0]["entries"][0]["kind"] = "experiment"
	return _fails(tp, [
		["pack.json", "unknown_field", "slots"],
		["prompts.json", "unknown_field", "note"],
		["prompts.json", "unknown_field", "prompt 1 > title"],
		["prompts.json", "unknown_field", "prompt 1 > entry 1 > id"],
		["wizard.json", "unknown_field", "name"],
		["wizard.json", "unknown_field", "character 1 > checked"],
		["wizard.json", "unknown_field", "skill 1 > stationary"],
		["wizard.json", "unknown_field", "tradition 1 > type"],
		["wizard.json", "unknown_field", "project 1 > kind"],
		["wizard.json", "unknown_field", "project 1 > entry 1 > kind"],
	])


# --- Values in prompts.json ---

func test_case_24_type_not_allowed() -> String:
	for value: String in ["magic", "Magical"]:
		var problem := _fails(_with_first_step({"kind": "check_skill", "type": value}),
				[["prompts.json", "bad_value", P1E1 + " > step 1 > type"]],
				[value, "mundane", "magical"])
		if problem != "":
			return problem
	return ""


func test_case_25_disposition_not_allowed() -> String:
	return _fails(_with_first_step({"kind": "kill_character", "disposition": "angry"}),
			[["prompts.json", "bad_value", P1E1 + " > step 1 > disposition"]], ["angry", "hostile"])


func test_case_26_stationary_false() -> String:
	return _fails(_with_first_step({"kind": "lose_resource", "stationary": false}),
			[["prompts.json", "bad_value", P1E1 + " > step 1 > stationary"]], ["false", "true"])


func test_case_29_unknown_condition() -> String:
	return _fails(_with_first_step(
			{"kind": "condition", "when": "it_rains", "steps": [{"kind": "gain_skill"}]}),
			[["prompts.json", "bad_value", P1E1 + " > step 1 > when"]], ["it_rains"])


func test_case_30_traits_not_allowed_or_twice() -> String:
	for traits: Array in [["resource"], ["skill", "skill"]]:
		var problem := _fails(_with_first_step({"kind": "uncheck", "traits": traits}),
				[["prompts.json", "bad_value", P1E1 + " > step 1 > traits"]], [traits[0]])
		if problem != "":
			return problem
	return ""


func test_case_31_traits_empty() -> String:
	return _fails(_with_first_step({"kind": "uncheck", "traits": []}),
			[["prompts.json", "empty_list", P1E1 + " > step 1 > traits"]])


func test_case_32_entries_empty() -> String:
	var tp := _tp()
	tp["prompts.json"]["prompts"][1]["entries"] = []
	return _fails(tp, [["prompts.json", "empty_list", "prompt 2 > entries"]])


func test_case_33_prompts_empty() -> String:
	var tp := _tp()
	tp["prompts.json"]["prompts"] = []
	return _fails(tp, [["prompts.json", "empty_list", "prompts"]])


func test_case_34_option_empty() -> String:
	var tp := _tp()
	_step(tp, 1)["options"][1] = []
	return _fails(tp, [["prompts.json", "empty_list", P1E1 + " > step 2 > option 2"]])


func test_case_35_one_option() -> String:
	var tp := _tp()
	_step(tp, 1)["options"].pop_back()
	return _fails(tp, [["prompts.json", "bad_value", P1E1 + " > step 2 > options"]])


func test_other_empty_lists() -> String:
	var steps := [
		[{"kind": "choice", "pick": 1, "options": []}, "options"],
		[{"kind": "optional", "steps": []}, "steps"],
		[{"kind": "condition", "when": "project_completed", "steps": []}, "steps"],
		[{"kind": "move_entry", "entry_kind": "encounter", "from": []}, "from"],
	]
	for item: Array in steps:
		var problem := _fails(_with_first_step(item[0]),
				[["prompts.json", "empty_list", P1E1 + " > step 1 > " + item[1]]])
		if problem != "":
			return problem
	return ""


func test_case_36_number_repeated() -> String:
	var tp := _tp()
	tp["prompts.json"]["prompts"][1]["number"] = 1
	return _fails(tp, [["prompts.json", "duplicate_id", "prompt 2 > number"]],
			["1", "prompt 1 > number"])


func test_case_37_number_skipped() -> String:
	var tp := _tp()
	tp["prompts.json"]["prompts"][1]["number"] = 3
	return _fails(tp, [["prompts.json", "bad_value", "prompt 2 > number"]], ["3", "2"])


func test_case_38_pick_out_of_range() -> String:
	for pick: Array in [[1.5, "1.5"], [0, "0 "], [1001, "1001"], [-1, "-1"]]:
		var tp := _tp()
		_step(tp, 1)["pick"] = pick[0]
		var problem := _fails(tp, [["prompts.json", "bad_value", P1E1 + " > step 2 > pick"]],
				[pick[1], "1000"])
		if problem != "":
			return problem
	var most := _tp()
	_step(most, 1)["pick"] = 1000
	return _fails(most)


func test_case_39_pick_of_the_wrong_type() -> String:
	for pick: Variant in ["1", true, null]:
		var tp := _tp()
		_step(tp, 1)["pick"] = pick
		var problem := _fails(tp, [["prompts.json", "bad_type", P1E1 + " > step 2 > pick"]],
				["whole number"])
		if problem != "":
			return problem
	return ""


func test_case_40_text_of_spaces() -> String:
	var tp := _tp()
	tp["prompts.json"]["prompts"][1]["entries"][0]["text"] = "   "
	return _fails(tp, [["prompts.json", "bad_value", "prompt 2 > entry 1 > text"]])


func test_wrong_types_are_not_looked_into() -> String:
	var tp := _tp()
	tp["pack.json"] = {"name": 1, "wraps": "yes", "prompt_limit": "2"}
	tp["prompts.json"]["prompts"][1] = "two"
	_entry(tp["prompts.json"]["prompts"])["steps"] = [
		"check_skill",
		{"kind": 3, "tpye": "magical"},
		{"kind": "choice", "pick": 1, "options": ["gain_skill", [{"kind": "gain_skill"}]]},
		{"kind": "uncheck", "traits": "skill"},
		{"kind": "create_character", "if_none_fits": "yes", "type": null},
	]
	tp["wizard.json"]["characters"] = {}
	tp["wizard.json"]["skills"] = ["count"]
	return _fails(tp, [
		["pack.json", "bad_type", "name"],
		["pack.json", "bad_type", "wraps"],
		["pack.json", "bad_type", "prompt_limit"],
		["prompts.json", "bad_type", P1E1 + " > step 1"],
		["prompts.json", "bad_type", P1E1 + " > step 2 > kind"],
		["prompts.json", "bad_type", P1E1 + " > step 3 > option 1"],
		["prompts.json", "bad_type", P1E1 + " > step 4 > traits"],
		["prompts.json", "bad_type", P1E1 + " > step 5 > type"],
		["prompts.json", "bad_type", P1E1 + " > step 5 > if_none_fits"],
		["prompts.json", "bad_type", "prompt 2"],
		["wizard.json", "bad_type", "characters"],
		["wizard.json", "bad_type", "skill 1"],
	])


# --- The wizard ---

func test_case_41_id_repeated() -> String:
	var tp := _tp()
	tp["wizard.json"]["skills"][0]["id"] = "ada"
	return _fails(tp, [["wizard.json", "duplicate_id", "skill 1 > id"]], ["ada", "character 1 > id"])


func test_case_42_entry_id_repeated() -> String:
	var tp := _tp()
	tp["wizard.json"]["projects"][0]["entries"][0]["id"] = "sang_late"
	return _fails(tp, [["wizard.json", "duplicate_id", "project 1 > entry 1 > id"]],
			["sang_late", "relationship 1 > entry 1 > id"])


func test_case_43_id_not_allowed() -> String:
	for id: String in ["Count Hours", "none", "new", "yes", "no", "experiment", "encounter",
			"", "1st", "_a", "a-b", "a\n"]:
		var tp := _tp()
		tp["wizard.json"]["skills"][0]["id"] = id
		var problem := _fails(tp, [["wizard.json", "bad_value", "skill 1 > id"]],
				[JSON.stringify(id)])
		if problem != "":
			return problem
	return ""


func test_case_44_link_to_nothing_allowed() -> String:
	for id: String in ["bell", "choir", "bell_lore"]:
		var tp := _tp()
		tp["wizard.json"]["traditions"][0]["linked_id"] = id
		var problem := _fails(tp, [["wizard.json", "bad_value", "tradition 1 > linked_id"]], [id])
		if problem != "":
			return problem
	return ""


func test_links_wait_for_well_formed_ids() -> String:
	var tp := _tp()
	tp["wizard.json"]["resources"][0]["id"] = "Rope"
	var problem := _fails(tp, [["wizard.json", "bad_value", "resource 1 > id"]])
	if problem != "":
		return problem
	tp = _tp()
	tp["wizard.json"].erase("resources")
	problem = _fails(tp, [["wizard.json", "missing_field", "resources"]])
	if problem != "":
		return problem
	# Checked last, after the Projects.
	tp = _tp()
	tp["wizard.json"]["traditions"][0]["linked_id"] = "bell"
	tp["wizard.json"]["projects"][0]["name"] = ""
	return _fails(tp, [["wizard.json", "bad_value", "project 1 > name"],
			["wizard.json", "bad_value", "tradition 1 > linked_id"]])


func test_link_left_out_is_empty() -> String:
	var tp := _tp()
	tp["wizard.json"]["traditions"][0].erase("linked_id")
	var pack: Variant = _load(tp)["pack"]
	if pack == null:
		return _fails(tp)
	return _all([[_get_in(pack, ["wizard", "traditions", 0, "linked_id"]), ""]])


func test_case_45_mundane_heir() -> String:
	var tp := _tp()
	tp["wizard.json"]["characters"][0]["is_heir"] = true
	tp["wizard.json"]["characters"][1]["is_heir"] = false
	return _fails(tp, [["wizard.json", "bad_value", "character 1 > is_heir"]], ["Magical"])


func test_case_46_two_heirs() -> String:
	var tp := _tp()
	tp["wizard.json"]["characters"][0]["type"] = "magical"
	tp["wizard.json"]["characters"][0]["is_heir"] = true
	return _fails(tp, [["wizard.json", "bad_value", "character 2 > is_heir"]], ["one"])


func test_case_47_lengths() -> String:
	var limits := [
		["skills", "name", Balance.TRAIT_NAME_MAX_LENGTH, "skill 1 > name"],
		["projects", "name", Balance.CONTAINER_NAME_MAX_LENGTH, "project 1 > name"],
		["projects", "text", Balance.ENTRY_TEXT_MAX_LENGTH, "project 1 > entry 1 > text"],
	]
	for item: Array in limits:
		for extra: int in [0, 1]:
			var tp := _tp()
			var holder: Dictionary = tp["wizard.json"][item[0]][0]
			if item[1] == "text":
				holder = holder["entries"][0]
			holder[item[1]] = " " + "a".repeat(item[2] + extra) + " "
			var expected := [["wizard.json", "bad_value", item[3]]] if extra == 1 else []
			var problem := _fails(tp, expected, [str(item[2])] if extra == 1 else [])
			if problem != "":
				return "%s with %d letters: %s" % [item[3], item[2] + extra, problem]
	return ""


func test_case_48_too_many_entries() -> String:
	var tp := _tp()
	var wizard: Dictionary = tp["wizard.json"]
	for list: String in ["relationships", "projects"]:
		for i in 2:
			wizard[list][0]["entries"].append({"id": "%s_%d" % [list, i], "text": "More."})
	# Three are allowed in the Relationship, but would complete the Project.
	return _fails(tp, [["wizard.json", "bad_value", "project 1 > entry 3"]], ["3", "2"])


func test_case_49_too_many_containers() -> String:
	var tp := _tp()
	for i in 3:
		tp["wizard.json"]["projects"].append({"id": "p_%d" % i, "name": "More", "entries": []})
	var problem := _fails(tp)
	if problem != "":
		return "with five containers: " + problem
	tp["wizard.json"]["projects"].append({"id": "p_3", "name": "More", "entries": []})
	return _fails(tp, [["wizard.json", "bad_value", "project 5"]], ["6", "5"])


# --- Several mistakes, and how they read ---

func test_case_50_one_mistake_in_each_file() -> String:
	var tp := _tp()
	tp["pack.json"].erase("wraps")
	_step(tp, 0)["kind"] = "chek_skill"
	tp["wizard.json"]["skills"][0]["id"] = "ada"
	return _fails(tp, [
		["pack.json", "missing_field", "wraps"],
		["prompts.json", "unknown_step_kind", P1E1 + " > step 1 > kind"],
		["wizard.json", "duplicate_id", "skill 1 > id"],
	])


func test_order_inside_an_object() -> String:
	return _fails(_with_first_step(
			{"zeta": 1, "up_to": 0, "alpha": 1, "entry_kind": "both", "kind": "move_entry"}), [
		["prompts.json", "missing_field", P1E1 + " > step 1 > from"],
		["prompts.json", "unknown_field", P1E1 + " > step 1 > zeta"],
		["prompts.json", "unknown_field", P1E1 + " > step 1 > alpha"],
		["prompts.json", "bad_value", P1E1 + " > step 1 > entry_kind"],
		["prompts.json", "bad_value", P1E1 + " > step 1 > up_to"],
	])


func test_case_51_error_as_a_person_sees_it() -> String:
	var tp := _with_first_step({"kind": "check_skill", "type": "magic"})
	var in_place := _load(tp)
	var problem := _compare(in_place, [["prompts.json", "bad_value", P1E1 + " > step 1 > type"]])
	if problem != "":
		return problem
	var line := PackLoader.describe_error(in_place["errors"][0])
	tp = _tp()
	tp["pack.json"] = "[]"
	var at_top := _load(tp)
	problem = _compare(at_top, [["pack.json", "bad_type", ""]])
	if problem != "":
		return problem
	var no_place := PackLoader.describe_error(at_top["errors"][0])
	return _all([
		[line, "prompts.json: prompt 1 > entry 1 > step 1 > type: "
				+ "\"magic\" is not allowed; use \"mundane\" or \"magical\"."],
		[no_place, "pack.json: the file must hold one object."],
	])


# --- The limits ---

func test_balance_holds_every_constant() -> String:
	var expected := {
		"TRAIT_NAME_MIN_LENGTH": 1, "TRAIT_NAME_MAX_LENGTH": 80,
		"MAX_ACTIVE_CONTAINERS": 5, "MAX_ENTRIES_PER_CONTAINER": 3,
		"MAX_ARCHIVE_ENTRIES": 4, "COMPLETION_UNCHECKS": 1,
		"CONTAINER_NAME_MIN_LENGTH": 1, "CONTAINER_NAME_MAX_LENGTH": 80,
		"ENTRY_TEXT_MIN_LENGTH": 1, "ENTRY_TEXT_MAX_LENGTH": 500,
		"FORWARD_DIE_SIDES": 10, "BACK_DIE_SIDES": 6,
		"PACK_NUMBER_MAX": 1000,
	}
	var script: Script = load("res://scripts/sim/balance.gd")
	return _all([[script.get_script_constant_map(), expected]])


# --- Helpers ---

## The test pack: file name to content. Text and bytes are written as they are.
func _tp() -> Dictionary:
	return {
		"pack.json": JSON.parse_string(TP_SETTINGS),
		"prompts.json": JSON.parse_string(TP_PROMPTS),
		"wizard.json": JSON.parse_string(TP_WIZARD),
	}


func _entry(prompts: Array) -> Dictionary:
	return prompts[0]["entries"][0]


func _step(tp: Dictionary, index: int) -> Dictionary:
	return _entry(tp["prompts.json"]["prompts"])["steps"][index]


func _with_first_step(step: Dictionary) -> Dictionary:
	var tp := _tp()
	_entry(tp["prompts.json"]["prompts"])["steps"][0] = step
	return tp


## The process id keeps test runs that share user:// apart.
func _write(files: Dictionary) -> String:
	var folder := "user://test_pack_loader_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	for file_name: String in files:
		var content: Variant = files[file_name]
		var file := FileAccess.open(folder.path_join(file_name), FileAccess.WRITE)
		if content is PackedByteArray:
			file.store_buffer(content)
		else:
			file.store_string(content if content is String
					else JSON.stringify(content, "  ", false))
		file.close()
	return folder


func _remove(folder: String) -> void:
	for file_name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file_name))
	DirAccess.remove_absolute(folder)


func _load(files: Dictionary) -> Dictionary:
	var folder := _write(files)
	var result := _load_folder(folder)
	_remove(folder)
	return result


## Always holds "pack" and "errors", even if the loader stops on a script error.
func _load_folder(folder: String, loader := PackLoader.new()) -> Dictionary:
	var result: Dictionary = loader.load_pack(folder)
	if result.has_all(["pack", "errors"]):
		return result
	return {"pack": null, "errors": [{"file": "", "place": "", "code": "no_result",
			"message": "the loader returned %s" % result}]}


## What is at the end of the path, or ABSENT. A plain ["field"] that is not there
## would stop the test with a script error, and the runner counts that as a pass.
func _get_in(value: Variant, path: Array) -> Variant:
	for key: Variant in path:
		if value is Dictionary and value.has(key):
			value = value[key]
		elif value is Array and key is int and key < value.size():
			value = value[key]
		else:
			return ABSENT
	return value


## Loads the files and expects exactly these errors, each [file, code, place].
## `named` lists what the first message must name. No errors means a good pack.
func _fails(files: Dictionary, expected: Array = [], named: Array = []) -> String:
	return _compare(_load(files), expected, named)


func _compare(result: Dictionary, expected: Array, named: Array = []) -> String:
	var found := []
	for error: Dictionary in result["errors"]:
		if not error.has_all(["file", "place", "code", "message"]):
			return "an error lacks a part: %s" % error
		found.append([error["file"], error["code"], error["place"]])
		if error["message"] == "":
			return "an error has no message: %s" % error
	if found != expected:
		return "expected %s, got %s" % [expected, result["errors"]]
	if (result["pack"] == null) == expected.is_empty():
		return "a pack must come back exactly when there are no errors"
	for part: String in named:
		if not result["errors"][0]["message"].contains(part):
			return "the message does not name %s: %s" % [part, result["errors"][0]["message"]]
	return ""


## Each pair is [found, expected]; types must match too.
func _all(pairs: Array) -> String:
	for i in pairs.size():
		var found: Variant = pairs[i][0]
		var expected: Variant = pairs[i][1]
		if typeof(found) != typeof(expected) or found != expected:
			return "check %d: expected %s, got %s" % [i + 1, expected, found]
	return ""
