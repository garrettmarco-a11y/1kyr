extends RefCounted
## What the tests of creation share: the Ritual creation data of section 3.2 of
## hub/specs/wizard-creation.md as the loader gives it, the whole creation of
## section 12, and a creation under test. There are no tests in this file.

const CreationScript := preload("res://scripts/sim/creation.gd")

const LIMITS := {
	"TRAIT_NAME_MIN_LENGTH": 1,
	"TRAIT_NAME_MAX_LENGTH": 80,
	"CONTAINER_NAME_MIN_LENGTH": 1,
	"CONTAINER_NAME_MAX_LENGTH": 80,
	"ENTRY_TEXT_MIN_LENGTH": 1,
	"ENTRY_TEXT_MAX_LENGTH": 500,
	"CONCEPT_MIN_LENGTH": 1,
	"CONCEPT_MAX_LENGTH": 1500,
}

const RITUAL := {
	"steps": [
		{"kind": "name", "text": ""},
		{
			"kind": "concept",
			"text": "Come up with a general idea of who your character is, when and where they live, and how they interact with the arcane mysteries of the world. A short sentence or three for each of these should be sufficient to create your Background.\n\nDon't forget to focus on the person and their life, not just the magic. Is there a distinct threshold crossed from the Mundane to the Magical? Did they want or expect their exaltation, or is it a curse?\n\nChoose a locale and point in time you're familiar with or are willing to research sufficiently.",
		},
		{
			"kind": "characters",
			"text": "These characters should be your Wizard's most important connections in their life. While these characters will be integral to your character at the onset, they will inevitably stand in your way of magical knowledge, so expect them to die or fall to the sands of time.",
			"ask": [
				{"count": 2, "type": "mundane"},
				{"count": 1, "type": "magical", "is_heir": true},
			],
		},
		{
			"kind": "skills",
			"text": "These can represent mundane abilities or magical spells and abilities.",
			"ask": [{"count": 3}],
		},
		{
			"kind": "resources",
			"text": "These can represent mundane riches and magical treasures.",
			"ask": [{"count": 3}],
		},
		{
			"kind": "tradition",
			"text": "This represents the flavor of your wizard's magical heritage and the power that might be passed on to their heir.",
			"linked_text": "Along with the tradition, create a Magical Character, Resource, or Skill.",
			"linked_kinds": ["character", "skill", "resource"],
		},
		{
			"kind": "entries",
			"text": "Use strong verbs and concrete details; a semicolon is useful for more complicated responses -- and em dashes give you additional room for the truly epic answers.",
			"ask": [
				{"count": 1, "entry_kind": "encounter"},
				{"count": 3},
			],
		},
	],
}

const IDS := [
	"name", "concept", "character_1", "character_2", "character_3",
	"skill_1", "skill_2", "skill_3", "resource_1", "resource_2", "resource_3",
	"tradition", "linked", "entry_1", "entry_2", "entry_3", "entry_4",
]

const CONCEPT := "Ines keeps the night ferry office in a Baltic harbour town, 1911.\nShe learned to read from tide tables; one night the numbers answered."

## The first draft shown in section 12, after row 8.
const DRAFT_ROW_8 := {
	"open": "skill_3",
	"answers": {
		"name": {"name": "Ines Marlow"},
		"concept": {"text": CONCEPT},
		"character_1": {"name": "Tomas Reik", "type": "mundane", "disposition": "friendly"},
		"character_2": {"name": "Widow Halloran", "type": "mundane", "disposition": "hostile"},
		"character_3": {"name": "Pim", "type": "magical", "disposition": "neutral"},
		"skill_1": {"name": "Read the Tide Tables", "type": "mundane"},
		"skill_2": {"name": "Lie to Inspectors", "type": "mundane"},
	},
}

