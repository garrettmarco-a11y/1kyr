class_name Traits
extends RefCounted
## A wizard's Skills, Resources, Traditions and Characters, and every step that
## changes them. The rules are in hub/specs/traits-and-costs.md.
##
## A step is a dictionary with the fields of hub/specs/prompt-pack-format.md,
## section 5. For each trait step a caller can ask:
##   status(step)            "ready", "skipped" or "death"
##   offer(step)             the traits the player may pick, and what happens to each
##   needs_new_trait(step)   whether the answer describes a new trait instead
##   carry_out(step, answer) do it
## Only carry_out(), declare_dead_of_age(), end_game() and the two actions of a
## succession below change anything.
##
## An answer is {"id": ...} to pick a trait. For a new trait it holds "name" and,
## where they apply, "type", "disposition", "stationary" and "is_heir".
##
## A result holds "result", which is one of:
##   "done"     with "id", "action" and "type" of the trait
##   "skipped"  with "step_kind"
##   "death"    with "cause": {"reason", "step_kind", "filters"}
##   "error"    with "error", a word from section 8 of the spec
##
## to_data() hands out {"list", "last_numbers", "over"} as plain data, and
## Traits.from_data() makes a Traits from it that goes on the same
## (save-and-resume.md, 2.6).
##
## A Character who became the wizard has `became_wizard` true and is no longer living,
## though `alive` stays true (hub/specs/succession.md, section 3).
##
## A succession (hub/specs/succession.md, 5.2, 5.3 and 5.6). At a death the caller asks
## living_heir(). If there is nobody, the game is over: it calls end_game(). Otherwise it
## does this, in this order:
##   1. traditions_held(), and keeps the number: the price depends on it.
##   2. make_heir_the_wizard(). It takes back the end that an unpaid cost has made, so
##      it comes before every other change, and never after the game has ended.
##   3. lose_all_skills(), then carry_out() with a gain_skill step for each new Skill.
##   4. If the price is a Tradition: offer() and carry_out() with a lose_tradition step.
## The results of the two new actions are "error" as above, or:
##   make_heir_the_wizard()  "done" with "id" and "name" of the Character
##   lose_all_skills()       "done" with "ids" of the Skills lost, in the order gained
##
## Everything passed in is copied and everything handed out is a copy.

const TYPES := ["mundane", "magical"]
const DISPOSITIONS := ["friendly", "neutral", "hostile"]

const COSTS := ["check_skill", "lose_resource", "lose_skill"]
const STEP_KINDS := [
	"check_skill", "lose_skill", "lose_resource", "uncheck",
	"gain_skill", "gain_resource", "gain_tradition", "lose_tradition",
	"create_character", "kill_character",
]

## Trait kinds in the order every list uses, with their list in wizard.json.
const _LISTS := {
	"skill": "skills",
	"resource": "resources",
	"tradition": "traditions",
	"character": "characters",
}
## Steps that always make a trait, and the kind they make.
const _GAINS := {
	"gain_skill": "skill",
	"gain_resource": "resource",
	"gain_tradition": "tradition",
}

var _limits: Dictionary
var _by_kind := {}  # trait kind -> traits, in the order they were gained
var _last_number := {}  # trait kind -> last number used in a generated id
var _over := false


## limits holds TRAIT_NAME_MIN_LENGTH and TRAIT_NAME_MAX_LENGTH. starting holds
## the trait lists of wizard.json; other fields in it are ignored.
func _init(limits: Dictionary, starting: Dictionary = {}) -> void:
	_limits = limits.duplicate()
	for kind: String in _LISTS:
		_last_number[kind] = 0
		_by_kind[kind] = []
		for given: Dictionary in starting.get(_LISTS[kind], []):
			_by_kind[kind].append(_new_trait(kind, given["id"], given))


## Makes a Traits again from what to_data() gave.
static func from_data(limits: Dictionary, data: Dictionary) -> Traits:
	var made := Traits.new(limits)
	for item: Dictionary in data["list"]:
		made._by_kind[item["kind"]].append(item.duplicate(true))
	made._last_number = data["last_numbers"].duplicate()
	made._over = data["over"]
	return made


