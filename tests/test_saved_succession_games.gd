extends RefCounted
## Whole games of several wizards, closed and opened again after every action: case 89 of
## hub/specs/succession.md, section 13, on the games of case 66, and case 61 played the same
## way. The games of case 66 without a reload are in test_whole_lines.gd.

const Whole := preload("res://tests/test_whole_lines_play.gd")
const Player := Whole.Player

var _script_errors := Whole.Shared.ScriptErrors.new()


## Plays both to the end with the same answers, and reloads p after every action. answer is
## given the game that is never reloaded.
func _play_both(p: Player, open: Player, answer: Callable) -> void:
	p.reload()
	var actions := 0
	while open.g.state() != "game_over" and p.problems.is_empty() and open.problems.is_empty() \
			and actions < 1000:
		actions += 1
		if open.g.state() == "ready_to_roll":
			p.eq("roll %d" % actions, p.roll_dice(), open.roll_dice())
		else:
			var value: Variant = answer.call(open)
			p.eq("answer %d" % actions, p.say(value), open.say(value))
		p.reload()
		p.eq("everything after action %d" % actions, p.look(), open.look())
	for game: Player in [p, open]:
		game.eq("state", game.g.state(), "game_over")
	p.eq("summary", p.g.summary(), open.g.summary())
	p.eq("prices", p.prices, open.prices)
	Whole.same_next_roll(p, open)


func test_case_89_a_reload_after_every_action() -> String:
	var pack := Whole.deadly_ritual()
	var answers := RandomNumberGenerator.new()
	var problems := ""
	var longest := 0
	for with_seed: int in range(1, Whole.GAMES + 1):
		answers.seed = Whole.ANSWERS + with_seed
		var p := Player.new(pack, with_seed)
		var open := Player.new(pack, with_seed)
		_play_both(p, open, func(game: Player) -> Variant:
			return Player.picked_answer(game.g.request(), answers))
		longest = maxi(longest, open.g.line().size())
		if p.finish() + open.finish() != "":
			problems += "\n    seed %d: %s%s" % [with_seed, p.finish(), open.finish()]
	return problems if longest >= 3 else problems + "\n    no game had three wizards"


func test_case_61_with_a_reload_after_every_action() -> String:
	var p := Player.new(Whole.five_wizards(), 3)
	var open := Player.new(Whole.five_wizards(), 3)
	_play_both(p, open, func(game: Player) -> Variant: return game.next_answer())
	p.ended("no_slot_to_lose")
	p.eq("wizards", p.g.line().size(), 5)
	return p.finish() + open.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