## The second draft shown in section 12, after row 22.
const DRAFT_ROW_22 := {
	"open": "review",
	"answers": {
		"name": {"name": "Ines Marlow"},
		"concept": {"text": CONCEPT},
		"character_1": {"name": "Tomas Reik", "type": "mundane", "disposition": "friendly"},
		"character_2": {"name": "Widow Halloran", "type": "mundane", "disposition": "hostile"},
		"character_3": {"name": "Pim", "type": "magical", "disposition": "neutral"},
		"skill_1": {"name": "Read the Tide Tables", "type": "mundane"},
		"skill_2": {"name": "Lie to Inspectors", "type": "mundane"},
		"skill_3": {"name": "Call Fog", "type": "magical"},
		"resource_1": {"name": "The Ferry Office", "type": "mundane", "stationary": true},
		"resource_2": {"name": "A Brass Key", "type": "mundane", "stationary": false},
		"resource_3": {"name": "A Jar of Still Water", "type": "magical", "stationary": false},
		"tradition": {"name": "Tidal Arithmetic"},
		"linked": {"kind": "character", "name": "The Drowned Clerk", "type": "magical", "disposition": "hostile"},
		"entry_1": {"kind": "encounter", "text": "Tomas brings me coffee at four; I hide the wet numbers under my sleeve.", "container_name": "The Night Shift"},
		"entry_2": {"kind": "experiment", "text": "The Drowned Clerk and I add the tide tables backwards until the harbour bell rings \"once\".", "container_name": "Make the Sums Hold"},
		"entry_3": {"kind": "encounter", "text": "Widow Halloran counts my lamps aloud from her window; I wave with the wrong hand.", "container_name": "Harbour Street"},
		"entry_4": {"kind": "experiment", "text": "Pim and I call fog into the jar; it knocks to be let out.", "container_name": "What the Fog Wants"},
	},
}

const WIZARD := {
	"name": "Ines Marlow",
	"concept": CONCEPT,
	"characters": [
		{"id": "character_1", "name": "Tomas Reik", "description": "", "type": "mundane", "disposition": "friendly", "is_heir": false},
		{"id": "character_2", "name": "Widow Halloran", "description": "", "type": "mundane", "disposition": "hostile", "is_heir": false},
		{"id": "character_3", "name": "Pim", "description": "", "type": "magical", "disposition": "neutral", "is_heir": true},
		{"id": "character_4", "name": "The Drowned Clerk", "description": "", "type": "magical", "disposition": "hostile", "is_heir": false},
	],
	"skills": [
		{"id": "skill_1", "name": "Read the Tide Tables", "type": "mundane"},
		{"id": "skill_2", "name": "Lie to Inspectors", "type": "mundane"},
		{"id": "skill_3", "name": "Call Fog", "type": "magical"},
	],
	"resources": [
		{"id": "resource_1", "name": "The Ferry Office", "type": "mundane", "stationary": true},
		{"id": "resource_2", "name": "A Brass Key", "type": "mundane", "stationary": false},
		{"id": "resource_3", "name": "A Jar of Still Water", "type": "magical", "stationary": false},
	],
	"traditions": [
		{"id": "tradition_1", "name": "Tidal Arithmetic", "linked_id": "character_4"},
	],
	"relationships": [
		{"id": "relationship_1", "name": "The Night Shift", "entries": [
			{"id": "encounter_1", "text": "Tomas brings me coffee at four; I hide the wet numbers under my sleeve."},
		]},
		{"id": "relationship_2", "name": "Harbour Street", "entries": [
			{"id": "encounter_2", "text": "Widow Halloran counts my lamps aloud from her window; I wave with the wrong hand."},
		]},
	],
	"projects": [
		{"id": "project_1", "name": "Make the Sums Hold", "entries": [
			{"id": "experiment_1", "text": "The Drowned Clerk and I add the tide tables backwards until the harbour bell rings \"once\"."},
		]},
		{"id": "project_2", "name": "What the Fog Wants", "entries": [
			{"id": "experiment_2", "text": "Pim and I call fog into the jar; it knocks to be let out."},
		]},
	],
}

const STARTING_LINES := [
	{"turn": 0, "prompt": 0, "entry": 0, "id": "encounter_1", "kind": "encounter", "text": "Tomas brings me coffee at four; I hide the wet numbers under my sleeve."},
	{"turn": 0, "prompt": 0, "entry": 0, "id": "experiment_1", "kind": "experiment", "text": "The Drowned Clerk and I add the tide tables backwards until the harbour bell rings \"once\"."},
	{"turn": 0, "prompt": 0, "entry": 0, "id": "encounter_2", "kind": "encounter", "text": "Widow Halloran counts my lamps aloud from her window; I wave with the wrong hand."},
	{"turn": 0, "prompt": 0, "entry": 0, "id": "experiment_2", "kind": "experiment", "text": "Pim and I call fog into the jar; it knocks to be let out."},
]

