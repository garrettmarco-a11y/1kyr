class_name SuccessionWording
extends RefCounted
## The exact words about a succession, the line of wizards and the new endings, as in
## hub/specs/succession.md, section 10. Constants and static functions only: data from
## the rules in, text out. Nothing passed in is changed, and nothing about the rules
## is decided here.
##
##   standing_lines        what stands with every question: who died, how, who now
##   opening_text          the pack's text, with the first question only
##   event_lines           what the last answer changed, in place of Wording's
##   request_words         a question of a succession, in the form of Wording's
##   heir_note, heir_line  the Heir: under the tick box, and on the sheet
##   slots_lines           the slots on the sheet
##   line_rows, wizard_heading
##   ending_text           why the game ended, in place of Wording.cause_text()
##
## "line" is the line of wizards (section 3), and a wizard's number counts from 1.
## "record", "limits" and "request" are as in Wording, and the record has "slots" too.
## The pack's own texts are passed in, and nothing stands where one is "".
##
## Refused answers have the lines of Wording.refusal_line().

## The five steps, in order.
const STEPS: Array[String] = [
	"The Heir takes over", "Skills", "Relationships", "Projects", "The price",
]
## Over line_rows().
const LINE_HEADING := "The line of wizards"

const _NO_HEIR_NOTE := "You have no Heir. If you die without one, the line ends."
const _NO_HEIR_LINE := "Heir: none. If you die now, the line ends."
const _NO_LIVING_HEIR := "There was no living Heir, so the line ends."
const _PRICE := "If it completes a Project, the line loses neither a Tradition nor a slot."
const _PRICE_CANCELLED := ("The new Experiment completed a Project,"
		+ " so the line loses neither a Tradition nor a slot.")
const _OVER_AND_SKIPPED := ("The succession is over. The rest of the prompt is skipped."
		+ " Roll to go on.")
const _OVER_AND_GOES_ON := "The succession is over. The prompt goes on."
const _OVER := "The succession is over. Roll to go on."
const _KEEP_WHICH := ("Keep which Project? The others are lost,"
		+ " and nothing goes to the Archive.")
const _KEEP_ONLY := "You keep your only Project."
const _LAST_RELATIONSHIP := "Your last Relationship stays."


# --- With every question (10.1) ---


## Who died, how, who the player is now and which step this is: four lines, in that order.
static func standing_lines(line: Array, request: Dictionary) -> Array[String]:
	var died: Dictionary = line[-2]
	return [
		"%s has died." % wizard_name(died, true),
		_death_line(died["death"]),
		"You are now %s." % wizard_name(line[-1]),
		step_line(request["succession_step"]),
	]


## pack_text, the "text" of the pack's succession data, at the first question of a
## succession, and "" at every other.
static func opening_text(request: Dictionary, pack_text: String) -> String:
	return pack_text if request["succession_step"] == 2 and request["number"] == 1 else ""


## "Succession, step 2 of 5: Skills". step counts from 1.
static func step_line(step: int) -> String:
	return "Succession, step %d of %d: %s" % [step, STEPS.size(), STEPS[step - 1]]


## The name, or "the first wizard" for one without a name.
static func wizard_name(wizard: Dictionary, starts_sentence: bool = false) -> String:
	if wizard["name"] != "":
		return wizard["name"]
	return "The first wizard" if starts_sentence else "the first wizard"


static func _death_line(death: Dictionary) -> String:
	var place := Wording.prompt_heading(death["prompt"], death["entry"])
	if death["reason"] == "prompt_death":
		return "%s said that you die." % place
	return ("%s asked for a cost: %s. Nothing was left that could pay it."
			% [place, Wording.costs_text(death["cause"])])


# --- What just happened (10.2) ---