## The whole state as plain data, as a copy.
func to_data() -> Dictionary:
	return {"list": all_traits(), "last_numbers": _last_number.duplicate(), "over": _over}


# --- Reading ---


## Every trait in every state: Skills, Resources, Traditions, then Characters,
## each in the order they were gained.
func all_traits() -> Array:
	var found := []
	for kind: String in _by_kind:
		found.append_array(_by_kind[kind].duplicate(true))
	return found


## A copy of one trait, or an empty dictionary if no trait has that id.
func get_trait(id: String) -> Dictionary:
	return _find(id).duplicate(true)


## True once the wizard has died or end_game() was called. status(), offer() and
## can_die_of_age() still describe the traits then, but nothing can change, unless the
## Heir becomes the wizard.
func is_over() -> bool:
	return _over


## The ids of the Characters who can be declared dead of age.
func can_die_of_age() -> Array:
	return _ids(_by_kind["character"].filter(_may_die_of_age))


## A copy of the Character who is the Heir and living, or an empty dictionary.
func living_heir() -> Dictionary:
	return _living_heir().duplicate(true)


## How many Traditions are held, checked ones included.
func traditions_held() -> int:
	return _by_kind["tradition"].filter(_is_held).size()


# --- Steps ---


## "ready", "skipped" or "death": what carrying out the step now would come to.
## "" if the step is not a trait step.
func status(step: Dictionary) -> String:
	var kind: String = step["kind"]
	if not STEP_KINDS.has(kind):
		return ""
	if COSTS.has(kind) and offer(step).is_empty():
		# With a stationary Resource held there is always something to offer, so
		# an empty offer for this filter means that none is held.
		return "skipped" if step.get("stationary", false) else "death"
	if kind in ["uncheck", "lose_tradition"] and offer(step).is_empty():
		return "skipped"
	return "ready"


## The traits the player may pick for the step, each as {"id", "action",
## "substitute"}. Empty if there is nothing to pick.
func offer(step: Dictionary) -> Array:
	var kind: String = step["kind"]
	if COSTS.has(kind):
		return _cost_offer(step)
	var options := []
	match kind:
		"uncheck":
			for trait_kind: String in ["skill", "tradition"]:
				if step["traits"].has(trait_kind):
					var checked: Array = _by_kind[trait_kind].filter(_is_checked)
					_add_options(options, _fitting(checked, step), "uncheck", false)
		"lose_tradition":
			_add_options(options, _by_kind["tradition"].filter(_is_held), "lose", false)
		"kill_character":
			_add_options(options, _living_who_fit(step), "kill", false)
	return options


## True if the answer to the step has to describe a new trait: for every gain,
## for a Character who must be created, and for a kill when nobody fits.
func needs_new_trait(step: Dictionary) -> bool:
	match step["kind"]:
		"gain_skill", "gain_resource", "gain_tradition":
			return true
		"create_character":
			return not step.get("if_none_fits", false) or _living_who_fit(step).is_empty()
		"kill_character":
			return _living_who_fit(step).is_empty()
	return false


## Carries out the step. The answer is ignored where nothing is asked. After an
## error nothing has changed. A "create if none fits" step that finds somebody is
## "done" with an empty id, action and type.
func carry_out(step: Dictionary, answer: Dictionary = {}) -> Dictionary:
	if _over:
		return _error("game_over")
	match status(step):
		"":
			return _error("bad_value")
		"skipped":
			return {"result": "skipped", "step_kind": step["kind"]}
		"death":
			_over = true
			return {"result": "death", "cause": _cause(step)}
	if needs_new_trait(step):
		return _add_trait(step, answer)
	if step["kind"] == "create_character":
		return {"result": "done", "id": "", "action": "", "type": ""}
	return _apply_pick(step, answer)


## The player's own decision that an old Mundane Character has died. Not a step.
func declare_dead_of_age(id: String) -> Dictionary:
	if _over:
		return _error("game_over")
	var found := _find(id)
	if found.is_empty():
		return _error("unknown_id")
	if found["kind"] != "character" or not _may_die_of_age(found):
		return _error("not_legal")
	found["alive"] = false
	found["death_cause"] = "age"
	return _done(found, "age")


