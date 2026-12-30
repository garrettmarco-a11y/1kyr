extends RefCounted
## Dice, the marker and repeat visits. Case numbers are those of
## hub/specs/prompts-and-movement.md, section 13. Starting positions are reached
## by real rolls: "visits" lists the prompts landed on, in order.

const LIMITS := {"FORWARD_DIE_SIDES": 10, "BACK_DIE_SIDES": 6}
## The Stage 1 shape.
const SHAPE: Array[int] = [3, 1, 3, 3, 3, 3, 3, 3]
const ALL_USED_ENDING_ON_3: Array[int] = [
	1, 1, 1, 2, 4, 4, 4, 5, 5, 5, 6, 6, 6, 7, 7, 7, 8, 8, 8, 3, 3, 3]


# --- Movement ---

func test_case_01_zero_stays_on_a_new_game() -> String:
	return _check([], [5, 5], [1, 1])


func test_case_02_forward() -> String:
	return _check([], [7, 4], [4, 1])


func test_case_03_zero_is_a_repeat_visit() -> String:
	return _check([5], [3, 3], [5, 2])


func test_case_04_back_to_a_visited_prompt() -> String:
	return _check([4, 6], [2, 4], [4, 2])


func test_case_05_stops_at_the_first() -> String:
	return _check([], [2, 6], [1, 1], {"stopped_at_first": true})


func test_case_06_stops_at_the_first_on_a_repeat_visit() -> String:
	return _check([1, 3], [1, 6], [1, 2], {"stopped_at_first": true})


func test_case_07_exactly_the_last_prompt() -> String:
	return _check([6], [3, 1], [8, 1])


func test_case_08_wraps() -> String:
	return _check([7], [4, 1], [2, 1], {"went_past_last": true})


func test_case_09_wraps_twice() -> String:
	return _check([8], [10, 1], [1, 1], {"went_past_last": true})


func test_case_10_passes_a_used_up_prompt() -> String:
	return _check([2, 1], [2, 1], [3, 1], {"passed": [2]})


func test_case_11_zero_on_a_used_up_prompt() -> String:
	return _check([4, 4, 4], [6, 6], [5, 1], {"passed": [4]})


## The dice point at the last prompt exactly, so the move is not past it.
func test_case_12_passes_on_beyond_the_last() -> String:
	return _check([1, 8, 8, 8, 5], [4, 1], [1, 2], {"passed": [8]})


func test_case_13_passes_several() -> String:
	return _check([1, 1, 1, 7, 7, 7, 8, 8, 8, 6], [2, 1], [2, 1], {"passed": [7, 8, 1]})


func test_case_14_moves_back_and_passes_forward() -> String:
	return _check([4, 4, 4, 6], [1, 3], [5, 1], {"passed": [4]})


func test_case_15_stops_at_the_first_then_passes() -> String:
	return _check([1, 1, 1, 2], [1, 6], [3, 1], {"stopped_at_first": true, "passed": [1, 2]})


func test_case_16_the_next_roll_counts_from_the_landing() -> String:
	var movement := _new_game()
	var problem := _visit(movement, [1, 8, 8, 8, 5])
	if problem != "":
		return problem
	movement.roll_known(4, 1)
	return _check_roll(movement, [2, 1], [2, 1])


func test_case_17_no_entries_left_anywhere() -> String:
	var movement := _new_game()
	var problem := _visit(movement, ALL_USED_ENDING_ON_3)
	if problem == "":
		problem = _same(movement.used_counts(), SHAPE)
	if problem != "":
		return problem
	return _check_roll(movement, [4, 2], [0, 0],
			{"no_entries_left": true, "passed": [5, 6, 7, 8, 1, 2, 3, 4]})


func test_case_18_no_wrap_stops_at_the_last() -> String:
	return _check([7], [10, 1], [8, 1], {"went_past_last": true}, _new_game(SHAPE, false))


func test_case_19_no_wrap_and_none_left_ahead() -> String:
	return _check([8, 8, 8, 7], [10, 1], [0, 0],
			{"no_entries_left": true, "went_past_last": true, "passed": [8]},
			_new_game(SHAPE, false))


func test_case_20_the_length_comes_from_the_pack() -> String:
	return _check([3], [10, 1], [3, 2], {"went_past_last": true}, _new_game([3, 3, 3]))