## The rows of section 12. "at" is the open question; "say" answers it, or "to"
## opens another; "then" is open afterwards.
const ROWS := [
	{"at": "name", "say": {"name": "  Ines Marlow "}, "then": "concept"},
	{"at": "concept", "say": {"text": CONCEPT}, "then": "character_1"},
	{"at": "character_1", "say": {"name": "Tomas Reik", "disposition": "friendly"}, "then": "character_2"},
	{"at": "character_2", "say": {"name": "Widow Halloran", "disposition": "hostile"}, "then": "character_3"},
	{"at": "character_3", "say": {"name": "Pim", "disposition": "neutral"}, "then": "skill_1"},
	{"at": "skill_1", "say": {"name": "Read the Tide Tables"}, "then": "skill_1", "error": "bad_value", "field": "type"},
	{"at": "skill_1", "say": {"name": "Read the Tide Tables", "type": "mundane"}, "then": "skill_2"},
	{"at": "skill_2", "say": {"name": "Lie to Inspectors", "type": "mundane"}, "then": "skill_3"},
	{"at": "skill_3", "say": {"name": "Call Fog", "type": "magical"}, "then": "resource_1"},
	{"at": "resource_1", "say": {"name": "The Ferry Office", "type": "mundane", "stationary": true}, "then": "resource_2"},
	{"at": "resource_2", "say": {"name": "A Brass Key", "type": "mundane"}, "then": "resource_3"},
	{"at": "resource_3", "say": {"name": "A Jar of Still Water", "type": "magical"}, "then": "tradition"},
	{"at": "tradition", "say": {"name": "Tidal Arithmetic"}, "then": "linked"},
	{"at": "linked", "say": {"kind": "resource", "name": "The Ninth Table"}, "then": "entry_1"},
	{"at": "entry_1", "say": {"text": "Tomas brings me coffee at four; I hide the wet numbers under my sleeve.", "container_name": "The Night Shift"}, "then": "entry_2"},
	{"at": "entry_2", "say": {"kind": "experiment", "text": "I add the Ninth Table backwards until the harbour bell rings once; nobody is near it.", "container_name": "Make the Sums Hold"}, "then": "entry_3"},
	{"at": "entry_3", "say": {"kind": "encounter", "text": "Widow Halloran counts my lamps aloud from her window; I wave with the wrong hand.", "container_name": "Harbour Street"}, "then": "entry_4"},
	{"at": "entry_4", "say": {"kind": "experiment", "text": "Pim and I call fog into the jar; it knocks to be let out.", "container_name": "What the Fog Wants"}, "then": "review"},
	{"at": "review", "to": "linked", "then": "linked"},
	{"at": "linked", "say": {"kind": "character", "name": "The Drowned Clerk", "disposition": "hostile"}, "then": "review", "changed": true},
	{"at": "review", "to": "entry_2", "then": "entry_2"},
	{"at": "entry_2", "say": {"kind": "experiment", "text": "The Drowned Clerk and I add the tide tables backwards until the harbour bell rings \"once\".", "container_name": "Make the Sums Hold"}, "then": "review", "changed": true},
]


## The starting lines as a game holds them: it gives each to the first wizard. What
## "Begin" hands out is STARTING_LINES, without that field.
static func lines_in_play() -> Array:
	return with_wizard(STARTING_LINES)


static func with_wizard(lines: Array) -> Array:
	return lines.map(func(line: Dictionary) -> Dictionary: return line.merged({"wizard": 1}))


## A copy of the Ritual data that a test may change.
static func ritual() -> Dictionary:
	return RITUAL.duplicate(true)


## The step of that kind, to be changed in place.
static func step(data: Dictionary, kind: String) -> Dictionary:
	return data["steps"].filter(func(s: Dictionary) -> bool: return s["kind"] == kind)[0]


## The second draft of section 12 with some answers replaced.
static func full_draft(changes: Dictionary = {}) -> Dictionary:
	var draft := DRAFT_ROW_22.duplicate(true)
	draft["answers"].merge(changes, true)
	return draft


static func new_one(data: Dictionary = RITUAL, limits: Dictionary = LIMITS) -> Session:
	return Session.new(CreationScript.new(data, limits))


