extends RefCounted
## Tests for scripts/sim/traits.gd. Case numbers are those of section 10 in
## hub/specs/traits-and-costs.md.
##
## Starting traits are written as in the spec: "SM checked, RG, T lost". SM is a
## Mundane Skill, SG a Magical Skill, RM and RG Resources, T a Tradition. Any
## other id is a Character, as in "C friendly magical heir". States are reached
## by carrying out steps, so nothing here depends on the inside of the class.
##
## An offer is written as "ready: SM check, T check*", where * marks a substitute.

const TraitsScript := preload("res://scripts/sim/traits.gd")
const LIMITS := {"TRAIT_NAME_MIN_LENGTH": 1, "TRAIT_NAME_MAX_LENGTH": 80}

const CHECK := {"kind": "check_skill"}
const CHECK_MAGICAL := {"kind": "check_skill", "type": "magical"}
const CHECK_MUNDANE := {"kind": "check_skill", "type": "mundane"}
const LOSE_R := {"kind": "lose_resource"}
const LOSE_R_MAGICAL := {"kind": "lose_resource", "type": "magical"}
const LOSE_R_MUNDANE := {"kind": "lose_resource", "type": "mundane"}
const LOSE_R_STATIONARY := {"kind": "lose_resource", "stationary": true}
const LOSE_S := {"kind": "lose_skill"}
const LOSE_S_MAGICAL := {"kind": "lose_skill", "type": "magical"}
const LOSE_S_MUNDANE := {"kind": "lose_skill", "type": "mundane"}
const LOSE_T := {"kind": "lose_tradition"}
const UNCHECK_S := {"kind": "uncheck", "traits": ["skill"]}
const GAIN_S := {"kind": "gain_skill"}
const GAIN_S_MAGICAL := {"kind": "gain_skill", "type": "magical"}
const GAIN_R := {"kind": "gain_resource"}
const GAIN_T := {"kind": "gain_tradition"}
const CREATE := {"kind": "create_character"}
const KILL := {"kind": "kill_character"}
const KILL_FRIENDLY_MUNDANE := {
	"kind": "kill_character", "type": "mundane", "disposition": "friendly"}
const HOSTILE_IF_NONE := {
	"kind": "create_character", "type": "magical", "disposition": "hostile", "if_none_fits": true}


# --- Helpers ---


func _make(start: String) -> RefCounted:
	var wizard := {"characters": [], "skills": [], "resources": [], "traditions": []}
	var states := []
	for part in start.split(", ", false):
		var words := Array(part.split(" "))
		var id: String = words[0]
		var item := {"id": id, "name": "Name of " + id}
		if id.begins_with("T"):
			wizard["traditions"].append(item)
		elif id.begins_with("S") or id.begins_with("R"):
			item["type"] = "mundane" if id[1] == "M" else "magical"
			if words.has("stationary"):
				item["stationary"] = true
			wizard["skills" if id.begins_with("S") else "resources"].append(item)
		else:
			item["disposition"] = words[1]
			item["type"] = words[2]
			item["is_heir"] = words.has("heir")
			wizard["characters"].append(item)
		for word: String in ["checked", "lost", "dead"]:
			if words.has(word):
				states.append([id, word])
	var t = TraitsScript.new(LIMITS, wizard)
	for state: Array in states:
		var step := CHECK
		if state[1] == "dead":
			step = KILL
		elif state[1] == "lost":
			step = {"S": LOSE_S, "R": LOSE_R, "T": LOSE_T}[state[0][0]]
		var result: Dictionary = t.carry_out(step, {"id": state[0]})
		assert(result["result"] == "done")
	return t


## Status and offer as one line. Says so if asking changed anything.
## Every "before" in this file is copied again here, so that it stays a true
## snapshot even if all_traits() were to hand out the real traits.
func _ask(t: RefCounted, step: Dictionary) -> String:
	var before: Array = t.all_traits().duplicate(true)
	var parts := PackedStringArray()
	var status: String = t.status(step)
	for option: Dictionary in t.offer(step):
		parts.append("%s %s%s" % [option["id"], option["action"], "*" if option["substitute"] else ""])
	t.needs_new_trait(step)
	if t.all_traits() != before or t.is_over():
		return "asking changed the traits"
	return status + (": " + ", ".join(parts) if not parts.is_empty() else "")


func _eq(what: String, got: Variant, want: Variant) -> String:
	if typeof(got) == typeof(want) and got == want:
		return ""
	return "%s: expected %s, got %s. " % [what, want, got]


## A copy of `traits` with fields changed: {"SM": {"checked": true}}.
func _with(traits: Array, changes: Dictionary) -> Array:
	var copy := traits.duplicate(true)
	for item: Dictionary in copy:
		item.merge(changes.get(item["id"], {}), true)
	return copy


