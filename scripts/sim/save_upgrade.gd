class_name SaveUpgrade
extends RefCounted
## Brings the data of a version 1 save to the form of version 2, in memory: section 9.2
## of hub/specs/succession.md. A version 1 save is a game begun before there were
## successions. Its pack has no succession data, so a death still ends it.
##
## Only what the new fields need is looked at here. Whether the result fits is judged
## afterwards by the rules of version 2, as for any other save.


## The data in the form of version 2, as a copy, or null if something that the new
## fields need is missing or has another type, or if one of them is already there.
static func to_version_2(data: Dictionary) -> Variant:
	var made := data.duplicate(true)
	var fits := _add(made.get("pack"), "succession", null) \
			and _add(made.get("limits"), "MIN_LINE_SLOTS", 2)
	var phase: Variant = made.get("phase")
	if fits and not (phase is String and phase == "creation"):
		fits = _add_to_game(made)
	return made if fits else null


static func _add_to_game(data: Dictionary) -> bool:
	var game: Variant = data.get("game")
	var slots: Variant = data["limits"].get("MAX_ACTIVE_CONTAINERS")
	if not game is Dictionary or not slots is int:
		return false
	var line: Variant = _line(data.get("wizard"), game.get("ending"))
	var traits: Variant = game.get("traits")
	return line != null \
			and _add(game, "line", line) \
			and _add(game, "succession", {}) \
			and _add(game.get("visit"), "margin_ignored", 0) \
			and _add(game.get("containers"), "slots", slots) \
			and _add_to_each(game.get("history"), "wizard", 1) \
			and traits is Dictionary \
			and _add_to_each(traits.get("list"), "became_wizard", false, "character")


## The line of one wizard, or null if it cannot be made. They have died if the game
## ended with an unpaid cost, the only death there was.
static func _line(wizard: Variant, ending: Variant) -> Variant:
	if not wizard is Dictionary or not ending is Dictionary:
		return null
	var wizard_name: Variant = wizard.get("name", "")
	if not wizard_name is String:
		return null
	var death := {}
	if not ending.is_empty():
		var reason: Variant = ending.get("reason")
		if not reason is String:
			return null
		if reason == "unpaid_cost":
			for field: String in ["prompt", "entry", "count"]:
				if not ending.get(field) is int:
					return null
			if not ending.get("cause") is Dictionary:
				return null
			death = {
				"reason": reason,
				"cause": ending["cause"].duplicate(true),
				"prompt": ending["prompt"],
				"entry": ending["entry"],
				"turn": ending["count"] + 1,
			}
	return [{"name": wizard_name, "character_id": "", "death": death}]


## False if there is nothing to add the field to, or if it is there already.
static func _add(holder: Variant, field: String, value: Variant) -> bool:
	if not holder is Dictionary or holder.has(field):
		return false
	holder[field] = value
	return true


## The same for each item of a list, or only for those of one kind.
static func _add_to_each(list: Variant, field: String, value: Variant, kind := "") -> bool:
	if not list is Array:
		return false
	for item: Variant in list:
		if not item is Dictionary:
			return false
		var its_kind: Variant = item.get("kind")
		var is_meant: bool = kind == "" or (its_kind is String and its_kind == kind)
		if is_meant and not _add(item, field, value):
			return false
	return true
