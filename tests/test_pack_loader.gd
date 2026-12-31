extends RefCounted
## The pack loader, on a small made-up pack ("TP") and on broken copies of it.
## Case numbers are those of hub/specs/prompt-pack-format.md, section 11. Those of
## hub/specs/wizard-creation.md, section 13, are written "creation_case".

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

## Not part of TP, because the file is optional: _tp_with_creation() adds it.
const TP_CREATION := """{
  "steps": [
    {"kind": "name"},
    {"kind": "concept", "text": "Who rings the bell?"},
    {"kind": "characters", "ask": [{"count": 2, "type": "mundane"}, {"count": 1, "type": "magical", "is_heir": true}]},
    {"kind": "skills", "text": "What can they do?", "ask": [{"count": 3}]},
    {"kind": "resources", "ask": [{"count": 1, "type": "magical"}, {"count": 2}]},
    {"kind": "tradition", "linked_kinds": ["skill", "character"]},
    {"kind": "entries", "ask": [{"count": 1, "entry_kind": "encounter"}, {"count": 3}]}
  ]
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
	'{"kind": "die"}',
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
	expected["creation"] = null
	expected["succession"] = null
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


# --- The questions of wizard creation ---

func test_creation_loads_with_defaults_and_ints() -> String:
	var tp := _tp_with_creation()
	var pack: Variant = _load(tp)["pack"]
	if pack == null:
		return _fails(tp)
	return _all([[_get_in(pack, ["creation"]), {"steps": [
		{"kind": "name", "text": ""},
		{"kind": "concept", "text": "Who rings the bell?"},
		{"kind": "characters", "text": "", "ask": [
			{"count": 2, "type": "mundane"}, {"count": 1, "type": "magical", "is_heir": true}]},
		{"kind": "skills", "text": "What can they do?", "ask": [{"count": 3}]},
		{"kind": "resources", "text": "", "ask": [{"count": 1, "type": "magical"}, {"count": 2}]},
		{"kind": "tradition", "text": "", "linked_text": "", "linked_kinds": ["skill", "character"]},
		{"kind": "entries", "text": "", "ask": [{"count": 1, "entry_kind": "encounter"}, {"count": 3}]},
	]}]])


func test_creation_text_is_trimmed() -> String:
	var tp := _tp_with_creation()
	_creation_step(tp, 2)["text"] = " \n\tWho rings?\n\nAnd  why?\n "
	_creation_step(tp, 6)["text"] = "  Write.  "
	_creation_step(tp, 6)["linked_text"] = "\tAnd its trait. "
	_creation_step(tp, 7)["text"] = "   "
	var pack: Variant = _load(tp)["pack"]
	if pack == null:
		return _fails(tp)
	return _all([
		[_get_in(pack, ["creation", "steps", 0, "text"]), ""],
		[_get_in(pack, ["creation", "steps", 1, "text"]), "Who rings?\n\nAnd  why?"],
		[_get_in(pack, ["creation", "steps", 5, "text"]), "Write."],
		[_get_in(pack, ["creation", "steps", 5, "linked_text"]), "And its trait."],
		[_get_in(pack, ["creation", "steps", 6, "text"]), ""],
	])


## Every row of the table in 3.3, in its order. Rows 3 to 10 are case 67, and the
## first two are the faults of cases 63 and 64.
func test_creation_case_67_a_pack_that_cannot_work() -> String:
	var heir := {"count": 1, "type": "magical", "is_heir": true}
	var experiments := [{"count": 1, "entry_kind": "experiment"}, {"count": 2, "entry_kind": "experiment"}]
	return _each_change([
		# Row 1: more starting entries than slots.
		[_set_ask.bind(7, [{"count": 5}, {"count": 1}, {"count": 1}]), "bad_value", "step 7 > ask 2 > count", ["6", "5"]],
		[_set_ask.bind(7, [{"count": 6}]), "bad_value", "step 7 > ask 1 > count", ["6", "5"]],
		# Row 2: no Relationship possible.
		[_set_ask.bind(7, experiments), "bad_value", "step 7 > ask", ["experiment", "encounter"]],
		# Row 3: a needed step is missing.
		[_remove_step.bind(1), "bad_value", "steps", ["name"]],
		[_remove_step.bind(2), "bad_value", "steps", ["concept"]],
		[_remove_step.bind(7), "bad_value", "steps", ["entries"]],
		# Row 4: a kind for the second time.
		[_repeat_step.bind(4, 5), "bad_value", "step 5 > kind", ["skills", "step 4"]],
		[_repeat_step.bind(3, 7), "bad_value", "step 7 > kind", ["characters", "step 3"]],
		[_repeat_step.bind(7, 8), "bad_value", "step 8 > kind", ["entries", "step 7"]],
		# Row 5: entries is not the last step.
		[_move_step.bind(7, 3), "bad_value", "step 3 > kind", ["entries", "last"]],
		# Row 6: an unknown kind. It could be the missing one, so that is not said.
		[_set_field.bind(4, "kind", "skill"), "unknown_step_kind", "step 4 > kind", ["\"skill\"", "skills"]],
		[_set_field.bind(2, "kind", "Concept"), "unknown_step_kind", "step 2 > kind", ["Concept"]],
		[_set_field.bind(1, "kind", ""), "unknown_step_kind", "step 1 > kind"],
		# Row 7: an Heir who is not Magical, not one, or not the only one.
		[_set_ask.bind(3, [{"count": 1, "type": "mundane", "is_heir": true}]), "bad_value", "step 3 > ask 1 > is_heir", ["magical"]],
		[_set_ask.bind(3, [{"count": 1, "is_heir": true}]), "bad_value", "step 3 > ask 1 > is_heir", ["magical"]],
		[_set_ask.bind(3, [{"count": 2, "type": "magical", "is_heir": true}]), "bad_value", "step 3 > ask 1 > is_heir", ["count of 1"]],
		[_set_ask.bind(3, [heir, {"count": 1}, heir]), "bad_value", "step 3 > ask 3 > is_heir", ["one"]],
		# Row 8: is_heir is false.
		[_set_ask.bind(3, [{"count": 1, "type": "magical", "is_heir": false}]), "bad_value", "step 3 > ask 1 > is_heir", ["false", "true"]],
		[_set_ask.bind(3, [{"count": 2, "is_heir": false}]), "bad_value", "step 3 > ask 1 > is_heir", ["false"]],
		# Row 9: empty lists.
		[_set_steps.bind([]), "empty_list", "steps"],
		[_set_ask.bind(4, []), "empty_list", "step 4 > ask"],
		[_set_ask.bind(7, []), "empty_list", "step 7 > ask"],
		[_set_field.bind(6, "linked_kinds", []), "empty_list", "step 6 > linked_kinds"],
		# Row 10: linked_kinds.
		[_set_field.bind(6, "linked_kinds", ["skill", "tradition"]), "bad_value", "step 6 > linked_kinds", ["tradition", "character"]],
		[_set_field.bind(6, "linked_kinds", ["skill", "skill"]), "bad_value", "step 6 > linked_kinds", ["skill", "twice"]],
	])


func test_creation_case_67_every_needed_step_missing() -> String:
	var tp := _tp_with_creation()
	_set_steps(tp, [{"kind": "skills", "ask": [{"count": 1}]}])
	var result := _load(tp)
	var problem := _compare(result, [
		["creation.json", "bad_value", "steps"],
		["creation.json", "bad_value", "steps"],
		["creation.json", "bad_value", "steps"],
	])
	if problem != "":
		return problem
	for i in 3:
		var kind: String = ["name", "concept", "entries"][i]
		if not result["errors"][i]["message"].contains("\"%s\"" % kind):
			return "error %d does not name %s: %s" % [i + 1, kind, result["errors"][i]]
	return ""


func test_creation_fields_missing_or_unknown() -> String:
	return _each_change([
		[_set_top.bind("title", "Bells"), "unknown_field", "title", ["steps"]],
		[_set_field.bind(1, "count", 1), "unknown_field", "step 1 > count", ["kind, text"]],
		[_set_field.bind(2, "ask", [{"count": 1}]), "unknown_field", "step 2 > ask"],
		[_set_field.bind(4, "linked_text", ""), "unknown_field", "step 4 > linked_text"],
		[_set_field.bind(4, "linked_kinds", ["skill"]), "unknown_field", "step 4 > linked_kinds"],
		[_set_field.bind(6, "ask", []), "unknown_field", "step 6 > ask"],
		[_set_ask.bind(3, [{"count": 1, "disposition": "friendly"}]), "unknown_field", "step 3 > ask 1 > disposition", ["count, type, is_heir"]],
		# Fields of the groups of another step. Their values are not looked at.
		[_set_ask.bind(4, [{"count": 1, "entry_kind": "spell"}]), "unknown_field", "step 4 > ask 1 > entry_kind", ["count, type"]],
		[_set_ask.bind(3, [{"count": 1, "entry_kind": "encounter"}]), "unknown_field", "step 3 > ask 1 > entry_kind"],
		[_set_ask.bind(5, [{"count": 2, "is_heir": true}]), "unknown_field", "step 5 > ask 1 > is_heir"],
		[_set_ask.bind(7, [{"count": 1, "type": "magical"}]), "unknown_field", "step 7 > ask 1 > type", ["count, entry_kind"]],
		[_erase_top.bind("steps"), "missing_field", "steps"],
		[_erase_field.bind(1, "kind"), "missing_field", "step 1 > kind"],
		[_erase_field.bind(3, "ask"), "missing_field", "step 3 > ask"],
		[_erase_field.bind(7, "ask"), "missing_field", "step 7 > ask"],
		[_erase_field.bind(6, "linked_kinds"), "missing_field", "step 6 > linked_kinds"],
		[_set_ask.bind(4, [{"type": "magical"}]), "missing_field", "step 4 > ask 1 > count"],
		[_set_ask.bind(3, [{"type": "magical", "is_heir": true}]), "missing_field", "step 3 > ask 1 > count"],
	])


func test_creation_values_and_types() -> String:
	return _each_change([
		[_set_ask.bind(4, [{"count": 0}]), "bad_value", "step 4 > ask 1 > count", ["0 ", "1000"]],
		[_set_ask.bind(4, [{"count": 1.5}]), "bad_value", "step 4 > ask 1 > count", ["1.5"]],
		[_set_ask.bind(4, [{"count": 1001}]), "bad_value", "step 4 > ask 1 > count", ["1001"]],
		[_set_ask.bind(4, [{"count": "3"}]), "bad_type", "step 4 > ask 1 > count", ["whole number"]],
		[_set_ask.bind(4, [{"count": 1}, {"count": 1, "type": "magic"}]), "bad_value", "step 4 > ask 2 > type", ["magic"]],
		[_set_ask.bind(7, [{"count": 1, "entry_kind": "project"}]), "bad_value", "step 7 > ask 1 > entry_kind", ["project"]],
		[_set_steps.bind({}), "bad_type", "steps"],
		[_set_field.bind(1, "kind", 1), "bad_type", "step 1 > kind"],
		[_set_field.bind(1, "text", null), "bad_type", "step 1 > text"],
		[_set_field.bind(6, "linked_text", 1), "bad_type", "step 6 > linked_text"],
		[_set_field.bind(6, "linked_kinds", "skill"), "bad_type", "step 6 > linked_kinds"],
		[_set_ask.bind(7, {"count": 1}), "bad_type", "step 7 > ask"],
		[_set_ask.bind(7, [4]), "bad_type", "step 7 > ask 1"],
		[_set_ask.bind(3, [{"count": 1, "type": "magical", "is_heir": "yes"}]), "bad_type", "step 3 > ask 1 > is_heir"],
		# The Heir is not blamed for a count or type that is wrong by itself.
		[_set_ask.bind(3, [{"count": 0, "type": "magical", "is_heir": true}]), "bad_value", "step 3 > ask 1 > count"],
		[_set_ask.bind(3, [{"count": 1, "type": "magic", "is_heir": true}]), "bad_value", "step 3 > ask 1 > type"],
		# The entries are not judged together while one group is wrong.
		[_set_ask.bind(7, [{"count": 9}, {"count": 0}]), "bad_value", "step 7 > ask 2 > count"],
		[_set_ask.bind(7, [{"count": 1, "entry_kind": "experiment"}, {"count": 1, "entry_kind": "experiment", "type": "magical"}]), "unknown_field", "step 7 > ask 2 > type"],
	])


func test_creation_step_that_is_not_an_object() -> String:
	var tp := _tp_with_creation()
	# Without a name step too, which waits until every kind is known.
	_set_steps(tp, ["name", {"kind": "concept"}, {"kind": "entries", "ask": [{"count": 1}]}])
	return _fails(tp, [["creation.json", "bad_type", "step 1"]])


func test_creation_order_of_errors() -> String:
	var tp := _tp_with_creation()
	_set_steps(tp, [
		{"kind": "entries", "ask": [{"count": 6, "entry_kind": "experiment"}], "text": 1},
		{"zeta": 1, "linked_text": 2, "text": 3, "kind": "tradition"},
		{"kind": "name"},
	])
	_set_top(tp, "note", "")
	return _fails(tp, [
		["creation.json", "unknown_field", "note"],
		["creation.json", "bad_value", "step 1 > ask 1 > count"],
		["creation.json", "bad_value", "step 1 > ask"],
		["creation.json", "bad_type", "step 1 > text"],
		["creation.json", "missing_field", "step 2 > linked_kinds"],
		["creation.json", "unknown_field", "step 2 > zeta"],
		["creation.json", "bad_type", "step 2 > text"],
		["creation.json", "bad_type", "step 2 > linked_text"],
		["creation.json", "bad_value", "steps"],
		["creation.json", "bad_value", "step 1 > kind"],
	])


func test_creation_file_that_is_no_json_object() -> String:
	var tp := _tp()
	tp["creation.json"] = "{\n\"steps\": [\n}"
	var problem := _fails(tp, [["creation.json", "bad_json", "line 3"]])
	if problem == "":
		tp["creation.json"] = ""
		problem = _fails(tp, [["creation.json", "bad_json", "line 1"]])
	if problem == "":
		tp["creation.json"] = "[]"
		problem = _fails(tp, [["creation.json", "bad_type", ""]])
	return problem


## A folder in place of the file is there and cannot be read, on every system.
func test_creation_file_that_cannot_be_read() -> String:
	var folder := _write(_tp())
	var in_the_way := folder.path_join("creation.json")
	DirAccess.make_dir_absolute(in_the_way)
	var result := _load_folder(folder)
	DirAccess.remove_absolute(in_the_way)
	_remove(folder)
	return _compare(result, [["creation.json", "missing_file", ""]], ["/creation.json"])


func test_mistakes_in_the_prompts_and_in_creation() -> String:
	var tp := _tp_with_creation()
	_set_ask(tp, 4, [{"count": 0}])
	_step(tp, 0)["kind"] = "chek_skill"
	var expected := [
		["prompts.json", "unknown_step_kind", P1E1 + " > step 1 > kind"],
		["creation.json", "bad_value", "step 4 > ask 1 > count"],
	]
	var problem := _fails(tp, expected)
	if problem != "":
		return problem
	# And after the wizard.
	tp["wizard.json"]["skills"][0]["id"] = "ada"
	expected.insert(1, ["wizard.json", "duplicate_id", "skill 1 > id"])
	return _fails(tp, expected)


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
		"MAX_ACTIVE_CONTAINERS": 5, "MIN_LINE_SLOTS": 2, "MAX_ENTRIES_PER_CONTAINER": 3,
		"MAX_ARCHIVE_ENTRIES": 4, "COMPLETION_UNCHECKS": 1,
		"CONTAINER_NAME_MIN_LENGTH": 1, "CONTAINER_NAME_MAX_LENGTH": 80,
		"ENTRY_TEXT_MIN_LENGTH": 1, "ENTRY_TEXT_MAX_LENGTH": 500,
		"CONCEPT_MIN_LENGTH": 1, "CONCEPT_MAX_LENGTH": 1500,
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


func _tp_with_creation() -> Dictionary:
	var tp := _tp()
	tp["creation.json"] = JSON.parse_string(TP_CREATION)
	return tp


# Changes to creation.json. Steps are counted from 1, as in the places of errors.

func _creation_step(tp: Dictionary, number: int) -> Dictionary:
	return tp["creation.json"]["steps"][number - 1]


func _set_top(tp: Dictionary, field: String, value: Variant) -> void:
	tp["creation.json"][field] = value


func _erase_top(tp: Dictionary, field: String) -> void:
	tp["creation.json"].erase(field)


func _set_steps(tp: Dictionary, steps: Variant) -> void:
	_set_top(tp, "steps", steps)


func _set_field(tp: Dictionary, number: int, field: String, value: Variant) -> void:
	_creation_step(tp, number)[field] = value


func _erase_field(tp: Dictionary, number: int, field: String) -> void:
	_creation_step(tp, number).erase(field)


func _set_ask(tp: Dictionary, number: int, ask: Variant) -> void:
	_set_field(tp, number, "ask", ask)


func _remove_step(tp: Dictionary, number: int) -> void:
	tp["creation.json"]["steps"].remove_at(number - 1)


func _repeat_step(tp: Dictionary, number: int, new_number: int) -> void:
	tp["creation.json"]["steps"].insert(new_number - 1, _creation_step(tp, number).duplicate(true))


func _move_step(tp: Dictionary, number: int, new_number: int) -> void:
	tp["creation.json"]["steps"].insert(new_number - 1, tp["creation.json"]["steps"].pop_at(number - 1))


## Each row is [change to TP with creation, code, place, what the message names].
## The change must give exactly that one error.
func _each_change(rows: Array) -> String:
	for i in rows.size():
		var row: Array = rows[i]
		var tp := _tp_with_creation()
		row[0].call(tp)
		var problem := _fails(tp, [["creation.json", row[1], row[2]]], row[3] if row.size() > 3 else [])
		if problem != "":
			return "row %d: %s" % [i + 1, problem]
	return ""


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