## Asks, answers, and compares the whole record afterwards.
func _step(t: RefCounted, step: Dictionary, ask: String, answer: Dictionary,
		result: Dictionary, changes: Dictionary = {}) -> String:
	var before: Array = t.all_traits().duplicate(true)
	var step_before := step.duplicate(true)
	var problems := _eq("offer", _ask(t, step), ask)
	problems += _eq("result", t.carry_out(step, answer), result)
	problems += _eq("traits", t.all_traits(), _with(before, changes))
	return problems + _eq("step", step, step_before)


func _case(start: String, step: Dictionary, ask: String, answer_id: String,
		result: Dictionary, changes: Dictionary = {}) -> String:
	return _step(_make(start), step, ask, {"id": answer_id}, result, changes)


func _done(id: String, action: String, type: String) -> Dictionary:
	return {"result": "done", "id": id, "action": action, "type": type}


func _error(code: String) -> Dictionary:
	return {"result": "error", "error": code}


func _skipped(step_kind: String) -> Dictionary:
	return {"result": "skipped", "step_kind": step_kind}


func _death(step_kind: String, filters: Dictionary = {}) -> Dictionary:
	return {"result": "death", "cause": {
		"reason": "unpaid_cost", "step_kind": step_kind, "filters": filters}}


## Rows of [start, step, expected offer].
func _offers(rows: Array) -> String:
	var problems := ""
	for row: Array in rows:
		problems += _eq("%s with %s" % [row[1], row[0]], _ask(_make(row[0]), row[1]), row[2])
	return problems


# --- Checking a Skill ---


func test_case_01_check_skill() -> String:
	return _case("SM, SG, RM, T", CHECK, "ready: SM check, SG check, T check*", "SM",
			_done("SM", "check", "mundane"), {"SM": {"checked": true}})


func test_case_02_tradition_pays_for_check() -> String:
	return _case("SM, RM, T", CHECK, "ready: SM check, T check*", "T",
			_done("T", "check", "magical"), {"T": {"checked": true}})


func test_case_03_resource_instead_of_skill() -> String:
	return _case("SM checked, RM, RG", CHECK, "ready: RM lose*, RG lose*", "RM",
			_done("RM", "lose", "mundane"), {"RM": {"lost": true}})


func test_case_04_only_a_tradition() -> String:
	return _case("SM checked, T", CHECK, "ready: T check*", "T",
			_done("T", "check", "magical"), {"T": {"checked": true}})


func test_case_05_death_by_check() -> String:
	var t = _make("SM checked, T checked")
	return (_step(t, CHECK, "death", {}, _death("check_skill"))
			+ _eq("over", t.is_over(), true))


func test_case_06_checked_skill_refused() -> String:
	return _case("SM1 checked, SM2", CHECK, "ready: SM2 check", "SM1", _error("not_legal"))


func test_case_07_checked_tradition_refused() -> String:
	return _case("SM, T checked", CHECK, "ready: SM check", "T", _error("not_legal"))


func test_case_08_resource_refused_while_skill_left() -> String:
	return _case("SM, RM", CHECK, "ready: SM check", "RM", _error("not_legal"))


# --- Losing a Resource ---


func test_case_09_lose_resource() -> String:
	return _case("SM, RM, RG, T", LOSE_R, "ready: RM lose, RG lose, T check*", "RG",
			_done("RG", "lose", "magical"), {"RG": {"lost": true}})


func test_case_10_tradition_pays_for_resource() -> String:
	return _case("SM, RM, T", LOSE_R, "ready: RM lose, T check*", "T",
			_done("T", "check", "magical"), {"T": {"checked": true}})


func test_case_11_skill_instead_of_resource() -> String:
	return _case("SM1, SM2 checked, RM lost", LOSE_R, "ready: SM1 check*", "SM1",
			_done("SM1", "check", "mundane"), {"SM1": {"checked": true}})


func test_case_12_only_a_tradition() -> String:
	return _case("T", LOSE_R, "ready: T check*", "T",
			_done("T", "check", "magical"), {"T": {"checked": true}})


func test_case_13_death_by_lose_resource() -> String:
	return _case("SM checked, RM lost, T lost", LOSE_R, "death", "", _death("lose_resource"))


# --- Losing a Skill ---


func test_case_14_checked_skill_can_be_lost() -> String:
	return _case("SM checked, SG, RM, T", LOSE_S, "ready: SM lose, SG lose", "SM",
			_done("SM", "lose", "mundane"), {"SM": {"checked": true, "lost": true}})


func test_case_15_resource_instead_of_lost_skill() -> String:
	return _case("SM lost, RM, T", LOSE_S, "ready: RM lose*, T check*", "RM",
			_done("RM", "lose", "mundane"), {"RM": {"lost": true}})


