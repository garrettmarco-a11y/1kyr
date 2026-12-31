class_name SaveCheckForms
extends RefCounted
## What each object in a save looks like: its fields, their types and the fixed
## words, in version 2. The tables are in hub/specs/save-and-resume.md, 2.2 to 2.8, in
## the specs named there, and in hub/specs/succession.md, 9.1. What one part says about
## another is in save_check.gd.
##
## A form is a text:
##   text, number, bool, object, list, null
##   count                a number from 0 on
##   positive             a number from 1 on
##   written              a text that is not only white space
##   nothing              {}
##   succession step      a number from 2 to 5
##   int64                a whole number of 64 bits, written as text (4.3)
##   a name in WORDS      one of those words
##   a name in SHAPES     an object with exactly those fields. "?" after a field
##                        means that it may be left out; the field "..." means that
##                        fields that are not named are let through
##   a name in KINDS      an object whose shape is "<name> <word>", with the word it
##                        has in the field given there
##   null or <form>, blank or <form>, empty or <form>
##                        null, "" or {} will do as well
##   list of <form>, some <form>
##                        a list of these; for "some" it may not be empty

const INT64_FORM := "\\A(-?)(0|[1-9][0-9]*)\\z"
const INT64_MAX := "9223372036854775807"
const INT64_MIN_DIGITS := "9223372036854775808"

const _STEP_KINDS := [
	"check_skill", "uncheck", "gain_skill", "lose_skill", "gain_resource", "lose_resource",
	"gain_tradition", "lose_tradition", "create_character", "kill_character",
	"create_entry", "lose_entry", "move_entry", "regain_entry", "lose_container",
	"choice", "optional", "condition", "die",
]

const WORDS := {
	"no text": [""],
	"trait type": ["mundane", "magical"],
	"disposition": ["friendly", "neutral", "hostile"],
	"trait kind": ["skill", "resource", "tradition", "character"],
	"gained kind": ["skill", "resource", "tradition"],
	"linked kind": ["character", "skill", "resource"],
	"unchecked kind": ["skill", "tradition"],
	"entry kind": ["experiment", "encounter"],
	"container kind": ["project", "relationship"],
	"entry source": ["active", "archived"],
	"condition": [
		"project_completed", "magical_character_killed", "more_relationships_than_experiments",
	],
	"step kind": _STEP_KINDS,
	"asking step kind": _STEP_KINDS + ["closing_entry", "succession"],
	"reported step kind": _STEP_KINDS + ["closing_entry"],
	"succession stage": [
		"skills", "encounters", "keep_project", "experiment", "fit_before_price", "price",
		"fit_after_price",
	],
	"yes or no": ["yes", "no"],
	"game state": ["ready_to_roll", "answering", "game_over"],
	"container state": ["active", "completed", "lost"],
	"entry state": ["pending", "active", "archived", "completed", "lost"],
	"death cause": ["killed", "age"],
	"lost relationship": ["last_relationship_lost"],
	"container question": [
		"choose_entry_kind", "write_entry", "give_up_container", "save_entry", "drop_archived",
		"choose_entry", "place_entry", "keep_project",
	],
	"end reason": [
		"unpaid_cost", "last_relationship_lost", "prompt_limit", "no_entries_left", "prompt_death",
		"no_slot_to_lose",
	],
	"unpaid": ["unpaid_cost"],
	"cost action": ["check", "lose"],
	"pick action": ["uncheck", "lose", "kill"],
	"trait action": ["check", "uncheck", "lose", "kill", "create", "gain", "age"],
	"entry change": ["placed", "moved", "regained", "lost", "saved"],
	"container change": ["given_up", "completed", "lost"],
	"wizard change": ["died", "took_over"],
	"step result": ["done", "skipped", "died"],
	"succession price": ["tradition", "slot", "none"],
}

const KINDS := {
	"save": "phase",
	"trait": "kind",
	"step": "kind",
	"request": "kind",
	"event": "event",
	"creation step": "kind",
	"container answer": "result",
	"death": "reason",
}