## In cases 18 and 19 the dice point at 16, which would also wrap to prompt 8.
## Here they point at 10, which would wrap to prompt 2.
func test_no_wrap_stops_at_the_last_where_wrapping_would_not() -> String:
	return _check([7], [4, 1], [8, 1], {"went_past_last": true}, _new_game(SHAPE, false))


func test_no_wrap_and_none_left_where_wrapping_would_find_one() -> String:
	return _check([8, 8, 8, 7], [4, 1], [0, 0],
			{"no_entries_left": true, "went_past_last": true, "passed": [8]},
			_new_game(SHAPE, false))


func test_no_wrap_passes_forward_to_a_later_prompt() -> String:
	return _check([4, 4, 4, 6], [1, 3], [5, 1], {"passed": [4]}, _new_game(SHAPE, false))


# --- Dice ---

func test_case_21_draws_the_d10_then_the_d6() -> String:
	for seed_value in 50:
		var rng := _rng(seed_value)
		var second := _rng(seed_value)
		var dice := [second.randi_range(1, 10), second.randi_range(1, 6)]
		var result: Dictionary = Movement.new(SHAPE, true, rng, LIMITS).roll()
		var problem := _same(
				[result.get("forward_die"), result.get("back_die"), rng.state],
				dice + [second.state])
		if problem != "":
			return "seed %d: %s" % [seed_value, problem]
	return ""


func test_case_22_a_known_roll_draws_nothing() -> String:
	var rng := _rng(1)
	var state := rng.state
	var movement := Movement.new(SHAPE, true, rng, LIMITS)
	var problem := _check_roll(movement, [7, 4], [4, 1])
	return problem if problem != "" else _same(rng.state, state)


func test_case_23_bad_roll_changes_nothing() -> String:
	# On a new game, and again once the marker has moved.
	for visits: Array in [[], [4, 6]]:
		var rng := _rng(1)
		var movement := Movement.new(SHAPE, true, rng, LIMITS)
		var problem := _visit(movement, visits)
		if problem != "":
			return problem
		var before := [movement.marker(), movement.used_counts(), rng.state]
		for dice: Array in [[0, 3], [11, 3], [5, 0], [5, 7]]:
			problem = _same(movement.roll_known(dice[0], dice[1]), {"error": "bad_roll"})
			if problem == "":
				problem = _same([movement.marker(), movement.used_counts(), rng.state], before)
			if problem != "":
				return "%s: %s" % [dice, problem]
	return ""


## The rolls only: the prompt limit belongs to the turn engine.
func test_case_25_twelve_rolls_from_seed_1() -> String:
	var past := {"went_past_last": true}
	var turns := [
		# dice, from, prompt and entry, marks
		[[8, 1], 1, [8, 1], {}],
		[[10, 5], 8, [5, 1], past],
		[[10, 6], 5, [1, 1], past],
		[[6, 6], 1, [1, 2], {}],
		[[2, 6], 1, [1, 3], {"stopped_at_first": true}],
		[[6, 5], 1, [2, 1], {}],
		[[9, 4], 2, [7, 1], {}],
		[[4, 4], 7, [7, 2], {}],
		[[9, 1], 7, [7, 3], past],
		[[9, 4], 7, [4, 1], past],
		[[8, 3], 4, [3, 1], {"went_past_last": true, "passed": [1, 2]}],
		[[10, 2], 3, [3, 2], past],
	]
	var movement := Movement.new(SHAPE, true, _rng(1), LIMITS)
	for i in turns.size():
		var turn: Array = turns[i]
		var problem := _same(movement.roll(), _result(turn[0], turn[1], turn[2], turn[3]))
		if problem == "":
			problem = _same(movement.marker(), turn[2][0])
		if problem != "":
			return "turn %d: %s" % [i + 1, problem]
	return _same(movement.used_counts(), [3, 1, 2, 1, 1, 0, 3, 1])


func test_the_dice_sizes_come_from_the_limits() -> String:
	var limits := {"FORWARD_DIE_SIDES": 4, "BACK_DIE_SIDES": 3}
	var rng := _rng(5)
	var second := _rng(5)
	var movement := Movement.new([100], true, rng, limits)
	for i in 50:
		var dice := [second.randi_range(1, 4), second.randi_range(1, 3)]
		var result: Dictionary = movement.roll()
		var problem := _same([result.get("forward_die"), result.get("back_die")], dice)
		if problem != "":
			return problem
	return _same([movement.roll_known(5, 1), movement.roll_known(1, 4),
			movement.roll_known(4, 3).get("error")],
			[{"error": "bad_roll"}, {"error": "bad_roll"}, ""])