func test_case_16_only_a_tradition() -> String:
	return _case("SM lost, T", LOSE_S, "ready: T check*", "T",
			_done("T", "check", "magical"), {"T": {"checked": true}})


func test_case_17_death_by_lose_skill() -> String:
	return _case("SM lost, T checked", LOSE_S, "death", "", _death("lose_skill"))


func test_tradition_refused_for_lose_skill_while_skill_held() -> String:
	return _case("SM checked, T", LOSE_S, "ready: SM lose", "T", _error("not_legal"))


# --- Filters ---


func test_case_18_magical_check() -> String:
	return _offers([["SM, SG, RM, T", CHECK_MAGICAL, "ready: SG check, T check*"]])


func test_case_19_magical_check_substitutes() -> String:
	return _case("SM, SG checked, RM, RG, T", CHECK_MAGICAL,
			"ready: SM check*, RM lose*, RG lose*, T check*", "SM",
			_done("SM", "check", "mundane"), {"SM": {"checked": true}})


func test_case_20_magical_resource_paid_with_mundane() -> String:
	return _case("SM, RM", LOSE_R_MAGICAL, "ready: SM check*, RM lose*", "RM",
			_done("RM", "lose", "mundane"), {"RM": {"lost": true}})


func test_case_21_magical_resource_paid_with_skill() -> String:
	return _case("SM, RM", LOSE_R_MAGICAL, "ready: SM check*, RM lose*", "SM",
			_done("SM", "check", "mundane"), {"SM": {"checked": true}})


func test_case_22_death_names_the_filter() -> String:
	return _case("SM checked, RM lost, T checked", CHECK_MAGICAL, "death", "",
			_death("check_skill", {"type": "magical"}))


func test_case_23_magical_lose_skill_substitutes() -> String:
	return _case("SM checked, RM, T", LOSE_S_MAGICAL, "ready: SM lose*, RM lose*, T check*", "SM",
			_done("SM", "lose", "mundane"), {"SM": {"lost": true}})


func test_case_24_stationary() -> String:
	return _offers([["RM1 stationary, RM2, T", LOSE_R_STATIONARY, "ready: RM1 lose, T check*"]])


func test_case_25_no_stationary_is_skipped() -> String:
	return _case("SM, RM2", LOSE_R_STATIONARY, "skipped", "SM", _skipped("lose_resource"))


func test_case_26_stationary_treated_alike() -> String:
	return _offers([["RM1 stationary, RM2", LOSE_R, "ready: RM1 lose, RM2 lose"]])


func test_case_27_second_cost_kills() -> String:
	var t = _make("SM checked, RM, T checked")
	return (_step(t, CHECK, "ready: RM lose*", {"id": "RM"},
					_done("RM", "lose", "mundane"), {"RM": {"lost": true}})
			+ _step(t, LOSE_R, "death", {}, _death("lose_resource"))
			+ _eq("RM stays lost", t.get_trait("RM")["lost"], true))


# --- Section 5.2, row by row ---


func test_table_5_2_check_skill() -> String:
	return _offers([
		["SM, SG, RM, T", CHECK, "ready: SM check, SG check, T check*"],
		["SM, SG checked", CHECK, "ready: SM check"],
		["SM checked, RM, RG, T", CHECK, "ready: RM lose*, RG lose*, T check*"],
		["RM", CHECK, "ready: RM lose*"],
		["SM checked, RM lost, T", CHECK, "ready: T check*"],
		["SM checked, RM lost, T checked", CHECK, "death"],
		["", CHECK, "death"],
	])


func test_table_5_2_lose_resource() -> String:
	return _offers([
		["RM, RG, T", LOSE_R, "ready: RM lose, RG lose, T check*"],
		["SM, SG, RM, T", LOSE_R, "ready: RM lose, T check*"],
		["SM, SG, RM lost, T", LOSE_R, "ready: SM check*, SG check*, T check*"],
		["SM, SG checked", LOSE_R, "ready: SM check*"],
		["SM checked, T", LOSE_R, "ready: T check*"],
		["SM checked, T checked", LOSE_R, "death"],
		["", LOSE_R, "death"],
	])


func test_table_5_2_lose_skill() -> String:
	return _offers([
		["SM checked, SG, RM, T", LOSE_S, "ready: SM lose, SG lose"],
		["SM, T", LOSE_S, "ready: SM lose"],
		["SM lost, RM, RG, T", LOSE_S, "ready: RM lose*, RG lose*, T check*"],
		["SM lost, RM lost, T", LOSE_S, "ready: T check*"],
		["SM lost, RM lost, T checked", LOSE_S, "death"],
		["", LOSE_S, "death"],
	])