const SHAPES := {
	# 2.2
	"save creation": {
		"phase": "text", "pack": "pack", "limits": "limits", "random": "random",
		"draft": "object", "wizard": "null", "game": "null", "screen": "creation screen",
	},
	"save game": {
		"phase": "text", "pack": "pack", "limits": "limits", "random": "random",
		"draft": "null", "wizard": "wizard", "game": "game", "screen": "game screen",
	},
	"pack": {
		"name": "text", "wraps": "bool", "prompt_limit": "null or number", "prompts": "some any",
		"wizard": "object", "creation": "null or object",
		"succession": "null or succession data",
	},
	"random": {"seed": "int64", "state": "int64"},

	# 2.3
	"limits": {
		"TRAIT_NAME_MIN_LENGTH": "number", "TRAIT_NAME_MAX_LENGTH": "number",
		"MAX_ACTIVE_CONTAINERS": "number", "MAX_ENTRIES_PER_CONTAINER": "number",
		"MAX_ARCHIVE_ENTRIES": "number", "COMPLETION_UNCHECKS": "number",
		"MIN_LINE_SLOTS": "number",
		"CONTAINER_NAME_MIN_LENGTH": "number", "CONTAINER_NAME_MAX_LENGTH": "number",
		"ENTRY_TEXT_MIN_LENGTH": "number", "ENTRY_TEXT_MAX_LENGTH": "number",
		"CONCEPT_MIN_LENGTH": "number", "CONCEPT_MAX_LENGTH": "number",
		"FORWARD_DIE_SIDES": "number", "BACK_DIE_SIDES": "number",
	},

	# 2.4
	"game": {
		"state": "game state", "request": "empty or request", "count": "count",
		"history": "list of history line", "ending": "empty or ending", "visit": "visit",
		"lists": "list of step list", "step": "empty or step", "asked": "bool",
		"completion": "completion", "movement": "movement", "traits": "traits",
		"containers": "containers", "line": "some wizard of the line",
		"succession": "empty or succession",
	},
	"history line": {
		"turn": "count", "prompt": "count", "entry": "count", "id": "text",
		"kind": "entry kind", "text": "text", "wizard": "positive",
	},
	"wizard of the line": {"name": "text", "character_id": "text", "death": "empty or death"},
	"death unpaid_cost": {
		"reason": "text", "cause": "cause", "prompt": "count", "entry": "count", "turn": "count",
	},
	"death prompt_death": {
		"reason": "text", "cause": "nothing", "prompt": "count", "entry": "count", "turn": "count",
	},
	"succession": {
		"stage": "succession stage", "number": "positive", "traditions_held": "count",
		"margin_at_death": "number", "goes_on": "bool", "project_completed": "bool",
	},
	"ending": {
		"reason": "end reason", "cause": "empty or cause", "prompt": "count", "entry": "count",
		"count": "count",
	},
	"cause": {
		"reason": "unpaid", "step_kind": "step kind", "filters": "filters",
		"costs?": "list of step",
	},
	"filters": {"type?": "trait type", "stationary?": "bool"},
	"visit": {
		"entry": "count", "position": "count", "closing": "bool", "entry_created": "bool",
		"project_completed": "bool", "magical_character_killed": "bool",
		"margin_ignored": "number",
	},
	"step list": {
		"step": "empty or step", "steps": "list of step", "at": "count", "picks_left": "count",
		"asked": "bool",
	},
	"completion": {
		"project_id": "text", "unchecks_left": "count", "then": "empty or container answer",
	},
	# A result of Containers. Its question gets a "step" only when it is asked.
	"container answer done": {
		"result": "text", "entries": "list of text", "containers": "list of text",
		"completed_projects": "list of text", "just_completed": "list of text",
	},
	"container answer skipped": {
		"result": "text", "entries": "list of text", "containers": "list of text",
		"completed_projects": "list of text", "just_completed": "list of text",
	},
	"container answer question": {
		"result": "text", "entries": "list of text", "containers": "list of text",
		"completed_projects": "list of text", "just_completed": "list of text",
		"question": "request",
	},
	"container answer game_over": {
		"result": "text", "entries": "list of text", "containers": "list of text",
		"completed_projects": "list of text", "just_completed": "list of text",
		"reason": "lost relationship",
	},

	# 2.5
	"movement": {"marker": "count", "used": "list of count"},

	# 2.6
	"traits": {"list": "list of trait", "last_numbers": "last numbers", "over": "bool"},
	"last numbers": {
		"skill": "count", "resource": "count", "tradition": "count", "character": "count",
	},
	"trait skill": {
		"id": "text", "name": "text", "kind": "text", "type": "trait type", "checked": "bool",
		"lost": "bool",
	},
	"trait resource": {
		"id": "text", "name": "text", "kind": "text", "type": "trait type", "lost": "bool",
		"stationary": "bool",
	},
	"trait tradition": {
		"id": "text", "name": "text", "kind": "text", "type": "trait type", "checked": "bool",
		"lost": "bool", "linked_id": "text",
	},
	"trait character": {
		"id": "text", "name": "text", "kind": "text", "type": "trait type",
		"disposition": "disposition", "alive": "bool", "death_cause": "blank or death cause",
		"is_heir": "bool", "became_wizard": "bool",
	},

	# 2.7
	"containers": {
		"containers": "list of container", "entries": "list of entry", "archive": "list of text",
		"over_reason": "blank or lost relationship", "asking": "blank or container question",
		"step": "empty or step", "entry_kind": "blank or entry kind", "entry_id": "text",
		"giving_up": "text", "saving": "text", "moved": "list of text",
		"changed_entries": "list of text", "changed_containers": "list of text",
		"completed": "list of text", "just_completed": "list of text",
		"slots": "positive",
	},
	"container": {
		"id": "text", "name": "text", "kind": "container kind", "entries": "list of text",
		"state": "container state",
	},
	"entry": {
		"id": "text", "text": "text", "kind": "entry kind", "state": "entry state",
		"container_id": "text",
	},

	# 2.8
	"creation screen": {"reread_entries": "bool"},
	"game screen": {
		"roll": "empty or roll", "visit_events": "list of event", "last_events": "list of event",
	},
	"roll": {
		"error": "no text", "forward_die": "number", "back_die": "number", "move": "number",
		"from": "count", "prompt": "count", "entry": "count", "passed": "list of count",
		"stopped_at_first": "bool", "went_past_last": "bool", "no_entries_left": "bool",
	},

	# The events at the top of game.gd.
	"event trait": {"event": "text", "id": "text", "action": "trait action"},
	"event entry": {"event": "text", "id": "text", "change": "entry change"},
	"event container": {"event": "text", "id": "text", "change": "container change"},
	"event step": {
		"event": "text", "step": "count", "step_kind": "reported step kind",
		"result": "step result", "inner": "bool", "declined": "bool", "asked": "bool",
		"written": "empty or step",
	},
	"event wizard": {"event": "text", "number": "positive", "change": "wizard change"},
	"event slots": {"event": "text", "slots": "positive"},
	# play-screen.md, section 21. No game gives it yet.
	"event succession_over": {
		"event": "text", "price": "succession price", "steps_left": "bool",
	},

	# The requests of prompts-and-movement.md, 10.1 and 10.2. The fields that one has
	# only in a succession (succession.md, 5.1) may be left out here; save_check.gd
	# says when they must be there.
	"request choose_option": {
		"kind": "text", "step_kind": "asking step kind", "step?": "count",
		"options": "list of numbered option", "picks_left": "count",
	},
	"request accept_optional": {
		"kind": "text", "step_kind": "asking step kind", "step?": "count",
		"options": "list of yes or no", "step_kinds": "list of step kind",
	},
	"request pay_cost": {
		"kind": "text", "step_kind": "asking step kind", "step?": "count",
		"options": "list of cost option",
	},
	"request choose_trait": {
		"kind": "text", "step_kind": "asking step kind", "step?": "count",
		"succession_step?": "succession step", "number?": "positive", "total?": "positive",
		"options": "list of trait option",
	},
	"request uncheck_after_completion": {
		"kind": "text", "step_kind": "asking step kind", "step?": "count",
		"succession_step?": "succession step", "number?": "positive", "total?": "positive",
		"options": "list of text", "project_id": "text",
	},
	"request create_trait": {
		"kind": "text", "step_kind": "asking step kind", "step?": "count",
		"succession_step?": "succession step", "number?": "positive", "total?": "positive",
		"options": "list of text", "trait_kind": "gained kind", "type": "blank or trait type",
	},
	"request create_character": {
		"kind": "text", "step_kind": "asking step kind", "step?": "count",
		"options": "list of text", "type": "blank or trait type",
		"disposition": "blank or disposition", "to_be_killed": "bool", "may_be_heir": "bool",
	},
	"request choose_entry_kind": {
		"kind": "text", "step_kind": "asking step kind", "step?": "count",
		"options": "list of entry kind",
	},
	"request write_entry": {
		"kind": "text", "step_kind": "asking step kind", "step?": "count",
		"succession_step?": "succession step", "number?": "positive", "total?": "positive",
		"options": "list of text", "entry_kind": "entry kind",
	},
	"request give_up_container": {
		"kind": "text", "step_kind": "asking step kind", "step?": "count",
		"succession_step?": "succession step", "number?": "positive", "total?": "positive",
		"options": "list of container option", "no_room": "bool", "entry_id?": "text",
		"too_many?": "positive",
	},
	"request keep_project": {
		"kind": "text", "step_kind": "asking step kind", "step?": "count",
		"succession_step?": "succession step", "number?": "positive", "total?": "positive",
		"options": "list of text",
	},
	"request save_entry": {
		"kind": "text", "step_kind": "asking step kind", "step?": "count",
		"succession_step?": "succession step", "number?": "positive", "total?": "positive",
		"options": "list of text", "container_id": "text",
	},
	"request drop_archived": {
		"kind": "text", "step_kind": "asking step kind", "step?": "count",
		"succession_step?": "succession step", "number?": "positive", "total?": "positive",
		"options": "list of text", "entry_id": "text",
	},
	"request choose_entry": {
		"kind": "text", "step_kind": "asking step kind", "step?": "count",
		"options": "list of text", "moves_left?": "count",
	},
	"request place_entry": {
		"kind": "text", "step_kind": "asking step kind", "step?": "count",
		"succession_step?": "succession step", "number?": "positive", "total?": "positive",
		"options": "list of text", "entry_id": "text",
	},
	"numbered option": {"number": "count", "step_kinds": "list of step kind"},
	"cost option": {"id": "text", "action": "cost action", "substitute": "bool"},
	"trait option": {"id": "text", "action": "pick action"},
	"container option": {"id": "text", "ends_game": "bool"},

	# The steps of prompt-pack-format.md, 5 and 6.
	"step check_skill": {"kind": "text", "type?": "trait type"},
	"step uncheck": {"kind": "text", "traits": "some unchecked kind", "type?": "trait type"},
	"step gain_skill": {"kind": "text", "type?": "trait type"},
	"step lose_skill": {"kind": "text", "type?": "trait type"},
	"step gain_resource": {"kind": "text", "type?": "trait type"},
	"step lose_resource": {"kind": "text", "type?": "trait type", "stationary?": "bool"},
	"step gain_tradition": {"kind": "text"},
	"step lose_tradition": {"kind": "text"},
	"step create_character": {
		"kind": "text", "type?": "trait type", "disposition?": "disposition",
		"if_none_fits?": "bool",
	},
	"step kill_character": {
		"kind": "text", "type?": "trait type", "disposition?": "disposition",
	},
	"step create_entry": {"kind": "text", "entry_kind?": "entry kind"},
	"step lose_entry": {"kind": "text", "entry_kind?": "entry kind"},
	"step move_entry": {
		"kind": "text", "entry_kind": "entry kind", "from": "some entry source",
		"up_to?": "count",
	},
	"step regain_entry": {"kind": "text", "entry_kind": "entry kind"},
	"step lose_container": {"kind": "text", "container_kind?": "container kind"},
	"step choice": {"kind": "text", "pick": "count", "options": "some some step"},
	"step optional": {"kind": "text", "steps": "some step"},
	"step condition": {"kind": "text", "when": "condition", "steps": "some step"},
	"step die": {"kind": "text"},

	# The wizard: only what a game and the record sheet read of it.
	"wizard": {
		"name?": "text", "concept": "text", "characters": "list of starting character",
		"skills": "list of starting skill", "resources": "list of starting resource",
		"traditions": "list of starting tradition",
		"relationships": "list of starting container",
		"projects": "list of starting container", "...": "",
	},
	"starting character": {
		"id": "text", "name": "text", "type": "trait type", "disposition": "disposition",
		"description?": "text", "is_heir?": "bool", "...": "",
	},
	"starting skill": {"id": "text", "name": "text", "type": "trait type", "...": ""},
	"starting resource": {
		"id": "text", "name": "text", "type": "trait type", "stationary?": "bool", "...": "",
	},
	"starting tradition": {"id": "text", "name": "text", "linked_id?": "text", "...": ""},
	"starting container": {
		"id": "text", "name": "text", "entries": "list of starting entry", "...": "",
	},
	"starting entry": {"id": "text", "text": "text", "...": ""},

	# The pack's creation data: only what Creation needs to be made from it.
	"creation data": {"steps": "list of creation step", "...": ""},
	"creation step name": {"text": "text", "...": ""},
	"creation step concept": {"text": "text", "...": ""},
	"creation step characters": {"text": "text", "ask": "list of question group", "...": ""},
	"creation step skills": {"text": "text", "ask": "list of question group", "...": ""},
	"creation step resources": {"text": "text", "ask": "list of question group", "...": ""},
	"creation step tradition": {
		"text": "text", "linked_text": "text", "linked_kinds": "list of linked kind", "...": "",
	},
	"creation step entries": {"text": "text", "ask": "list of question group", "...": ""},
	"question group": {
		"count": "count", "type?": "trait type", "is_heir?": "bool", "entry_kind?": "entry kind",
		"...": "",
	},

	# The pack's succession data, whole (succession.md, 4.1 and 4.3).
	"succession data": {
		"text": "text", "skills": "succession skills", "encounters": "some succession encounter",
		"experiment": "succession experiment",
	},
	"succession skills": {"text": "text", "ask": "some succession group"},
	"succession group": {"count": "positive", "type?": "trait type"},
	"succession encounter": {"text": "written"},
	"succession experiment": {"text": "text"},

	# The pack's prompts: only what the used entries are compared with.
	"prompt": {"entries": "list", "...": ""},
}


