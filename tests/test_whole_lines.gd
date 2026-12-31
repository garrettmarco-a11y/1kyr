extends RefCounted
## Costs that kill in the Ritual prompts, and whole lines of wizards. Case numbers are those
## of hub/specs/succession.md, section 13. After every succession here the class Player
## checks the table of 5.8.

const Whole := preload("res://tests/test_whole_lines_play.gd")
const Lines := Whole.Lines
const Player := Whole.Player

const TEXT := Lines.TEXT
const NEW := Lines.NEW
const CHECK := Lines.CHECK
const LOSE_RESOURCE := Lines.LOSE_RESOURCE
const LOSE_SKILL := {"kind": "lose_skill"}
const ASH := {"name": "Ash", "type": "magical", "disposition": "hostile"}

## The rows of section 12: prompt, entry, step, how many Skills the wizard has, the answers
## that lead to the death, the kind of the step that kills, and the costs of a choice.
const COSTS := [
	[1, 2, 1, 0, [], "choice", [CHECK, LOSE_RESOURCE]],
	[3, 3, 3, 0, [TEXT, NEW], "check_skill", []],
	[3, 3, 4, 1, [TEXT, NEW, "read_the_room"], "lose_resource", []],
	[4, 1, 2, 0, [1, TEXT, NEW], "choice", [LOSE_RESOURCE, LOSE_SKILL]],
	[4, 2, 3, 0, [ASH, TEXT, NEW], "check_skill", []],
	[4, 3, 1, 0, [], "check_skill", []],
	[5, 1, 2, 0, [Lines.ORLA], "choice", [CHECK, LOSE_RESOURCE]],
	[5, 2, 2, 0, [TEXT, NEW], "lose_resource", []],
	[5, 3, 1, 0, [], "choice", [LOSE_RESOURCE]],  # losing an Experiment is no cost
	[7, 3, 1, 0, [], "choice", [CHECK, LOSE_RESOURCE]],
	[7, 3, 1, 1, [1, "read_the_room"], "choice", [CHECK, LOSE_RESOURCE]],
]
const ROW_WITHOUT_PROJECTS := 9
## Prompts answered before, so that the turn of the death can be told from 1.
const COUNT := 4

const REASONS := [
	"unpaid_cost", "prompt_death", "no_slot_to_lose", "last_relationship_lost", "prompt_limit",
	"no_entries_left",
]

var _script_errors := Whole.Shared.ScriptErrors.new()


# --- Costs that kill ---


func test_case_65_every_cost_that_can_kill() -> String:
	var pack := Whole.ritual()
	var problems := ""
	for i: int in COSTS.size():
		var row: Array = COSTS[i]
		var wizard := Lines.bare(row[3])
		if i + 1 == ROW_WITHOUT_PROJECTS:
			wizard["projects"] = []
		var p := Player.new(pack, 1, wizard)
		p.at(1, {row[0]: row[1] - 1}, COUNT)
		p.roll(row[0], 1)
		p.eq("shown", [p.last["roll"].get("prompt"), p.last["roll"].get("entry")], [row[0], row[1]])
		for value: Variant in row[4]:
			p.eq("wizards before the death", p.g.line().size(), 1)
			p.say(value)
		var cause := Lines.unpaid(row[5])
		if not row[6].is_empty():
			cause["costs"] = row[6]
		p.eq("line", p.g.line(), [
			{"name": "", "character_id": "", "death": {
				"reason": "unpaid_cost", "cause": cause, "prompt": row[0], "entry": row[1],
				"turn": COUNT + 1,
			}},
			{"name": "Wren", "character_id": "wren", "death": {}},
		])
		p.asks_in(2, "create_trait", [], {"step": row[2], "number": 1, "total": 3})
		p.eq("last step reported", p.steps().back(), [row[2], row[5], "died"])
		p.eq("count at the death", p.g.count(), COUNT)
		p.succeed()
		p.ready(COUNT + 1)
		# No Tradition is held, so the price is a slot.
		p.eq("deaths and prices", [p.deaths, p.prices], [1, ["slot"]])
		if p.finish() != "":
			problems += "\n    row %d: %s" % [i + 1, p.finish()]
	return problems


# --- Whole games ---


func test_case_66_whole_games_with_many_deaths() -> String:
	var pack := Whole.deadly_ritual()
	var untouched := pack.duplicate(true)
	var answers := RandomNumberGenerator.new()
	var problems := ""
	var longest := 0
	var prices := {}
	for with_seed: int in range(1, Whole.GAMES + 1):
		answers.seed = Whole.ANSWERS + with_seed
		var p := Player.new(pack, with_seed)
		var actions := 0
		while p.g.state() != "game_over" and p.problems.is_empty() and actions < 1000:
			actions += 1
			if p.g.state() == "ready_to_roll":
				p.roll_dice()
			else:
				p.say(Player.picked_answer(p.g.request(), answers))
		var reason: String = p.g.summary().get("reason", "")
		p.eq("the reason is a known one", REASONS.has(reason), true)
		p.eq("the limit", reason == "prompt_limit", p.g.count() == 12)
		# Every wizard but the last was succeeded, and the last died if a death ended it.
		p.eq("successions", p.prices.size(), p.g.line().size() - 1)
		p.eq("the last wizard is dead", not p.g.line()[-1]["death"].is_empty(),
				reason in ["unpaid_cost", "prompt_death"])
		p.eq("the pack", pack, untouched)
		longest = maxi(longest, p.g.line().size())
		for price: String in p.prices:
			prices[price] = true
		if p.finish() != "":
			problems += "\n    seed %d: %s" % [with_seed, p.finish()]
	if longest < 3:
		problems += "\n    no game had three wizards; the longest line has %d" % longest
	for price: String in ["slot", "none"]:
		if not prices.has(price):
			problems += "\n    the price was never \"%s\"" % price
	return problems


func test_case_61_five_wizards_as_the_table_says() -> String:
	var p := Player.new(Whole.five_wizards())
	while p.g.state() != "game_over" and p.problems.is_empty():
		p.roll_dice()
		p.to_the_end_of_the_prompt()
	p.ended("no_slot_to_lose")
	p.eq("wizards", p.g.line().size(), 5)
	p.eq("prices", p.prices, ["slot", "slot", "slot", "line"])
	p.eq("slots", p.slots(), 2)
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
