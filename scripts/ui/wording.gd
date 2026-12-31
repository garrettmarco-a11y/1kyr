class_name Wording
extends RefCounted
## The exact words of the play screen, as in hub/specs/play-screen.md sections 4,
## 5.2, 6.1, 7.2, 7.3, 7.4, 9 and 10.2. Static functions only: data from the rules in,
## text out. Nothing passed in is changed, and nothing about the rules is decided
## here.
##
##   roll_lines            the roll area
##   step_rows, step_text  the numbered steps of a prompt entry
##   event_lines           what the last answer changed
##   request_words         a request: question, options, button
##   refusal_line, character_count
##   cause_text, answered_text, history_heading
##   trait_line            one trait, as on the record sheet
##
## What is said about a succession is in SuccessionWording, which also uses the
## helpers here that have no underscore.
##
## A "line" is {"indent", "text"}: indent 0 is not indented, 1 is one level in.
## A "record" is {"traits", "containers", "entries", "archive"}. Names and texts are
## looked up in it by id; ids are never put into the text.
## "limits" are those of the game being played, as from its limits().

const CLOSING_ROW := "Write about this prompt"

const _ORDINALS: Array[String] = ["first", "second", "third"]
const _FILTER_WORDS := {
	"mundane": "Mundane",
	"magical": "Magical",
	"friendly": "friendly",
	"neutral": "neutral",
	"hostile": "hostile",
}
const _TRAIT_KINDS := {"skill": "Skill", "resource": "Resource", "tradition": "Tradition"}
const _ACTIONS := {"check": "Check", "uncheck": "Uncheck", "lose": "Lose", "kill": "Kill"}
const _ENTRY_KINDS := {"experiment": "Experiment", "encounter": "Encounter"}
const _CONTAINER_KINDS := {"project": "Project", "relationship": "Relationship"}
## The kind of container that takes an entry of each kind.
const _HOME := {"experiment": "Project", "encounter": "Relationship"}
const _CONDITIONS := {
	"project_completed": "If a Project was completed:",
	"magical_character_killed": "If a Magical Character was killed:",
	"more_relationships_than_experiments": "If you have more Relationships than Experiments:",
}
const _CONDITIONS_FALSE := {
	"project_completed": "no Project was completed on this visit",
	"magical_character_killed": "no Magical Character was killed on this visit",
	"more_relationships_than_experiments": "you do not have more Relationships than Experiments",
}
## Steps that hold other steps, when only their kind is known.
const _BARE_HOLDERS := {
	"choice": "Pick from a list",
	"optional": "Do something you may decline",
	"condition": "Do something, if its condition is true",
}
const _TRAIT_EVENTS := {
	"check": "%s is checked.",
	"uncheck": "%s is unchecked.",
	"gain": "%s is gained.",
	"lose": "%s is lost.",
	"create": "%s is created.",
	"kill": "%s is dead.",
	"age": "%s is dead.",
}
## In place of those above, once a succession has been played on the same visit.
const _CONDITIONS_FALSE_AFTER_SUCCESSION := {
	"project_completed": "not counting the succession, no Project was completed on this visit",
	"more_relationships_than_experiments":
		"not counting the succession, you do not have more Relationships than Experiments",
}
const _NOT_PAID := "Not paid"
const _NOT_CARRIED_OUT := "Not carried out"
const _CANNOT := "it cannot be done now"
const _CHOSE_NOT := "you chose not to"


# --- The roll (section 4) ---