func test_table_5_2_magical_filter() -> String:
	return _offers([
		# Something Magical fits.
		["SM, SG, RG, T", CHECK_MAGICAL, "ready: SG check, T check*"],
		["SG, RM, RG, T", LOSE_R_MAGICAL, "ready: RG lose, T check*"],
		["SM, SG checked, RG, T", LOSE_S_MAGICAL, "ready: SG lose"],
		# Nothing Magical fits.
		["SM1, SM2 checked, SG checked, RM, RG, T", CHECK_MAGICAL,
				"ready: SM1 check*, RM lose*, RG lose*, T check*"],
		["SM, SG, RM, RG lost, T", LOSE_R_MAGICAL,
				"ready: SM check*, SG check*, RM lose*, T check*"],
		["SM1, SM2 checked, SG lost, RM, RG, T", LOSE_S_MAGICAL,
				"ready: SM1 lose*, SM2 lose*, RM lose*, RG lose*, T check*"],
		# Nothing at all.
		["SM checked, SG checked, RG lost, T checked", CHECK_MAGICAL, "death"],
		["SM checked, SG checked, RM lost, T checked", LOSE_R_MAGICAL, "death"],
		["SM lost, SG lost, RM lost, T checked", LOSE_S_MAGICAL, "death"],
	])


func test_table_5_2_mundane_filter() -> String:
	return _offers([
		# Something Mundane fits.
		["SM, SG, RM, T", CHECK_MUNDANE, "ready: SM check, T check*"],
		["SM, RM, RG, T", LOSE_R_MUNDANE, "ready: RM lose, T check*"],
		["SM checked, SG, RM, T", LOSE_S_MUNDANE, "ready: SM lose"],
		# Nothing Mundane fits.
		["SM checked, SG1, SG2 checked, RM, RG, T", CHECK_MUNDANE,
				"ready: SG1 check*, RM lose*, RG lose*, T check*"],
		["SM, SG, RM lost, RG, T", LOSE_R_MUNDANE,
				"ready: SM check*, SG check*, RG lose*, T check*"],
		["SM lost, SG1, SG2 checked, RM, RG, T", LOSE_S_MUNDANE,
				"ready: SG1 lose*, SG2 lose*, RM lose*, RG lose*, T check*"],
		# Nothing at all.
		["SM checked, SG checked, RM lost, T checked", CHECK_MUNDANE, "death"],
		["SM checked, SG checked, RG lost, T checked", LOSE_R_MUNDANE, "death"],
		["SM lost, SG lost, RG lost, T checked", LOSE_S_MUNDANE, "death"],
	])


# --- Section 5.4 ---


func test_stationary_rules() -> String:
	var magical := {"kind": "lose_resource", "stationary": true, "type": "magical"}
	var mundane := {"kind": "lose_resource", "stationary": true, "type": "mundane"}
	return _offers([
		# None held: skipped, whatever else there is, and even with nothing at all.
		["SM, RM, RG, T", LOSE_R_STATIONARY, "skipped"],
		["SM, RM stationary lost, RG, T", LOSE_R_STATIONARY, "skipped"],
		["", LOSE_R_STATIONARY, "skipped"],
		["SM, RM, RG, T", magical, "skipped"],
		# One held.
		["SM, RM stationary, RG", LOSE_R_STATIONARY, "ready: RM lose"],
		# With a type that fits.
		["SM, RM stationary, RG1 stationary, RG2, T", magical, "ready: RG1 lose, T check*"],
		["RM1 stationary, RM2, RG stationary", mundane, "ready: RM1 lose"],
		# With a type that no stationary Resource has: other Resources stay out.
		["SM, SG, RM1 stationary, RM2, RG, T", magical,
				"ready: SM check*, SG check*, RM1 lose*, T check*"],
		["SM checked, RM, RG stationary, T checked", mundane, "ready: RG lose*"],
	])


func test_stationary_with_type_refuses_other_resources() -> String:
	return _case("RM stationary, RG", {"kind": "lose_resource", "stationary": true, "type": "magical"},
			"ready: RM lose*", "RG", _error("not_legal"))


# --- Uncheck, gain, and Traditions ---


func test_case_35_uncheck_then_check_again() -> String:
	var t = _make("SM checked, SG")
	return (_step(t, UNCHECK_S, "ready: SM uncheck", {"id": "SM"},
					_done("SM", "uncheck", "mundane"), {"SM": {"checked": false}})
			+ _step(t, CHECK, "ready: SM check, SG check", {"id": "SM"},
					_done("SM", "check", "mundane"), {"SM": {"checked": true}}))


func test_case_36_nothing_to_uncheck() -> String:
	return _case("SM, T", {"kind": "uncheck", "traits": ["skill", "tradition"]},
			"skipped", "", _skipped("uncheck"))