## The lines of the last action, those of Wording.event_lines() among them, in order, by
## the table in hub/specs/play-screen.md, 23.6. It can be used in every game. events are
## those of the last action, and line is the line of wizards after it.
##
## Skills, Relationships and Projects that a succession takes away have the lines of
## 10.2 alone, without one more for each Skill or for each entry that goes with them.
static func event_lines(events: Array, record: Dictionary, line: Array) -> Array[String]:
	var lines: Array[String] = []
	var gone := _lost_containers(events)
	# The place in the line of the wizard playing when each event came. In a succession
	# the one before is the wizard who died.
	var playing := line.size() - 1 - events.filter(_is_take_over).size()
	var took_over_now := false  # in this action, in a succession that is not over yet
	var said := []  # which kinds of loss have had their one line in this succession
	for event: Dictionary in events:
		var text := Wording.event_line(event, record)
		match event["event"]:
			"wizard":
				if _is_take_over(event):
					playing += 1
					took_over_now = true
					said.clear()
					text = _took_over_line(line[playing])
			"trait":
				# Only the Skills of step 2 go in the same action as the wizard.
				if took_over_now and _is_lost_skill(event, record):
					text = _once("Skill", said, line[playing - 1])
			"container":
				if event["change"] == "lost" and text == "":
					text = _once("Relationship", said, line[playing - 1])
			"entry":
				if event["change"] == "lost":
					var entry := Wording.find_by_id(record["entries"], event["id"])
					if entry["container_id"] in gone:
						text = ""
			"succession_over":
				took_over_now = false
				if event["price"] == "none":
					lines.append(_PRICE_CANCELLED)
				text = _over_line(line[playing - 1]["death"], event["steps_left"])
		if text != "":
			lines.append(text)
	return lines


## death is that of the wizard who died in the succession.
static func _over_line(death: Dictionary, steps_left: bool) -> String:
	if death["reason"] == "unpaid_cost":
		return _OVER_AND_SKIPPED
	return _OVER_AND_GOES_ON if steps_left else _OVER


static func _took_over_line(wizard: Dictionary) -> String:
	return ("%s takes over and is no longer a Character. You have no Heir now."
			+ " If you die without one, the line ends.") % wizard_name(wizard, true)


## "Every Skill of the first wizard is lost." the first time, then "".
static func _once(what: String, said: Array, wizard: Dictionary) -> String:
	if what in said:
		return ""
	said.append(what)
	var text := "Every %s of %s is lost." % [what, wizard_name(wizard)]
	return text + " Nothing goes to the Archive." if what == "Relationship" else text


static func _is_take_over(event: Dictionary) -> bool:
	return event["event"] == "wizard" and event["change"] == "took_over"


static func _is_lost_skill(event: Dictionary, record: Dictionary) -> bool:
	return (event["action"] == "lose"
			and Wording.find_by_id(record["traits"], event["id"])["kind"] == "skill")


## The ids of the containers that a succession took away.
static func _lost_containers(events: Array) -> Array:
	return (events
			.filter(func(event: Dictionary) -> bool:
				return event["event"] == "container" and event["change"] == "lost")
			.map(func(event: Dictionary) -> String: return event["id"]))


# --- The questions (10.3) ---


## A request with the step_kind "succession", in the form that Wording.request_words()
## gives. succession is game.succession, and pack_succession the pack's data (4.1).
static func request_words(request: Dictionary, record: Dictionary, limits: Dictionary,
		line: Array, succession: Dictionary, pack_succession: Dictionary) -> Dictionary:
	match request["kind"]:
		"keep_project":
			return _keep_project_words(request, record, limits)
		"choose_trait":
			return _lose_tradition_words(request, record, line[-2], succession["traditions_held"])

	var words := Wording.request_words(request, {}, record, limits)
	match request["kind"]:
		"create_trait":
			words["question"] += ": %d of %d" % [request["number"], request["total"]]
			_add_line(words, pack_succession["skills"]["text"])
		"write_entry":
			if request["entry_kind"] == "encounter":
				words["question"] += ", %d of %d" % [request["number"], request["total"]]
				_add_line(words, pack_succession["encounters"][request["number"] - 1]["text"])
			else:
				_add_line(words, pack_succession["experiment"]["text"])
				_add_line(words, _PRICE)
		"give_up_container":
			var slots: int = record["slots"]
			words["question"] = ("The line has %s, and %d Projects and Relationships. Give one up."
					% [Wording.slots_text(slots), slots + request["too_many"]])
			var offered: Array = request["options"].map(
					func(option: Dictionary) -> String: return option["id"])
			if _active(record).any(func(container: Dictionary) -> bool:
					return container["kind"] == "relationship" and not container["id"] in offered):
				_add_line(words, _LAST_RELATIONSHIP)
	return words


static func _keep_project_words(request: Dictionary, record: Dictionary,
		limits: Dictionary) -> Dictionary:
	var words := Wording.empty_words()
	words["question"] = _KEEP_ONLY if request["options"].size() == 1 else _KEEP_WHICH
	Wording.add_group(words, request, func(id: String) -> String:
		return Wording.with_entries("Keep %s" % Wording.place_text(id, record, limits),
				Wording.find_by_id(record["containers"], id), record))
	return words