## The lines of the roll area, in order. roll is a result of Movement. When no
## prompt entry was found there is no landing line.
static func roll_lines(roll: Dictionary, wraps: bool) -> Array[String]:
	var lines: Array[String] = ["d10: %d   d6: %d" % [roll["forward_die"], roll["back_die"]]]
	var move: int = roll["move"]
	if move > 0:
		lines.append("Move: +%d, forward from prompt %d." % [move, roll["from"]])
	elif move < 0:
		lines.append("Move: %d, back from prompt %d." % [move, roll["from"]])
	else:
		lines.append("Move: 0, staying on prompt %d." % roll["from"])
	if roll["stopped_at_first"]:
		lines.append("That is below prompt 1, so you stop at prompt 1.")
	if roll["went_past_last"]:
		lines.append("That is past the last prompt, so you carry on from prompt 1." if wraps
				else "That is past the last prompt, so you stop there.")
	var passed: Array = roll["passed"]
	if passed.size() == 1:
		lines.append("Prompt %d has no entries left, so you move on." % passed[0])
	elif passed.size() > 1:
		var all_but_last := ", ".join(passed.slice(0, -1).map(func(n: int) -> String: return str(n)))
		lines.append("Prompts %s and %d have no entries left, so you move on."
				% [all_but_last, passed[-1]])
	if not roll["no_entries_left"]:
		lines.append("You land on %s." % lower_first(prompt_heading(roll["prompt"], roll["entry"])))
	return lines


## "Prompt 5, first entry"; from the fourth on, "Prompt 5, entry 4".
static func prompt_heading(prompt: int, entry: int) -> String:
	if entry <= _ORDINALS.size():
		return "Prompt %d, %s entry" % [prompt, _ORDINALS[entry - 1]]
	return "Prompt %d, entry %d" % [prompt, entry]


# --- What a step says (5.2) ---


## The lines of a step: one, or for a step that holds others a heading and then
## what it holds, indented.
static func step_lines(step: Dictionary, indent: int = 0) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	if not _holds_steps(step):
		lines.append(text_line(step_text(step), indent))
		return lines
	lines.append(text_line(_holder_heading(step), indent))
	if step["kind"] == "choice":
		for option: Array in step["options"]:
			if option.size() == 1:
				lines.append_array(step_lines(option[0], indent + 1))
			else:
				lines.append(text_line(steps_text(option), indent + 1))
	else:
		for inner: Dictionary in step["steps"]:
			lines.append_array(step_lines(inner, indent + 1))
	return lines


## A step in one line. One that holds others reads "Pick 1: check a Skill or lose
## a Resource". Filters and other fields that are left out are not mentioned.
static func step_text(step: Dictionary) -> String:
	if _holds_steps(step):
		var held := ""
		if step["kind"] == "choice":
			held = " or ".join(step["options"].map(func(option: Array) -> String:
				return lower_first(steps_text(option))))
		else:
			held = lower_first(steps_text(step["steps"]))
		return "%s %s" % [_holder_heading(step), held]

	var type := _filter(step, "type")
	var character := "%s%sCharacter" % [_filter(step, "disposition"), type]
	match step["kind"]:
		"check_skill":
			return "Check a %sSkill" % type
		"uncheck":
			var names: Array[String] = []
			for kind: String in ["skill", "tradition"]:
				if kind in step.get("traits", ["skill", "tradition"]):
					names.append(_TRAIT_KINDS[kind])
			return "Uncheck a %s%s" % [type, " or ".join(names)]
		"gain_skill":
			return "Gain a %sSkill" % type
		"gain_resource":
			return "Gain a %sResource" % type
		"lose_skill":
			return "Lose a %sSkill" % type
		"lose_resource":
			return "Lose a %s%sResource" % [type, "stationary " if step.has("stationary") else ""]
		"gain_tradition":
			return "Gain a Tradition"
		"lose_tradition":
			return "Lose a Tradition"
		"create_character":
			var only_if := ", if you have none" if step.get("if_none_fits", false) else ""
			return "Create a %s%s" % [character, only_if]
		"kill_character":
			return "Kill a %s" % character
		"create_entry":
			return "Write %s" % _an_entry(step)
		"lose_entry":
			return "Lose %s" % _an_entry(step)
		"move_entry":
			return _move_text(step)
		"regain_entry":
			return "Regain a lost %s" % _ENTRY_KINDS.get(
					step.get("entry_kind"), "Experiment or Encounter")
		"lose_container":
			return "Give up a %s" % _container_words(step)
		"die":
			return "You die"
	return _BARE_HOLDERS[step["kind"]]


## Several steps in one line, such as an option of a choice: "Check a Skill, then
## lose a Resource".
static func steps_text(steps: Array) -> String:
	var texts: Array[String] = []
	for step: Dictionary in steps:
		var text := step_text(step)
		texts.append(text if texts.is_empty() else lower_first(text))
	return ", then ".join(texts)