func test_case_37_uncheck_magical_skill_or_tradition() -> String:
	var both := {"kind": "uncheck", "traits": ["tradition", "skill"], "type": "magical"}
	return _case("SM checked, SG checked, T checked", both, "ready: SG uncheck, T uncheck", "T",
			_done("T", "uncheck", "magical"), {"T": {"checked": false}})


func test_uncheck_filters() -> String:
	var start := "SM checked, SG checked, T checked"
	return _offers([
		[start, UNCHECK_S, "ready: SM uncheck, SG uncheck"],
		[start, {"kind": "uncheck", "traits": ["tradition"]}, "ready: T uncheck"],
		[start, {"kind": "uncheck", "traits": ["skill", "tradition"], "type": "mundane"},
				"ready: SM uncheck"],
		["SM, T checked lost", {"kind": "uncheck", "traits": ["tradition"]}, "skipped"],
	])


func test_case_38_lost_skill_cannot_be_unchecked() -> String:
	return _case("SM checked lost", UNCHECK_S, "skipped", "SM", _skipped("uncheck"))


func test_case_39_gain_skill() -> String:
	var t = _make("")
	return (_eq("result", t.carry_out(GAIN_S_MAGICAL, {"name": "  Hum  "}),
					_done("skill_1", "gain", "magical"))
			+ _eq("traits", t.all_traits(), [{"id": "skill_1", "name": "Hum", "kind": "skill",
					"type": "magical", "checked": false, "lost": false}]))


func test_case_40_name_lengths() -> String:
	var t = _make("")
	return (_step(t, GAIN_S_MAGICAL, "ready", {"name": "   "}, _error("empty_name"))
			+ _step(t, GAIN_S_MAGICAL, "ready", {}, _error("empty_name"))
			+ _step(t, GAIN_S_MAGICAL, "ready", {"name": "a".repeat(81)}, _error("name_too_long"))
			+ _eq("80 letters", t.carry_out(GAIN_S_MAGICAL, {"name": " " + "a".repeat(80) + " "}),
					_done("skill_1", "gain", "magical")))


func test_name_limits_come_from_the_caller() -> String:
	var t = TraitsScript.new({"TRAIT_NAME_MIN_LENGTH": 2, "TRAIT_NAME_MAX_LENGTH": 3})
	return (_eq("1", t.carry_out(GAIN_T, {"name": "a"}), _error("empty_name"))
			+ _eq("4", t.carry_out(GAIN_T, {"name": "abcd"}), _error("name_too_long"))
			+ _eq("3", t.carry_out(GAIN_T, {"name": "abc"})["result"], "done"))


func test_case_41_type_missing_or_wrong() -> String:
	var t = _make("")
	var bad := _error("bad_value")
	return (_step(t, GAIN_S, "ready", {"name": "Hum"}, bad)
			+ _step(t, GAIN_S, "ready", {"name": "Hum", "type": "magic"}, bad)
			+ _step(t, GAIN_S, "ready", {"name": "Hum", "type": 1}, bad)
			+ _step(t, GAIN_S_MAGICAL, "ready", {"name": "Hum", "type": "mundane"}, bad)
			+ _step(t, GAIN_T, "ready", {"name": "Hum", "type": "mundane"}, bad)
			+ _step(t, GAIN_S, "ready", {"name": 5, "type": "mundane"}, bad)
			+ _step(t, GAIN_R, "ready", {"name": "Hum", "type": "mundane", "stationary": "yes"}, bad)
			# The name is judged before the type.
			+ _step(t, GAIN_S, "ready", {"name": " "}, _error("empty_name"))
			# A refused gain uses up no number.
			+ _eq("gained", t.carry_out(GAIN_S, {"name": "Hum", "type": "mundane"}),
					_done("skill_1", "gain", "mundane")))


func test_case_42_gain_stationary_resource() -> String:
	var t = _make("")
	var result: Dictionary = t.carry_out({"kind": "gain_resource", "type": "magical"},
			{"name": "Well", "stationary": true})
	t.carry_out(GAIN_R, {"name": "Coat", "type": "mundane"})
	return (_eq("result", result, _done("resource_1", "gain", "magical"))
			+ _eq("traits", t.all_traits(), [
				{"id": "resource_1", "name": "Well", "kind": "resource", "type": "magical",
						"lost": false, "stationary": true},
				{"id": "resource_2", "name": "Coat", "kind": "resource", "type": "mundane",
						"lost": false, "stationary": false}]))


func test_case_43_gain_tradition() -> String:
	var t = _make("T checked")
	return (_eq("result", t.carry_out(GAIN_T, {"name": "Smoke"}),
					_done("tradition_1", "gain", "magical"))
			+ _eq("count", t.all_traits().size(), 2)
			+ _eq("trait", t.get_trait("tradition_1"), {"id": "tradition_1", "name": "Smoke",
					"kind": "tradition", "type": "magical", "checked": false, "lost": false,
					"linked_id": ""})
			+ _step(t, CHECK, "ready: tradition_1 check*", {"id": "tradition_1"},
					_done("tradition_1", "check", "magical"), {"tradition_1": {"checked": true}}))


