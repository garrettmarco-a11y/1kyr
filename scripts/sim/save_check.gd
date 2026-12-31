class_name SaveCheck
extends RefCounted
## Whether the data of a save fits: hub/specs/save-and-resume.md, 8.2, and
## hub/specs/succession.md, 9.3. The data has the form of version 2; that of a version 1
## file is brought to it before it comes here (save_upgrade.gd). Hand fits to the save
## folder, which then calls a file that does not fit damaged:
##   SaveFiles.new(folder, SaveCheck.fits)
##
## The data is what save_files_format.gd reads: dictionaries, lists, text, ints,
## true, false and null, at any depth. Nothing else about it is taken for granted.
## Nothing is changed, and no game is made.
##
## Data that fits can be handed to Game.from_data() or Creation.from_draft(). Not
## judged are the numbers in the limits, the record by those limits, what is inside
## the pack beyond what is needed here, and whether the open request is the one the
## rules would ask now.

## More questions than any pack asks. Creation makes them all before it looks at the
## draft, so a huge count would keep the program busy for ever.
const MAX_QUESTIONS := 10000

## For each stage of a succession: which of the five steps it is, and the requests that
## may be open in it (succession.md, 9.1).
const STAGES := {
	"skills": {"step": 2, "requests": ["create_trait"]},
	"encounters": {"step": 3, "requests": ["write_entry", "place_entry"]},
	"keep_project": {"step": 4, "requests": ["keep_project"]},
	"experiment": {
		"step": 4, "requests": ["write_entry", "place_entry", "uncheck_after_completion"],
	},
	"fit_before_price": {
		"step": 4, "requests": ["give_up_container", "save_entry", "drop_archived"],
	},
	"price": {"step": 5, "requests": ["choose_trait"]},
	"fit_after_price": {
		"step": 5, "requests": ["give_up_container", "save_entry", "drop_archived"],
	},
}


static func fits(data: Variant) -> bool:
	# This settles every field, type and fixed word, and what is null in which phase.
	if not SaveCheckForms.fits(data, "save"):
		return false
	if data["phase"] == "creation":
		return _draft_fits(data["draft"], data["pack"]["creation"], data["limits"])
	return _game_fits(data["game"], data["pack"]["prompts"], data["screen"]["roll"]) \
			and _line_fits(data["game"]) \
			and _succession_fits(data["game"], data["pack"]["succession"])


# --- Creation ---

static func _draft_fits(draft: Dictionary, creation: Variant, limits: Dictionary) -> bool:
	if not SaveCheckForms.fits(creation, "creation data"):
		return false
	var questions := 0
	for step: Dictionary in creation["steps"]:
		if not Creation.GROUP_KINDS.has(step["kind"]):
			continue
		for group: Dictionary in step["ask"]:
			# Each count is looked at alone too, so that the sum cannot overflow.
			if group["count"] > MAX_QUESTIONS:
				return false
			questions += group["count"]
	if questions > MAX_QUESTIONS:
		return false
	return Creation.from_draft(creation, limits, draft)["error"] == ""


# --- A game ---

static func _game_fits(game: Dictionary, prompts: Array, roll: Dictionary) -> bool:
	if not SaveCheckForms.fits(prompts, "list of prompt"):
		return false
	var containers: Dictionary = game["containers"]
	return _state_fits(game) \
			and _place_fits(game, prompts) \
			and _roll_fits(roll, prompts) \
			and _lists_fit(game["lists"]) \
			and _ids(game["traits"]["list"]).size() == game["traits"]["list"].size() \
			and _containers_fit(containers) \
			and _is_known(game["completion"]["project_id"], _ids(containers["containers"]))


## What is open and what is over, as the state says.
static func _state_fits(game: Dictionary) -> bool:
	var is_answering: bool = game["state"] == "answering"
	var is_over: bool = game["state"] == "game_over"
	return game["request"].is_empty() != is_answering \
			and game["lists"].is_empty() != is_answering \
			and game["ending"].is_empty() != is_over \
			and (not is_answering or game["request"].has("step"))


static func _place_fits(game: Dictionary, prompts: Array) -> bool:
	var used: Array = game["movement"]["used"]
	if used.size() != prompts.size():
		return false
	for i in used.size():
		if used[i] > prompts[i]["entries"].size():
			return false
	var marker: int = game["movement"]["marker"]
	if marker < 1 or marker > prompts.size():
		return false
	# Between two prompts the entry is only left over.
	return game["state"] != "answering" or _is_shown(marker, game["visit"]["entry"], prompts)


## The screen shows the prompt of the last roll, so it must be there.
static func _roll_fits(roll: Dictionary, prompts: Array) -> bool:
	return roll.is_empty() or roll["no_entries_left"] \
			or _is_shown(roll["prompt"], roll["entry"], prompts)