## The living Heir takes over: they are the wizard now and nobody is the Heir. Changes
## are accepted again if a death had ended them. "not_legal" if there is no living Heir.
func make_heir_the_wizard() -> Dictionary:
	var heir := _living_heir()
	if heir.is_empty():
		return _error("not_legal")
	heir["became_wizard"] = true
	heir["is_heir"] = false
	_over = false
	return {"result": "done", "id": heir["id"], "name": heir["name"]}


## Loses every held Skill at once. Whether each was checked stays as it was.
func lose_all_skills() -> Dictionary:
	if _over:
		return _error("game_over")
	var held: Array = _by_kind["skill"].filter(_is_held)
	for skill: Dictionary in held:
		skill["lost"] = true
	return {"result": "done", "ids": _ids(held)}


## Refuses every later change, until an Heir becomes the wizard. For endings that are decided outside this class,
## such as a choice in which no cost can be paid.
func end_game() -> void:
	_over = true


# --- Costs ---


func _cost_offer(step: Dictionary) -> Array:
	var kind: String = step["kind"]
	var skills: Array = _by_kind["skill"].filter(_is_held if kind == "lose_skill" else _is_unchecked)
	var skill_action := "lose" if kind == "lose_skill" else "check"
	var resources: Array = _by_kind["resource"].filter(_is_held)
	var traditions: Array = _by_kind["tradition"].filter(_is_unchecked)
	var options := []

	if step.get("stationary", false):
		# Other Resources can never pay this one, not even as a substitute.
		resources = resources.filter(func(item: Dictionary) -> bool: return item["stationary"])
		if resources.is_empty():
			return options

	# First offer: what the step asks for.
	if kind == "lose_resource":
		_add_options(options, _fitting(resources, step), "lose", false)
	else:
		_add_options(options, _fitting(skills, step), skill_action, false)
	if not options.is_empty():
		if kind != "lose_skill":
			_add_options(options, traditions, "check", true)
		return options

	# Substitute offer: anything of either type.
	_add_options(options, skills, skill_action, true)
	_add_options(options, resources, "lose", true)
	_add_options(options, traditions, "check", true)
	return options


func _cause(step: Dictionary) -> Dictionary:
	var filters := {}
	for field: String in ["type", "stationary"]:
		if step.has(field):
			filters[field] = step[field]
	return {"reason": "unpaid_cost", "step_kind": step["kind"], "filters": filters}


# --- Changes ---


func _apply_pick(step: Dictionary, answer: Dictionary) -> Dictionary:
	var found := _find(answer.get("id"))
	if found.is_empty():
		return _error("unknown_id")
	for option: Dictionary in offer(step):
		if option["id"] != found["id"]:
			continue
		match option["action"]:
			"check":
				found["checked"] = true
			"uncheck":
				found["checked"] = false
			"lose":
				found["lost"] = true
			"kill":
				_kill(found)
		return _done(found, option["action"])
	return _error("not_legal")


func _add_trait(step: Dictionary, answer: Dictionary) -> Dictionary:
	var to_be_killed: bool = step["kind"] == "kill_character"
	if to_be_killed and answer.has("id"):
		# Nobody fits, so whoever was picked is not in the offer.
		return _error("unknown_id" if _find(answer["id"]).is_empty() else "not_legal")

	var kind: String = _GAINS.get(step["kind"], "character")
	var given_name: Variant = answer.get("name", "")
	if not given_name is String:
		return _error("bad_value")
	var fields := {"name": given_name.strip_edges()}
	if fields["name"].length() < _limits["TRAIT_NAME_MIN_LENGTH"]:
		return _error("empty_name")
	if fields["name"].length() > _limits["TRAIT_NAME_MAX_LENGTH"]:
		return _error("name_too_long")

	var fixed_type: String = "magical" if kind == "tradition" else step.get("type", "")
	fields["type"] = _settle(answer.get("type"), fixed_type, TYPES)
	if fields["type"] == "":
		return _error("bad_value")
	if kind == "character":
		fields["disposition"] = _settle(
				answer.get("disposition"), step.get("disposition", ""), DISPOSITIONS)
		if fields["disposition"] == "":
			return _error("bad_value")
		var is_heir: Variant = answer.get("is_heir", false)
		if not is_heir is bool:
			return _error("bad_value")
		if is_heir and (to_be_killed or fields["type"] != "magical"):
			return _error("bad_value")
		fields["is_heir"] = is_heir
	elif kind == "resource":
		fields["stationary"] = answer.get("stationary", false)
		if not fields["stationary"] is bool:
			return _error("bad_value")

	# Nothing can be refused from here on.
	if fields.get("is_heir", false):
		for other: Dictionary in _by_kind["character"]:
			other["is_heir"] = false
	var added := _new_trait(kind, _next_id(kind), fields)
	_by_kind[kind].append(added)
	if to_be_killed:
		_kill(added)
		return _done(added, "kill")
	return _done(added, "create" if kind == "character" else "gain")