# --- Reading ---

func test_a_new_game_starts_on_prompt_1_with_nothing_used() -> String:
	var movement := _new_game()
	return _same([movement.marker(), movement.used_counts()], [1, [0, 0, 0, 0, 0, 0, 0, 0]])


func test_lists_are_copies() -> String:
	var counts := [1, 1]
	var movement := _new_game(counts)
	counts[0] = 5
	movement.used_counts()[0] = 1
	var problem := _same(movement.used_counts(), [0, 0])
	if problem != "":
		return problem
	movement.roll_known(1, 1)
	return _check_roll(movement, [1, 1], [2, 1], {"passed": [1]})


# --- Helpers ---

func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _new_game(counts: Array = SHAPE, wraps := true) -> Movement:
	return Movement.new(counts, wraps, _rng(1), LIMITS)


## Makes the visits, then checks one known roll.
func _check(visits: Array, dice: Array, shown: Array, marks := {},
		movement := _new_game()) -> String:
	var problem := _visit(movement, visits)
	return problem if problem != "" else _check_roll(movement, dice, shown, marks)


## Rolls the marker onto each prompt in turn. Each must have an entry left.
func _visit(movement: Movement, prompts: Array) -> String:
	for prompt: int in prompts:
		var move := prompt - movement.marker()
		var forward_die := maxi(1, 1 + move)
		var result: Dictionary = movement.roll_known(forward_die, forward_die - move)
		if result.get("prompt") != prompt:
			return "setup: expected to land on %d, got %s" % [prompt, result]
	return ""


## Checks the whole result, the marker and the used entries after one known roll.
## "shown" is the prompt and the entry, or [0, 0] for none.
func _check_roll(movement: Movement, dice: Array, shown: Array, marks := {}) -> String:
	var from := movement.marker()
	var used := movement.used_counts()
	var problem := _same(movement.roll_known(dice[0], dice[1]), _result(dice, from, shown, marks))
	if problem != "":
		return problem
	var marker := from
	if shown[0] > 0:
		marker = shown[0]
		used[marker - 1] = shown[1]
	return _same([movement.marker(), movement.used_counts()], [marker, used])


## The expected result. Marks that are left out are not set.
func _result(dice: Array, from: int, shown: Array, marks: Dictionary) -> Dictionary:
	var result := {
		"error": "",
		"forward_die": dice[0],
		"back_die": dice[1],
		"move": dice[0] - dice[1],
		"from": from,
		"prompt": shown[0],
		"entry": shown[1],
		"passed": [],
		"stopped_at_first": false,
		"went_past_last": false,
		"no_entries_left": false,
	}
	result.merge(marks, true)
	return result


func _same(actual: Variant, expected: Variant) -> String:
	return "" if actual == expected else "expected %s, got %s" % [expected, actual]


# --- The state (save-and-resume.md, 2.5) ---


func test_a_movement_made_again_goes_on_the_same() -> String:
	var limits := {"FORWARD_DIE_SIDES": 4, "BACK_DIE_SIDES": 6}
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var first := Movement.new(SHAPE, true, rng, limits)
	first.roll()
	first.roll()
	var data := first.to_data()
	var before := data.duplicate(true)
	var other_rng := RandomNumberGenerator.new()
	other_rng.seed = rng.seed
	other_rng.state = rng.state
	# As from a file, the list is untyped.
	var from_file := {"marker": data["marker"], "used": [] + data["used"]}
	var second := Movement.from_data(SHAPE, true, other_rng, limits, from_file)
	if other_rng.state != rng.state:
		return "making it again drew from the generator"
	data["used"].fill(9)
	from_file["used"].fill(9)
	var problem := _same([first.to_data(), second.to_data()], [before, before])
	for i: int in 10:
		if problem == "":
			problem = _same(second.roll(), first.roll())
	if problem == "":
		problem = _same(second.to_data(), first.to_data())
	return problem if problem != "" else _same(second.roll_known(5, 1), {"error": "bad_roll"})