## died is the wizard who held that many Traditions at the death.
static func _lose_tradition_words(request: Dictionary, record: Dictionary, died: Dictionary,
		held: int) -> Dictionary:
	var words := Wording.empty_words()
	words["question"] = "%s held %d Traditions. Lose which?" % [wizard_name(died, true), held]
	Wording.add_group(words, request, Wording.trait_option_text.bind(record), "id")
	return words


static func _add_line(words: Dictionary, text: String) -> void:
	if text != "":
		words["lines"].append(Wording.text_line(text))


# --- The Heir and the slots (10.5) ---


## Under the tick box, when a Character is created who may be the Heir. Only for a game
## with succession data.
static func heir_note(record: Dictionary) -> String:
	var heir := _living_heir(record)
	return _NO_HEIR_NOTE if heir.is_empty() else "%s is the Heir now." % heir["name"]


## On the record sheet, under the Characters. Only for a game with succession data.
static func heir_line(record: Dictionary) -> String:
	var heir := _living_heir(record)
	return _NO_HEIR_LINE if heir.is_empty() else "Heir: %s" % heir["name"]


## "3 of 4 slots used", and once a slot is lost also "The line began with 5." For every
## game.
static func slots_lines(record: Dictionary, limits: Dictionary) -> Array[String]:
	var slots: int = record["slots"]
	var began_with: int = limits["MAX_ACTIVE_CONTAINERS"]
	var lines: Array[String] = ["%d of %d slots used" % [_active(record).size(), slots]]
	if slots < began_with:
		lines.append("The line began with %d." % began_with)
	return lines


static func _living_heir(record: Dictionary) -> Dictionary:
	for item: Dictionary in record["traits"]:
		if (item.get("is_heir", false) and item["alive"]
				and not item.get("became_wizard", false)):
			return item
	return {}


static func _active(record: Dictionary) -> Array:
	return record["containers"].filter(func(container: Dictionary) -> bool:
		return container["state"] == "active")


# --- The line, and the end (10.6) ---


## One row for each wizard, for under LINE_HEADING. is_over is whether the game has
## ended.
static func line_rows(line: Array, is_over: bool) -> Array[String]:
	var rows: Array[String] = []
	for i: int in line.size():
		var fate := "the last of the line" if is_over else "the wizard now"
		var death: Dictionary = line[i]["death"]
		if not death.is_empty():
			var why := "because the prompt said so"
			if death["reason"] == "unpaid_cost":
				why = "unable to %s" % Wording.costs_text(death["cause"])
			fate = "died on %s, %s" % [_place(death), why]
		rows.append("%d. %s: %s" % [i + 1, wizard_name(line[i], true), fate])
	return rows


## Over what one wizard wrote: "The first wizard", or "Wren, wizard 2 of the line".
## number is the "wizard" of their lines in the history.
static func wizard_heading(line: Array, number: int) -> String:
	var wizard: Dictionary = line[number - 1]
	if wizard["name"] == "":
		return wizard_name(wizard, true)
	return "%s, wizard %d of the line" % [wizard["name"], number]


## Why the game ended, for every reason. prompt_limit is the pack's, or null.
## has_succession is whether the game has succession data.
static func ending_text(summary: Dictionary, limits: Dictionary, prompt_limit: Variant,
		has_succession: bool) -> String:
	var line: Array = summary["line"]
	var text := ""
	match summary["reason"]:
		"unpaid_cost":
			if not has_succession:
				return Wording.cause_text(summary, prompt_limit)
			text = ("%s asked for a cost: %s. %s had nothing left that could pay it, and died."
					% [Wording.prompt_heading(summary["prompt"], summary["entry"]),
					Wording.costs_text(summary["cause"]), wizard_name(line[-1], true)])
		"prompt_death":
			text = ("%s said that you die, and %s died."
					% [Wording.prompt_heading(summary["prompt"], summary["entry"]),
					wizard_name(line[-1])])
		"no_slot_to_lose":
			return ("%s died on %s, and %s took over. The line had %s and had to lose one."
					+ " It cannot go on with fewer than %d, so it ends here.") % [
					wizard_name(line[-2], true), _place(summary), wizard_name(line[-1]),
					Wording.slots_text(summary["record"]["slots"]), limits["MIN_LINE_SLOTS"]]
		_:
			return Wording.cause_text(summary, prompt_limit)
	return "%s %s" % [text, _NO_LIVING_HEIR] if has_succession else text


## "prompt 5, second entry", from anything with a "prompt" and an "entry".
static func _place(at: Dictionary) -> String:
	return Wording.lower_first(Wording.prompt_heading(at["prompt"], at["entry"]))