func _kill(character: Dictionary) -> void:
	character["alive"] = false
	character["death_cause"] = "killed"


## The value a new trait gets where the step may fix it: "" if it is missing, not
## allowed, or not the one the step fixes.
func _settle(given: Variant, fixed: String, allowed: Array) -> String:
	if given == null:
		return fixed
	if not allowed.has(given) or (fixed != "" and given != fixed):
		return ""
	return given


## A full trait record. Fields left out of `fields` get their start values.
func _new_trait(kind: String, id: String, fields: Dictionary) -> Dictionary:
	var made := {
		"id": id,
		"name": fields["name"],
		"kind": kind,
		"type": "magical" if kind == "tradition" else fields["type"],
	}
	match kind:
		"skill":
			made["checked"] = false
			made["lost"] = false
		"resource":
			made["lost"] = false
			made["stationary"] = fields.get("stationary", false)
		"tradition":
			made["checked"] = false
			made["lost"] = false
			made["linked_id"] = fields.get("linked_id", "")
		"character":
			made["disposition"] = fields["disposition"]
			made["alive"] = true
			made["death_cause"] = ""
			made["is_heir"] = fields.get("is_heir", false)
			made["became_wizard"] = false
	return made


func _next_id(kind: String) -> String:
	var id := ""
	while id == "" or not _find(id).is_empty():
		_last_number[kind] += 1
		id = "%s_%d" % [kind, _last_number[kind]]
	return id


# --- Looking things up ---


## The trait itself, not a copy; empty if there is none.
func _find(id: Variant) -> Dictionary:
	if id is String:
		for kind: String in _by_kind:
			for item: Dictionary in _by_kind[kind]:
				if item["id"] == id:
					return item
	return {}


## The Heir who could take over, not a copy; empty if there is none.
func _living_heir() -> Dictionary:
	for character: Dictionary in _by_kind["character"]:
		if character["is_heir"] and _is_living(character):
			return character
	return {}


func _living_who_fit(step: Dictionary) -> Array:
	return _fitting(_by_kind["character"].filter(_is_living), step)


## Those of the given traits that have the type and disposition the step asks for.
func _fitting(items: Array, step: Dictionary) -> Array:
	return items.filter(func(item: Dictionary) -> bool:
		for field: String in ["type", "disposition"]:
			if step.has(field) and item.get(field) != step[field]:
				return false
		return true)


func _is_held(item: Dictionary) -> bool:
	return not item["lost"]


func _is_unchecked(item: Dictionary) -> bool:
	return not item["lost"] and not item["checked"]


func _is_checked(item: Dictionary) -> bool:
	return not item["lost"] and item["checked"]


func _is_living(character: Dictionary) -> bool:
	return character["alive"] and not character["became_wizard"]


func _may_die_of_age(character: Dictionary) -> bool:
	return _is_living(character) and character["type"] == "mundane"


func _ids(items: Array) -> Array:
	return items.map(func(item: Dictionary) -> String: return item["id"])


func _add_options(options: Array, items: Array, action: String, substitute: bool) -> void:
	for id: String in _ids(items):
		options.append({"id": id, "action": action, "substitute": substitute})


# --- Results ---


func _done(item: Dictionary, action: String) -> Dictionary:
	return {"result": "done", "id": item["id"], "action": action, "type": item["type"]}


func _error(code: String) -> Dictionary:
	return {"result": "error", "error": code}