static func _is_shown(prompt: int, entry: int, prompts: Array) -> bool:
	return prompt >= 1 and prompt <= prompts.size() \
			and entry >= 1 and entry <= prompts[prompt - 1]["entries"].size()


## The outermost list belongs to the prompt entry, the others to a step.
static func _lists_fit(lists: Array) -> bool:
	for i in lists.size():
		var list: Dictionary = lists[i]
		if list["at"] > list["steps"].size() or list["step"].is_empty() != (i == 0):
			return false
		if i > 0 and not list["step"]["kind"] in ["choice", "optional", "condition"]:
			return false
	return true


# --- The line and a succession: succession.md, 9.3 ---

static func _line_fits(game: Dictionary) -> bool:
	var line: Array = game["line"]
	for i in line.size() - 1:
		if line[i]["death"].is_empty():
			return false

	# Every wizard but the first was a Character, and each such Character is a wizard.
	var wizards := {}
	for item: Dictionary in game["traits"]["list"]:
		if item["kind"] == "character" and item["became_wizard"]:
			wizards[item["id"]] = true
	var later: Array = line.slice(1).map(
			func(wizard: Dictionary) -> String: return wizard["character_id"])
	if line[0]["character_id"] != "" or wizards.size() != later.size() \
			or not _are_known(later, wizards):
		return false

	for written: Dictionary in game["history"]:
		if written["wizard"] > line.size():
			return false
	return true


static func _succession_fits(game: Dictionary, asked_for: Variant) -> bool:
	var succession: Dictionary = game["succession"]
	var request: Dictionary = game["request"]
	var is_asking: bool = request.get("step_kind", "") == "succession"
	if succession.is_empty() == is_asking:
		return false
	# The fields that only a request of a succession has.
	for field: String in ["succession_step", "number", "total"]:
		if request.has(field) != is_asking:
			return false
	if request.has("too_many") != (is_asking and request["kind"] == "give_up_container"):
		return false
	if not is_asking:
		return true

	# A request is open, so the state is "answering": _state_fits() saw to that.
	if asked_for == null or game["line"].size() == 1:
		return false
	var stage: Dictionary = STAGES[succession["stage"]]
	var total := _asked_in(succession["stage"], asked_for)
	return stage["requests"].has(request["kind"]) \
			and request["succession_step"] == stage["step"] \
			and succession["number"] <= total \
			and request["number"] == succession["number"] \
			and request["total"] == total


## How many Skills or Encounters the pack asks for; 1 in every other stage.
static func _asked_in(stage: String, asked_for: Dictionary) -> int:
	match stage:
		"skills":
			var skills := 0
			for group: Dictionary in asked_for["skills"]["ask"]:
				skills += group["count"]
			return skills
		"encounters":
			return asked_for["encounters"].size()
	return 1


# --- Ids ---

static func _containers_fit(data: Dictionary) -> bool:
	var containers := _ids(data["containers"])
	var entries := _ids(data["entries"])
	# These two share their numbering, so their ids differ. A trait may have the same
	# id as one of them: the rules for new ids do not look there.
	if containers.merged(entries).size() != data["containers"].size() + data["entries"].size():
		return false

	# No entry is in two places, or twice in one.
	var placed: Array = data["archive"].duplicate()
	for container: Dictionary in data["containers"]:
		placed.append_array(container["entries"])
	if not _are_known(placed, entries):
		return false
	for entry: Dictionary in data["entries"]:
		# Only an entry that was never placed has no container.
		if not containers.has(entry["container_id"]) \
				and (entry["container_id"] != "" or entry["state"] != "pending"):
			return false

	for field: String in ["entry_id", "saving"]:
		if not _is_known(data[field], entries):
			return false
	for field: String in ["moved", "changed_entries"]:
		if not _are_known(data[field], entries):
			return false
	for field: String in ["changed_containers", "completed", "just_completed"]:
		if not _are_known(data[field], containers):
			return false
	return _is_known(data["giving_up"], containers)


## The ids of these things, as keys. Fewer than the things if one is repeated.
static func _ids(things: Array) -> Dictionary:
	var ids := {}
	for thing: Dictionary in things:
		ids[thing["id"]] = true
	return ids


## For a field that may be "".
static func _is_known(id: String, ids: Dictionary) -> bool:
	return id == "" or ids.has(id)


## Whether each id is that of a thing, and none is given twice.
static func _are_known(list: Array, ids: Dictionary) -> bool:
	var seen := {}
	for id: String in list:
		if seen.has(id) or not ids.has(id):
			return false
		seen[id] = true
	return true