static func _move_text(step: Dictionary) -> String:
	var text := "Move %s" % _an_entry(step)
	if step.has("up_to"):
		text = "Move up to %d %s%s" % [step["up_to"], _ENTRY_KINDS[step["entry_kind"]],
				"" if step["up_to"] == 1 else "s"]
	var from: Array = step.get("from", [])
	if from == ["archived"]:
		text += " from the Archive"
	elif from == ["active"]:
		text += " between your %ss" % _HOME[step["entry_kind"]]
	return text


static func _holds_steps(step: Dictionary) -> bool:
	return step.has("options") or step.has("steps")


static func _holder_heading(step: Dictionary) -> String:
	match step["kind"]:
		"choice":
			return "Pick %d:" % step["pick"]
		"optional":
			return "You may:"
	return _CONDITIONS[step["when"]]


## The word for a filter with a space after it, or "" if the step does not have it.
static func _filter(step: Dictionary, field: String) -> String:
	return "%s " % _FILTER_WORDS[step[field]] if step.has(field) else ""


static func _an_entry(step: Dictionary) -> String:
	if step.has("entry_kind"):
		return "an %s" % _ENTRY_KINDS[step["entry_kind"]]
	return "an Experiment or an Encounter"


static func _container_words(step: Dictionary) -> String:
	return _CONTAINER_KINDS.get(step.get("container_kind"), "Project or Relationship")


# --- The rows of the steps (5.2) ---