func test_case_44_lose_tradition() -> String:
	return _case("T1, T2 checked", LOSE_T, "ready: T1 lose, T2 lose", "T2",
			_done("T2", "lose", "magical"), {"T2": {"lost": true}})


func test_case_45_no_tradition_to_lose() -> String:
	var t = _make("T lost")
	return (_step(t, LOSE_T, "skipped", {"id": "T"}, _skipped("lose_tradition"))
			+ _eq("over", t.is_over(), false))


func test_case_46_link_has_no_effect() -> String:
	var t = TraitsScript.new(LIMITS, {
		"resources": [{"id": "RG", "name": "Book", "type": "magical"}],
		"traditions": [{"id": "T", "name": "Lore", "linked_id": "RG"}],
	})
	return (_step(t, LOSE_R, "ready: RG lose, T check*", {"id": "RG"},
					_done("RG", "lose", "magical"), {"RG": {"lost": true}})
			+ _eq("link", t.get_trait("T")["linked_id"], "RG"))


func test_case_47_ids_are_not_reused() -> String:
	var t = _make("")
	t.carry_out(GAIN_S_MAGICAL, {"name": "One"})
	t.carry_out(GAIN_S_MAGICAL, {"name": "Two"})
	t.carry_out(LOSE_S, {"id": "skill_1"})
	var result: Dictionary = t.carry_out(GAIN_S_MAGICAL, {"name": "Two"})
	return (_eq("result", result, _done("skill_3", "gain", "magical"))
			+ _eq("count", t.all_traits().size(), 3)
			+ _eq("lost Skill", t.get_trait("skill_1")["lost"], true))


func test_generated_ids_pass_over_ids_in_use() -> String:
	var t = TraitsScript.new(LIMITS, {
		"resources": [{"id": "skill_1", "name": "Odd", "type": "mundane"}]})
	return (_eq("first", t.carry_out(GAIN_S_MAGICAL, {"name": "A"})["id"], "skill_2")
			+ _eq("second", t.carry_out(GAIN_S_MAGICAL, {"name": "B"})["id"], "skill_3"))


# --- Characters ---


func test_case_48_kill() -> String:
	return _case("A friendly mundane, B neutral mundane, C friendly magical", KILL_FRIENDLY_MUNDANE,
			"ready: A kill", "A", _done("A", "kill", "mundane"),
			{"A": {"alive": false, "death_cause": "killed"}})


func test_case_49_kill_creates_when_nobody_fits() -> String:
	var t = _make("B neutral mundane")
	var problems := _eq("offer", _ask(t, KILL_FRIENDLY_MUNDANE), "ready")
	problems += _eq("needs new", t.needs_new_trait(KILL_FRIENDLY_MUNDANE), true)
	# Picking somebody who does not fit is refused.
	problems += _step(t, KILL_FRIENDLY_MUNDANE, "ready", {"id": "B"}, _error("not_legal"))
	problems += _step(t, KILL_FRIENDLY_MUNDANE, "ready", {"id": "X"}, _error("unknown_id"))
	problems += _eq("result", t.carry_out(KILL_FRIENDLY_MUNDANE, {"name": "Ada"}),
			_done("character_1", "kill", "mundane"))
	problems += _eq("Ada", t.get_trait("character_1"), {"id": "character_1", "name": "Ada",
			"kind": "character", "type": "mundane", "disposition": "friendly", "alive": false,
			"death_cause": "killed", "is_heir": false, "became_wizard": false})
	return problems + _eq("B", t.get_trait("B")["alive"], true)


func test_character_created_to_be_killed_is_never_heir() -> String:
	var t = _make("C friendly magical heir")
	return _step(t, {"kind": "kill_character", "type": "magical", "disposition": "hostile"}, "ready",
			{"name": "Mire", "is_heir": true}, _error("bad_value"))


func test_case_50_create_if_none_fits() -> String:
	var t = _make("")
	return (_eq("needs new", t.needs_new_trait(HOSTILE_IF_NONE), true)
			+ _eq("result", t.carry_out(HOSTILE_IF_NONE, {"name": "Mire"}),
					_done("character_1", "create", "magical"))
			+ _eq("traits", t.all_traits(), [{"id": "character_1", "name": "Mire",
					"kind": "character", "type": "magical", "disposition": "hostile", "alive": true,
					"death_cause": "", "is_heir": false, "became_wizard": false}]))