static func fits(value: Variant, form: String) -> bool:
	if WORDS.has(form):
		return value is String and WORDS[form].has(value)
	if SHAPES.has(form):
		return value is Dictionary and _has_shape(value, SHAPES[form])
	if KINDS.has(form):
		if not value is Dictionary:
			return false
		var kind: Variant = value.get(KINDS[form])
		return kind is String and SHAPES.has(form + " " + kind) \
				and _has_shape(value, SHAPES[form + " " + kind])
	match form:
		"any":
			return true
		"null":
			return value == null
		"text":
			return value is String
		"number":
			return value is int
		"count":
			return value is int and value >= 0
		"positive":
			return value is int and value >= 1
		"succession step":
			return value is int and value >= 2 and value <= 5
		"written":
			return value is String and value.strip_edges() != ""
		"nothing":
			return value is Dictionary and value.is_empty()
		"bool":
			return value is bool
		"object":
			return value is Dictionary
		"list":
			return value is Array
		"int64":
			return value is String and _is_int64(value)
	if form.begins_with("null or "):
		return value == null or fits(value, form.trim_prefix("null or "))
	if form.begins_with("blank or "):
		return value is String and (value == "" or fits(value, form.trim_prefix("blank or ")))
	if form.begins_with("empty or "):
		return value is Dictionary and (value.is_empty() or fits(value, form.trim_prefix("empty or ")))
	if form.begins_with("list of "):
		return value is Array and _all_fit(value, form.trim_prefix("list of "))
	if form.begins_with("some "):
		return value is Array and not value.is_empty() and _all_fit(value, form.trim_prefix("some "))
	assert(false, "no such form: " + form)
	return false


static func _all_fit(list: Array, form: String) -> bool:
	for item: Variant in list:
		if not fits(item, form):
			return false
	return true


static func _has_shape(data: Dictionary, shape: Dictionary) -> bool:
	var known := 0
	for key: String in shape:
		if key == "...":
			continue
		var field := key.trim_suffix("?")
		if data.has(field):
			known += 1
			if not fits(data[field], shape[key]):
				return false
		elif field == key:
			return false
	return known == data.size() or shape.has("...")


## Compares digits, because a number out of range cannot be made an int.
static func _is_int64(text: String) -> bool:
	var parts := RegEx.create_from_string(INT64_FORM).search(text)
	if parts == null or text == "-0":
		return false
	var digits := parts.get_string(2)
	var largest := INT64_MAX if parts.get_string(1) == "" else INT64_MIN_DIGITS
	return digits.length() < largest.length() \
			or (digits.length() == largest.length() and digits <= largest)