## Every row under the prompt's text. steps are those of the prompt entry, events
## all events of this visit so far, and request the open one or {}. The row of the
## closing entry is there once it has been asked for. A row is:
##   number  from 1
##   mark    "Done", "Now", "Waiting", "Skipped", "Not paid" or "Not carried out"
##   status  the mark with what follows it: "Done. You already have one.",
##           "Skipped: you chose not to." or "Not paid: the wizard died"
##   lines   what the step says
##   note    "Part skipped: ..." for the end of the row, or ""
static func step_rows(steps: Array, events: Array, request: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for i in steps.size():
		rows.append(_row(i + 1, i + 1, step_lines(steps[i]), events, request))
	var closing := _row(steps.size() + 1, 0, [text_line(CLOSING_ROW)], events, request)
	if closing["mark"] != "Waiting":
		rows.append(closing)
	return rows


## position is what events and requests call the step; 0 for the closing entry.
static func _row(number: int, position: int, lines: Array, events: Array,
		request: Dictionary) -> Dictionary:
	var row := {"number": number, "mark": "Waiting", "status": "Waiting", "lines": lines, "note": ""}
	# An unpaid cost ends the prompt entry, also while the succession still asks.
	var unpaid := _unpaid_position(events)
	if unpaid > 0 and position == unpaid:
		row["mark"] = _NOT_PAID
		row["status"] = "%s: the wizard died" % _NOT_PAID
		return row
	if unpaid > 0 and position > unpaid:
		row["mark"] = _NOT_CARRIED_OUT
		row["status"] = _NOT_CARRIED_OUT
		return row
	if request.get("step", -1) == position:
		row["mark"] = "Now"
		row["status"] = "Now"
		return row
	var reasons: Array[String] = []
	var after_succession := false
	for event: Dictionary in events:
		if event["event"] == "wizard" and event["change"] == "took_over":
			after_succession = true
		if event["event"] != "step" or event["step"] != position:
			continue
		var skipped: bool = event["result"] == "skipped"
		var reason := skip_reason(event, after_succession) if skipped else ""
		if event["inner"]:
			if skipped and not reason in reasons:
				reasons.append(reason)
		elif skipped:
			row["mark"] = "Skipped"
			row["status"] = "Skipped: %s." % reason
		else:
			row["mark"] = "Done"
			row["status"] = "Done"
			if event["step_kind"] == "create_character" and not event["asked"]:
				row["status"] = "Done. You already have one."
	if row["mark"] == "Done" and not reasons.is_empty():
		row["note"] = "Part skipped: %s." % "; ".join(reasons)
	return row


## The step whose cost killed a wizard who was succeeded, or 0.
static func _unpaid_position(events: Array) -> int:
	for event: Dictionary in events:
		if event["event"] == "step" and event["result"] == "died":
			return event["step"]
	return 0


## Why a step was skipped, from its "step" event, without a full stop.
## after_succession is whether a wizard took over earlier on the same visit.
static func skip_reason(event: Dictionary, after_succession: bool = false) -> String:
	var step: Dictionary = event["written"]
	var entry_word: String = _ENTRY_KINDS.get(step.get("entry_kind"), "entry")
	match event["step_kind"]:
		"condition":
			var reason: String = _CONDITIONS_FALSE[step["when"]]
			if after_succession:
				return _CONDITIONS_FALSE_AFTER_SUCCESSION.get(step["when"], reason)
			return reason
		"optional":
			return _CHOSE_NOT if event["declined"] else _CANNOT
		"choice":
			return "none of these can be done now"
		"uncheck":
			return "nothing that fits is checked"
		"lose_tradition":
			return "you have no Tradition to lose"
		"lose_resource":
			return "you have no stationary Resource"
		"lose_entry":
			return "you have no %s to lose" % entry_word
		"move_entry":
			return _CHOSE_NOT if event["declined"] else "no %s has anywhere to go" % entry_word
		"regain_entry":
			return "you have no lost %s, or no room for one" % entry_word
		"lose_container":
			return "you have no %s to give up" % _container_words(step)
	return _CANNOT


# --- What just happened (6.1) ---


## One line for each event that has one, in order.
static func event_lines(events: Array, record: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	for event: Dictionary in events:
		var line := event_line(event, record)
		if line != "":
			lines.append(line)
	return lines


## "" for a step that is done: its changes have events of their own. "" too for what
## only SuccessionWording.event_lines() can word: a wizard who died or took over, a
## Relationship lost in a succession, and that a succession is over.
static func event_line(event: Dictionary, record: Dictionary) -> String:
	match event["event"]:
		"trait":
			return _TRAIT_EVENTS[event["action"]] % find_by_id(record["traits"], event["id"])["name"]
		"entry":
			if event["change"] == "saved":
				return "An entry is saved to the Archive."
			var entry := find_by_id(record["entries"], event["id"])
			var kind_name: String = _ENTRY_KINDS[entry["kind"]]
			if event["change"] == "lost":
				return "An %s is lost." % kind_name
			return "Your %s is in %s." % [kind_name, _container_name(entry["container_id"], record)]
		"container":
			var container_name := _container_name(event["id"], record)
			if event["change"] == "completed":
				return "%s is complete. Its slot is free." % container_name
			if event["change"] == "lost":
				var container := find_by_id(record["containers"], event["id"])
				return "%s is lost." % container_name if container["kind"] == "project" else ""
			return "%s is given up." % container_name
		"slots":
			return ("The line loses a slot for good. It has %s now."
					% slots_text(event["slots"]))
		"wizard", "succession_over":
			return ""
	return "Skipped: %s." % step_text(event["written"]) if event["result"] == "skipped" else ""


# --- Requests (7.2 and 7.3) ---


## Everything a request says. outer is the step it comes from as written in the
## pack, the outermost one; {} for the closing entry. has_succession is whether the game
## has succession data. The result holds:
##   question     the heading
##   lines        lines under it, such as the sentence that waits for a place
##   groups       {"line", "options"} each: a line to put above ("" for none) and
##                options {"answer", "text"}, in the request's order. Only a cost
##                can have a second group. "new" is not among them: it is the button
##   button       the label of the form's button, "" if there is no form
##   tick         the label of the form's tick box, "" if there is none
##   tick_note    what follows the tick box, or "". With succession data the box for the
##                Heir always has one
static func request_words(request: Dictionary, outer: Dictionary, record: Dictionary,
		limits: Dictionary, has_succession: bool = false) -> Dictionary:
	var words := empty_words()
	match request["kind"]:
		"choose_option":
			words["question"] = _pick_question(request, outer)
			add_group(words, request, _choice_option_text.bind(outer), "number")
		"accept_optional":
			words["question"] = "You may do this:"
			for step: Dictionary in _optional_steps(request, outer):
				words["lines"].append_array(step_lines(step, 1))
			add_group(words, request, func(option: String) -> String:
				return "Yes" if option == "yes" else "No, skip it")
		"pay_cost":
			words["question"] = step_text({"kind": request["step_kind"]})
			words["groups"] = _cost_groups(request, record)
		"choose_trait":
			words["question"] = {
				"uncheck": "Uncheck which?",
				"lose_tradition": "Lose which Tradition?",
				"kill_character": "Who is killed?",
			}[request["step_kind"]]
			add_group(words, request, trait_option_text.bind(record), "id")
		"uncheck_after_completion":
			words["question"] = ("%s is complete. You may uncheck one Magical Skill or Tradition."
					% _container_name(request["project_id"], record))
			add_group(words, request, func(option: String) -> String:
				if option == "none":
					return "Uncheck nothing"
				return trait_option_text({"id": option, "action": "uncheck"}, record))
		"choose_entry_kind":
			words["question"] = "What will you write?"
			add_group(words, request, func(option: String) -> String:
				if option == "experiment":
					return "An Experiment: magical work, kept in a Project"
				return "An Encounter: mundane life, kept in a Relationship")
		"choose_entry":
			_choose_entry_words(words, request, outer, record)
		"give_up_container":
			words["question"] = "Give up which?"
			if request["no_room"]:
				words["question"] = "There is no room for this. Give up one Project or Relationship first."
				words["lines"].append(text_line(_entry_text(request["entry_id"], record)))
			add_group(words, request, _give_up_text.bind(record), "id")
		"save_entry":
			words["question"] = ("%s is being given up. Save one entry to the Archive?"
					% _container_name(request["container_id"], record))
			add_group(words, request, func(option: String) -> String:
				return "Save nothing" if option == "none" else _entry_text(option, record))
		"drop_archived":
			words["question"] = "The Archive is full. Which entry makes room for this one?"
			words["lines"].append(text_line(_entry_text(request["entry_id"], record)))
			add_group(words, request, func(option: String) -> String:
				if option == "none":
					return "Keep the Archive as it is, and save nothing"
				return _entry_text(option, record))
		"create_trait":
			var kind_name: String = _TRAIT_KINDS[request["trait_kind"]]
			words["question"] = "Name your new %s" % kind_name
			words["button"] = "Gain this %s" % kind_name
			if request["trait_kind"] == "resource":
				words["tick"] = "Stationary: it cannot be moved"
		"create_character":
			_create_character_words(words, request, record, has_succession)
		"write_entry":
			words["question"] = "Write one sentence: an %s" % _ENTRY_KINDS[request["entry_kind"]]
			words["button"] = "Keep this sentence"
		"place_entry":
			var entry := find_by_id(record["entries"], request["entry_id"])
			words["question"] = "Which %s does this go in?" % _HOME[entry["kind"]]
			words["lines"].append(text_line(entry["text"]))
			add_group(words, request, place_text.bind(record, limits))
			if "new" in request["options"]:
				words["button"] = "Start a new %s" % _HOME[entry["kind"]]
	return words


## What request_words() gives, with nothing in it yet.
static func empty_words() -> Dictionary:
	return {
		"question": "", "lines": [], "groups": [], "button": "", "tick": "", "tick_note": "",
	}


## Adds one group with every option of the request but "new". An option is worded by
## word_option; its answer is the option itself, or the named field of it.
static func add_group(words: Dictionary, request: Dictionary, word_option: Callable,
		answer_field: String = "") -> void:
	var options := []
	for option: Variant in request["options"]:
		if option is String and option == "new":
			continue
		options.append({
			"answer": option if answer_field == "" else option[answer_field],
			"text": word_option.call(option),
		})
	words["groups"].append({"line": "", "options": options})


static func _pick_question(request: Dictionary, outer: Dictionary) -> String:
	var left: int = request["picks_left"]
	# The request does not say which choice is asking, so look at every one in the
	# step that holds these options.
	var asking := _steps_of_kind(outer, "choice").filter(func(choice: Dictionary) -> bool:
		return request["options"].all(func(option: Dictionary) -> bool:
			return (option["number"] <= choice["options"].size()
					and _kinds(choice["options"][option["number"] - 1]) == option["step_kinds"])))
	var picked_before := not asking.is_empty() and asking.all(func(choice: Dictionary) -> bool:
		return choice["pick"] > left)
	return "Pick %d more." % left if picked_before else "Pick %d." % left


static func _choice_option_text(option: Dictionary, outer: Dictionary) -> String:
	var choices := _steps_of_kind(outer, "choice")
	if choices.size() == 1:
		return steps_text(choices[0]["options"][option["number"] - 1])
	return steps_text(_bare_steps(option["step_kinds"]))


static func _optional_steps(request: Dictionary, outer: Dictionary) -> Array:
	var asking := _steps_of_kind(outer, "optional").filter(func(optional: Dictionary) -> bool:
		return _kinds(optional["steps"]) == request["step_kinds"])
	return asking[0]["steps"] if asking.size() == 1 else _bare_steps(request["step_kinds"])


static func _cost_groups(request: Dictionary, record: Dictionary) -> Array:
	var asked_for := []
	var instead := []
	for option: Dictionary in request["options"]:
		var group := instead if option["substitute"] else asked_for
		group.append({"answer": option["id"], "text": trait_option_text(option, record)})
	var groups := [{"line": "", "options": asked_for}]
	if not instead.is_empty():
		var line := "Or pay with one of these instead:"
		if asked_for.is_empty():
			line = "You have nothing left of the kind asked for. Pay with one of these instead:"
		groups.append({"line": line, "options": instead})
	return groups


## "Check: Read the Room (Mundane)". A substitute also says which kind of trait it is.
static func trait_option_text(option: Dictionary, record: Dictionary) -> String:
	var item := find_by_id(record["traits"], option["id"])
	var signs: Array[String] = []
	if option.get("substitute", false):
		signs.append(_TRAIT_KINDS[item["kind"]])
	signs.append(_FILTER_WORDS[item["type"]])
	if item.get("checked", false):
		signs.append("checked")
	if item.get("stationary", false):
		signs.append("stationary")
	if item.has("disposition"):
		signs.append(_FILTER_WORDS[item["disposition"]])
	if item.get("is_heir", false):
		signs.append("Heir")
	return "%s: %s (%s)" % [_ACTIONS[option["action"]], item["name"], ", ".join(signs)]


static func _choose_entry_words(words: Dictionary, request: Dictionary, outer: Dictionary,
		record: Dictionary) -> void:
	var verb: String = {
		"lose_entry": "Lose", "move_entry": "Move", "regain_entry": "Regain",
	}[request["step_kind"]]
	words["question"] = "%s which %s?" % [verb, _asked_entry_word(request, outer, record)]
	if request.has("moves_left"):
		var left: int = request["moves_left"]
		words["lines"].append(text_line("%d move%s left." % [left, "" if left == 1 else "s"]))
	add_group(words, request, func(option: String) -> String:
		if option == "none":
			return "Stop moving"
		var entry := find_by_id(record["entries"], option)
		var place := "lost"
		if entry["state"] == "active":
			place = "in %s" % _container_name(entry["container_id"], record)
		elif entry["state"] == "archived":
			place = "in the Archive"
		return "%s\n%s" % [entry["text"], place])


## "Experiment" or "Encounter" if the step names it, otherwise "entry". The outer
## step may hold several of this kind; one that names a kind can only be asking if
## every option is of that kind.
static func _asked_entry_word(request: Dictionary, outer: Dictionary, record: Dictionary) -> String:
	var found: Array[String] = []
	for step: Dictionary in _steps_of_kind(outer, request["step_kind"]):
		var named: String = step.get("entry_kind", "")
		var may_be_asking: bool = named == "" or request["options"].all(func(id: String) -> bool:
			return id == "none" or find_by_id(record["entries"], id)["kind"] == named)
		var word: String = _ENTRY_KINDS.get(named, "entry")
		if may_be_asking and not word in found:
			found.append(word)
	return found[0] if found.size() == 1 else "entry"


static func _give_up_text(option: Dictionary, record: Dictionary) -> String:
	var container := find_by_id(record["containers"], option["id"])
	return with_entries("Give up the %s %s%s" % [_CONTAINER_KINDS[container["kind"]],
			container["name"], " - THIS ENDS THE GAME" if option["ends_game"] else ""],
			container, record)


## An option for a container: its first line, then the text of each entry, or "empty".
static func with_entries(first_line: String, container: Dictionary, record: Dictionary) -> String:
	var lines: Array[String] = [first_line]
	for id: String in container["entries"]:
		lines.append(_entry_text(id, record))
	if container["entries"].is_empty():
		lines.append("empty")
	return "\n".join(lines)


## "Family (1 of 3)".
static func place_text(id: String, record: Dictionary, limits: Dictionary) -> String:
	var container := find_by_id(record["containers"], id)
	return "%s (%d of %d)" % [container["name"], container["entries"].size(),
			limits["MAX_ENTRIES_PER_CONTAINER"]]


static func _create_character_words(words: Dictionary, request: Dictionary,
		record: Dictionary, has_succession: bool) -> void:
	words["question"] = "Who are they?"
	words["button"] = "Create this Character"
	if request["to_be_killed"]:
		words["question"] = "Nobody fits. Create the Character who dies."
		words["button"] = "Create them, and they die"
	if request["may_be_heir"]:
		words["tick"] = "Make them the Heir (Magical Characters only)"
		if has_succession:
			words["tick_note"] = SuccessionWording.heir_note(record)
			return
		for item: Dictionary in record["traits"]:
			if item.get("is_heir", false) and item["alive"]:
				words["tick_note"] = "%s is the Heir now." % item["name"]


# --- Refused answers and the writing box (7.4 and 7.3.1) ---


## The error line for an answer the rules refused. request_kind is the kind of the
## request that is still open.
static func refusal_line(error: String, request_kind: String, limits: Dictionary) -> String:
	var why := "That cannot be done now."
	match error:
		"empty_text":
			why = "Write something first."
		"text_too_long":
			why = "That is too long. The limit is %d characters." % limits["ENTRY_TEXT_MAX_LENGTH"]
		"empty_name":
			why = "Give it a name first."
		"name_too_long":
			var limit: int = limits["TRAIT_NAME_MAX_LENGTH"]
			if request_kind == "place_entry":
				limit = limits["CONTAINER_NAME_MAX_LENGTH"]
			why = "That name is too long. The limit is %d characters." % limit
		"bad_value":
			if request_kind == "create_trait":
				why = "Choose Mundane or Magical."
			elif request_kind == "create_character":
				why = "Choose a type and a disposition. Only a Magical Character can be the Heir."
	return "Not accepted: %s" % why


## The count under the writing box; limit is the longest text allowed. White space at the ends does not count, as in
## the rules.
static func character_count(text: String, limit: int) -> String:
	var length := text.strip_edges().length()
	var count := "%d of %d characters" % [length, limit]
	return count if length <= limit else "%s: %d too many" % [count, length - limit]


# --- The end (section 9) ---


## Why the game ended. limit is the pack's prompt limit, or null.
static func cause_text(summary: Dictionary, limit: Variant) -> String:
	match summary["reason"]:
		"unpaid_cost":
			return ("%s asked for a cost: %s. You had nothing left that could pay it, so your wizard died."
					% [prompt_heading(summary["prompt"], summary["entry"]), costs_text(summary["cause"])])
		"last_relationship_lost":
			return ("On %s you gave up your last Relationship. Your wizard lost touch with reality."
					% lower_first(prompt_heading(summary["prompt"], summary["entry"])))
		"prompt_limit":
			return "You have answered all %d prompts of this game." % limit
	return "No prompt has an entry left for you."


## "Prompts answered: 7 of 12", or without the limit if there is none.
static func answered_text(count: int, limit: Variant) -> String:
	if limit == null:
		return "Prompts answered: %d" % count
	return "Prompts answered: %d of %d" % [count, limit]


## The heading over one line of the history: "Prompt 8, first entry - Encounter".
## A line written in creation has the prompt 0.
static func history_heading(line: Dictionary) -> String:
	var place := "Before the first prompt"
	if line["prompt"] > 0:
		place = prompt_heading(line["prompt"], line["entry"])
	return "%s - %s" % [place, _ENTRY_KINDS[line["kind"]]]


## The costs that could not be paid: "check a Skill or lose a Resource".
static func costs_text(cause: Dictionary) -> String:
	var costs := []
	if cause["step_kind"] == "choice":
		costs = cause["costs"]
	else:
		costs = [{"kind": cause["step_kind"]}.merged(cause["filters"])]
	var texts: Array[String] = []
	for cost: Dictionary in costs:
		var text := lower_first(step_text(cost))
		if not text in texts:
			texts.append(text)
	return " or ".join(texts)


# --- Traits (10.2 and 18.5) ---


## One trait: "[x] Draw a Warding Circle - Magical, checked". item has the form of
## Traits.all_traits(). A wizard's own lists leave fields out, so make a Traits from
## the wizard first. names maps the id of every trait to its name, for a Tradition's
## linked trait. description is a Character's, or "". A Tradition is called Magical
## only if says_magical is true: the sheet says so once, in the heading over them.
static func trait_line(item: Dictionary, names: Dictionary, description: String = "",
		says_magical: bool = false) -> String:
	var kind: String = item["kind"]
	var line: String = item["name"]
	var signs: Array[String] = []
	if kind != "tradition" or says_magical:
		signs.append(_FILTER_WORDS[item["type"]])
	if item.get("checked", false):
		signs.append("checked")
	if item.get("stationary", false):
		signs.append("stationary")
	if names.has(item.get("linked_id", "")):
		signs.append("linked to %s" % names[item["linked_id"]])

	if kind == "character":
		if description != "":
			line += ", " + description
		signs.append(item["disposition"])
		if item["is_heir"]:
			signs.append("Heir")
		if is_gone(item):
			line = "DEAD " + line
			signs.append("of age" if item["death_cause"] == "age" else "killed")
	elif is_gone(item):
		line = "LOST " + line
	elif item.has("checked"):
		line = ("[x] " if item["checked"] else "[ ] ") + line
	return line if signs.is_empty() else "%s - %s" % [line, ", ".join(signs)]


## Whether a trait is lost, or a Character dead.
static func is_gone(item: Dictionary) -> bool:
	return not item["alive"] if item["kind"] == "character" else item["lost"]


# --- Helpers ---


## "4 slots".
static func slots_text(slots: int) -> String:
	return "%d slot%s" % [slots, "" if slots == 1 else "s"]


static func text_line(text: String, indent: int = 0) -> Dictionary:
	return {"indent": indent, "text": text}


## Only for the script's own words, never for a name.
static func lower_first(text: String) -> String:
	return text.left(1).to_lower() + text.substr(1)


## The step itself and every step inside it, at any depth, that is of this kind.
static func _steps_of_kind(step: Dictionary, kind: String) -> Array:
	var found := []
	if step.get("kind") == kind:
		found.append(step)
	for inner: Dictionary in step.get("steps", []):
		found.append_array(_steps_of_kind(inner, kind))
	for option: Array in step.get("options", []):
		for inner: Dictionary in option:
			found.append_array(_steps_of_kind(inner, kind))
	return found


static func _kinds(steps: Array) -> Array:
	return steps.map(func(step: Dictionary) -> String: return step["kind"])


## Steps of which only the kinds are known, so they are worded without filters.
static func _bare_steps(kinds: Array) -> Array:
	return kinds.map(func(kind: String) -> Dictionary: return {"kind": kind})


static func find_by_id(items: Array, id: String) -> Dictionary:
	for item: Dictionary in items:
		if item["id"] == id:
			return item
	push_error("The record holds nothing with the id \"%s\"" % id)
	return {}


static func _entry_text(id: String, record: Dictionary) -> String:
	return find_by_id(record["entries"], id)["text"]


static func _container_name(id: String, record: Dictionary) -> String:
	return find_by_id(record["containers"], id)["name"]