func test_case_51_nobody_created_when_one_fits() -> String:
	var t = _make("M hostile magical")
	return (_eq("needs new", t.needs_new_trait(HOSTILE_IF_NONE), false)
			+ _step(t, HOSTILE_IF_NONE, "ready", {}, _done("", "", "")))


func test_case_52_dead_character_does_not_fit() -> String:
	var t = _make("M hostile magical dead")
	return (_eq("needs new", t.needs_new_trait(HOSTILE_IF_NONE), true)
			+ _step(t, HOSTILE_IF_NONE, "ready", {}, _error("empty_name"))
			+ _eq("result", t.carry_out(HOSTILE_IF_NONE, {"name": "Mire"})["id"], "character_1"))


func test_plain_create_always_creates() -> String:
	var t = _make("M hostile magical")
	var step := {"kind": "create_character", "type": "magical", "disposition": "hostile"}
	return (_eq("needs new", t.needs_new_trait(step), true)
			+ _eq("result", t.carry_out(step, {"name": "Mire"})["id"], "character_1"))


func test_case_53_killing_the_heir() -> String:
	var t = _make("C friendly magical heir")
	return (_step(t, KILL, "ready: C kill", {"id": "C"}, _done("C", "kill", "magical"),
					{"C": {"alive": false, "death_cause": "killed", "is_heir": true}})
			+ _eq("over", t.is_over(), false)
			+ _eq("goes on", t.carry_out(GAIN_T, {"name": "Smoke"})["result"], "done"))


func test_case_54_new_heir_replaces_the_old() -> String:
	var problems := ""
	for start in ["C friendly magical heir", "C friendly magical heir dead"]:
		var t = _make(start)
		var before: Dictionary = t.get_trait("C")
		problems += _eq("result", t.carry_out({"kind": "create_character", "type": "magical"},
				{"name": "Ivo", "disposition": "neutral", "is_heir": true}),
				_done("character_1", "create", "magical"))
		problems += _eq("Ivo", t.get_trait("character_1")["is_heir"], true)
		before["is_heir"] = false
		problems += _eq("C", t.get_trait("C"), before)
	return problems


func test_case_55_mundane_heir_refused() -> String:
	var t = _make("C friendly magical heir")
	var answer := {"name": "Ada", "disposition": "neutral", "is_heir": true}
	var problems := _step(t, {"kind": "create_character", "type": "mundane"}, "ready", answer,
			_error("bad_value"))
	answer["type"] = "mundane"
	return problems + _step(t, CREATE, "ready", answer, _error("bad_value"))


func test_disposition_missing_or_wrong() -> String:
	var t = _make("")
	var bad := _error("bad_value")
	return (_step(t, CREATE, "ready", {"name": "Ada", "type": "mundane"}, bad)
			+ _step(t, CREATE, "ready", {"name": "Ada", "disposition": "neutral"}, bad)
			+ _step(t, CREATE, "ready",
					{"name": "Ada", "type": "mundane", "disposition": "angry"}, bad)
			+ _step(t, HOSTILE_IF_NONE, "ready", {"name": "Ada", "disposition": "friendly"}, bad)
			+ _step(t, CREATE, "ready", {"name": "Ada", "type": "magical",
					"disposition": "neutral", "is_heir": 1}, bad))


func test_case_56_dead_of_age() -> String:
	var t = _make("SM, A neutral mundane, C friendly magical, B hostile mundane")
	var problems := _eq("list", t.can_die_of_age(), ["A", "B"])
	var expected := _with(t.all_traits(), {"A": {"alive": false, "death_cause": "age"}})
	problems += _eq("A", t.declare_dead_of_age("A"), _done("A", "age", "mundane"))
	problems += _eq("traits", t.all_traits(), expected)
	problems += _eq("list after", t.can_die_of_age(), ["B"])
	problems += _eq("C", t.declare_dead_of_age("C"), _error("not_legal"))
	problems += _eq("a Skill", t.declare_dead_of_age("SM"), _error("not_legal"))
	problems += _eq("nobody", t.declare_dead_of_age("X"), _error("unknown_id"))
	return problems + _eq("traits after errors", t.all_traits(), expected)


func test_case_57_dead_stay_dead() -> String:
	var t = _make("A neutral mundane dead")
	var before: Array = t.all_traits().duplicate(true)
	return (_eq("age", t.declare_dead_of_age("A"), _error("not_legal"))
			+ _eq("traits", t.all_traits(), before)
			+ _eq("needs new", t.needs_new_trait(KILL), true)
			+ _step(t, KILL, "ready", {"id": "A"}, _error("not_legal")))


# --- After death ---


func test_case_58_having_nothing_is_not_death() -> String:
	var t = _make("")
	return _eq("status", t.status(CHECK), "death") + _eq("over", t.is_over(), false)


