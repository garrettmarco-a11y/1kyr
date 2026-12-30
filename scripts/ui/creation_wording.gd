class_name CreationWording
extends RefCounted
## The exact words of the creation screen, as in hub/specs/wizard-creation.md section
## 10 and hub/specs/play-screen.md section 18. Constants and static functions only:
## data from the rules in, text out. Nothing passed in is changed.
##
## "question" is the open question, as from Creation.current_question(). "questions"
## is the list from Creation.questions(). "chosen" is the kind chosen in the form so
## far, "" for none; a kind that the pack fixes counts as chosen.
##
## The pack's own guidance is in question["text"], and not here.

# On every question (10.1).
const BACK := "Back"
const BACK_NOTE := "Going back drops what you have typed here and not kept."
const REREAD := "Your starting entries were not changed. Read them again in case they mention what you changed."
const ANSWERS_HEADING := "Your answers so far"

# The labels and fixed texts of the forms (10.2).
const NAME := "Name"
const TYPE := "Type"
const DISPOSITION := "Disposition"
const KIND := "Kind"
const STATIONARY := "Stationary: it cannot be moved"
const TRADITION_NOTE := "A Tradition is always Magical."
const LINKED_NOTE := "It is new and Magical, and comes on top of what you have made."
## Only while a Character is chosen for the linked trait.
const NOT_HEIR_NOTE := "They are not your Heir."

# The choices, by the value each sends. A fixed value is shown in the same words.
const TYPES := {"mundane": "Mundane", "magical": "Magical"}
const DISPOSITIONS := {"friendly": "Friendly", "neutral": "Neutral", "hostile": "Hostile"}
## Those of the linked trait, then those of a starting entry.
const KINDS := {
	"character": "A Character",
	"skill": "A Skill",
	"resource": "A Resource",
	"experiment": "An Experiment: magical work, kept in a Project",
	"encounter": "An Encounter: mundane life, kept in a Relationship",
}

# A starting entry (10.3).
const TRAITS_HEADING := "Your traits so far"
const REMINDER := "Use at least one of these traits in your sentence. The game does not check."
const ONE_SENTENCE := "One sentence is enough."

## Above "Begin" (10.4).
const BEGIN_NOTE := "You can still change any answer. Once you begin, they stand."

## The label of each kind of question (10.5).
const _LABELS := {
	"name": "Name",
	"concept": "Concept",
	"character": "Character",
	"skill": "Skill",
	"resource": "Resource",
	"tradition": "Tradition",
	"linked": "Linked trait",
	"entry": "Starting entry",
}
## The kinds of question that are asked several times, and so are numbered.
const _NUMBERED := ["character", "skill", "resource", "entry"]

const _BUTTONS := {
	"name": "Keep this name",
	"concept": "Keep this concept",
	"character": "Keep this Character",
	"skill": "Keep this Skill",
	"resource": "Keep this Resource",
	"tradition": "Keep this Tradition",
	"entry": "Keep this entry",
	"review": "Begin",
}


## "Question 5 of 17", or "" at the look over.
static func question_number(question: Dictionary) -> String:
	if question["kind"] == "review":
		return ""
	return "Question %d of %d" % [question["position"], question["positions"]]


## The heading. Only that of the linked trait needs the Tradition's name.
static func heading(question: Dictionary, tradition_name: String = "") -> String:
	match question["kind"]:
		"name":
			return "What is your wizard's name?"
		"concept":
			return "Who is your wizard?"
		"tradition":
			return "Name your Tradition"
		"linked":
			return "What comes with %s?" % tradition_name
		"review":
			return "Your wizard"
	var text := "%s %d of %d" % [_LABELS[question["kind"]], question["number"], question["total"]]
	return text + ": your Heir" if question["is_heir"] else text


## The text of the button that sends the form. That of the linked trait changes with
## the kind chosen.
static func send_button(question: Dictionary, chosen: String = "") -> String:
	if question["kind"] == "linked":
		return "Keep this" if chosen == "" else _BUTTONS[chosen]
	return _BUTTONS[question["kind"]]


## The heading over the writing box of a starting entry.
static func writing_heading(question: Dictionary, chosen: String = "") -> String:
	match _entry_kind(question, chosen):
		"experiment":
			return "Write one sentence: an Experiment"
		"encounter":
			return "Write one sentence: an Encounter"
	return "Write one sentence"


## The heading over the name box of a starting entry.
static func name_heading(question: Dictionary, chosen: String = "") -> String:
	match _entry_kind(question, chosen):
		"experiment":
			return "Name the new Project for it"
		"encounter":
			return "Name the new Relationship for it"
	return "Name the new Project or Relationship for it"


## "Skill 1", or "Tradition" for a kind that is asked for once.
static func label(kind: String, number: int) -> String:
	return "%s %d" % [_LABELS[kind], number] if kind in _NUMBERED else _LABELS[kind]


## The labels of the questions with these ids, in the order of the ids.
static func labels(ids: Array, questions: Array) -> Array[String]:
	var found: Array[String] = []
	for id: String in ids:
		for question: Dictionary in questions:
			if question["id"] == id:
				found.append(label(question["kind"], question["number"]))
	return found


## The line for an answer or a "Begin" that was refused (10.5). result is what
## Creation returned, question the one still open, and limits those this creation was
## made with. questions is only read for "incomplete".
static func refusal_line(result: Dictionary, question: Dictionary, questions: Array,
		limits: Dictionary) -> String:
	return "Not accepted: %s" % _refusal(result, question.get("kind", ""), questions, limits)


static func _refusal(result: Dictionary, question_kind: String, questions: Array,
		limits: Dictionary) -> String:
	var field: String = result.get("field", "")
	match result["error"]:
		"empty_name":
			if field == "container_name":
				return "Name the Project or Relationship first."
			if question_kind == "name":
				return "Give your wizard a name first."
			return "Give it a name first."
		"name_too_long":
			var limit := "CONTAINER_NAME" if field == "container_name" else "TRAIT_NAME"
			return ("That name is too long. The limit is %d characters."
					% limits[limit + "_MAX_LENGTH"])
		"empty_text":
			return "Write something first."
		"text_too_long":
			var limit := "CONCEPT" if question_kind == "concept" else "ENTRY_TEXT"
			return "That is too long. The limit is %d characters." % limits[limit + "_MAX_LENGTH"]
		"bad_value":
			match field:
				"type":
					return "Choose Mundane or Magical."
				"disposition":
					return "Choose friendly, neutral or hostile."
				"kind":
					if question_kind == "linked":
						return "Choose what kind of trait it is."
					return "Choose an Experiment or an Encounter."
		"incomplete":
			return ("You cannot begin yet. Still missing: %s."
					% ", ".join(labels(result["missing"], questions)))
		"no_relationship":
			return "You cannot begin without a Relationship. Make at least one starting entry an Encounter."
	return "That cannot be done now."


static func _entry_kind(question: Dictionary, chosen: String) -> String:
	return question["fixed"].get("kind", chosen)