## "Full" in section 13.
static func full(changes: Dictionary = {}) -> Session:
	return made_again(full_draft(changes))


## "At X" in section 13.
static func at(id: String) -> Session:
	var draft := full_draft()
	draft["open"] = id
	for later: String in IDS.slice(IDS.find(id)):
		draft["answers"].erase(later)
	return made_again(draft)


static func made_again(draft: Dictionary, data: Dictionary = RITUAL, limits: Dictionary = LIMITS) -> Session:
	var result: Dictionary = CreationScript.from_draft(data, limits, draft)
	var session := Session.new(result["creation"])
	session.eq("error of a good draft", result["error"], "")
	return session


## One creation under test. It collects what went wrong; finish() ends a test.
class Session:
	var c
	var problems: Array[String] = []

	func _init(creation: RefCounted) -> void:
		c = creation

	func eq(what: String, got: Variant, want: Variant) -> void:
		if typeof(got) != typeof(want) or got != want:
			problems.append("%s: expected %s, got %s" % [what, str(want).left(600), str(got).left(600)])

	## A full copy of all that can be read.
	func everything() -> Dictionary:
		return {
			"draft": c.draft(),
			"open": c.current_question(),
			"questions": c.questions(),
			"wizard": c.wizard(),
		}.duplicate(true)

	func is_open(id: String) -> void:
		eq("the open question", c.current_question().get("id"), id)

	func answer_of(id: String) -> Variant:
		return c.draft()["answers"].get(id)

	func say(value: Variant) -> Dictionary:
		var result: Dictionary = c.answer(value)
		if result["error"] != "":
			problems.append("answer %s was refused: %s" % [str(value).left(80), result])
		else:
			eq("open in the result", result["open"], c.draft()["open"])
		return result

	func go(id: String) -> void:
		eq("opening " + id, c.open_question(id), {"error": "", "open": id})
		is_open(id)

	func refused(value: Variant, error: String, field: String) -> void:
		var before := everything()
		eq("answer %s" % str(value).left(80), c.answer(value), {"error": error, "field": field})
		eq("everything after a refused answer", everything(), before)

	func refused_to_open(id: Variant, error: String) -> void:
		var before := everything()
		eq("opening %s" % str(id), c.open_question(id), {"error": error, "field": ""})
		eq("everything after a refused opening", everything(), before)

	func refused_to_begin(error: String, missing: Variant = null) -> void:
		var want := {"error": error, "field": ""}
		if missing != null:
			want["missing"] = missing
		var before := everything()
		eq("begin", c.begin(), want)
		eq("everything after a refused begin", everything(), before)

	func begin() -> Dictionary:
		var result: Dictionary = c.begin()
		eq("error of begin", result["error"], "")
		if result["error"] != "":
			return {"wizard": c.wizard(), "history": []}
		return result

	## Carries out one row of section 12 and checks what it says.
	func play(row: Dictionary) -> void:
		is_open(row["at"])
		if row.has("to"):
			go(row["to"])
		elif row.has("error"):
			refused(row["say"], row["error"], row["field"])
		else:
			var result := say(row["say"])
			var changed: bool = row.get("changed", false)
			eq("replaced at " + row["at"], result.get("replaced"), changed)
			var reread: bool = changed and row["at"] == "linked"
			eq("reread_entries at " + row["at"], result.get("reread_entries"), reread)
		is_open(row["then"])

	## Answers every question still open with something valid, up to the review.
	func fill(linked_kind: String = "skill", entry_kind: String = "encounter") -> void:
		for i in c.questions().size() + 1:
			var asked: Dictionary = c.current_question()
			if asked["kind"] == "review":
				return
			var value := {"name": "Name of " + asked["id"]}
			match asked["kind"]:
				"concept":
					value = {"text": "A concept"}
				"character":
					value["disposition"] = "neutral"
				"linked":
					value["kind"] = linked_kind
					value["disposition"] = "neutral"
				"entry":
					value = {"kind": entry_kind, "text": "Text of " + asked["id"], "container_name": "Box of " + asked["id"]}
			if asked["kind"] in ["character", "skill", "resource"]:
				value["type"] = "mundane"
			value.merge(asked["fixed"], true)
			say(value)
		problems.append("the review was not reached")

	func finish() -> String:
		return "; ".join(problems)