func test_case_59_nothing_changes_after_death() -> String:
	var t = _make("SM checked, T checked, A neutral mundane, C friendly magical heir")
	var before: Array = t.all_traits().duplicate(true)
	var problems := _eq("death", t.carry_out(CHECK), _death("check_skill"))
	var over := _error("game_over")
	var steps := [CHECK, LOSE_R, LOSE_R_STATIONARY, LOSE_S, LOSE_T, UNCHECK_S, GAIN_S_MAGICAL,
			GAIN_R, GAIN_T, CREATE, HOSTILE_IF_NONE, KILL]
	for step: Dictionary in steps:
		problems += _eq(step["kind"], t.carry_out(step, {"id": "SM", "name": "Hum"}), over)
	problems += _eq("age", t.declare_dead_of_age("A"), over)
	return problems + _eq("traits", t.all_traits(), before)


func test_end_game_refuses_changes() -> String:
	var t = _make("SM")
	t.end_game()
	return (_eq("over", t.is_over(), true)
			+ _eq("check", t.carry_out(CHECK, {"id": "SM"}), _error("game_over"))
			+ _eq("SM", t.get_trait("SM")["checked"], false))


# --- Errors, copies and the record ---


func test_unknown_ids() -> String:
	var problems := ""
	for answer: Dictionary in [{"id": "X"}, {"id": ""}, {"id": 3}, {"id": null}, {}]:
		problems += _step(_make("SM, T"), CHECK, "ready: SM check, T check*", answer,
				_error("unknown_id"))
	return problems


func test_other_steps_are_refused() -> String:
	return _step(_make("SM"), {"kind": "create_entry"}, "", {"id": "SM"}, _error("bad_value"))


func test_every_state_stays_on_the_record_in_order() -> String:
	var t = _make("A neutral mundane dead, T lost, RM lost, SM checked, SG checked lost")
	var got := []
	for item: Dictionary in t.all_traits():
		got.append(item["id"])
	return _eq("ids", got, ["SM", "SG", "RM", "T", "A"])


func test_starting_traits_are_copied() -> String:
	var wizard := {
		"concept": "ignored",
		"skills": [{"id": "SM", "name": "Read", "type": "mundane"}],
		"characters": [{"id": "A", "name": "Ada", "description": "a sister", "type": "mundane",
				"disposition": "friendly"}],
	}
	var given := wizard.duplicate(true)
	var t = TraitsScript.new(LIMITS, wizard)
	t.carry_out(CHECK, {"id": "SM"})
	t.carry_out(KILL, {"id": "A"})
	t.carry_out(GAIN_S_MAGICAL, {"name": "Hum"})
	var problems := _eq("data passed in", wizard, given)
	wizard["skills"][0]["name"] = "Changed"
	problems += _eq("name", t.get_trait("SM")["name"], "Read")
	return problems + _eq("Ada", t.get_trait("A"), {"id": "A", "name": "Ada", "kind": "character",
			"type": "mundane", "disposition": "friendly", "alive": false, "death_cause": "killed",
			"is_heir": false, "became_wizard": false})


func test_lists_handed_out_are_copies() -> String:
	var t = _make("SM, RM, T, A neutral mundane")
	var before: Array = t.all_traits().duplicate(true)
	for item: Dictionary in t.all_traits():
		item["name"] = "Changed"
	t.all_traits().clear()
	t.get_trait("SM")["lost"] = true
	t.offer(CHECK).clear()
	t.can_die_of_age().clear()
	return _eq("traits", t.all_traits(), before)


# --- The state (save-and-resume.md, 2.6) ---


func test_traits_made_again_go_on_the_same() -> String:
	var t = _make("SM checked, SG lost, RM stationary, T, A neutral mundane dead, C friendly magical heir")
	t.carry_out(GAIN_S_MAGICAL, {"name": "Hum"})
	var data: Dictionary = t.to_data()
	var before := data.duplicate(true)
	var problems := _eq("fields", data.keys(), ["list", "last_numbers", "over"])
	problems += _eq("numbers", data["last_numbers"],
			{"skill": 1, "resource": 0, "tradition": 0, "character": 0})
	var again = TraitsScript.from_data(LIMITS, data)
	data["list"][0]["name"] = "Changed"
	data["list"].clear()
	data["last_numbers"]["skill"] = 7
	problems += _eq("the first", t.to_data(), before) + _eq("the second", again.to_data(), before)
	for each in [t, again]:
		problems += _eq("next id", each.carry_out(GAIN_S_MAGICAL, {"name": "Row"})["id"], "skill_2")
	problems += _eq("both", again.to_data(), t.to_data())
	again.end_game()
	problems += _eq("the first is not over", t.is_over(), false)
	return problems + _eq("over", TraitsScript.from_data(LIMITS, again.to_data()).is_over(), true)
