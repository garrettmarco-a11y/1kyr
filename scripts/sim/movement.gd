class_name Movement
extends RefCounted
## Rolls the dice, moves the marker and says which prompt entry is shown.
## The rules are in hub/specs/prompts-and-movement.md, sections 2 to 5.
##
## Both ways to roll return a Dictionary. Its "error" is "bad_roll" for a given die
## that is out of range, and then it holds nothing else; otherwise "error" is ""
## and it also holds:
##   forward_die, back_die, move
##   from: the prompt the marker was on
##   prompt, entry: what is shown, both counted from 1, or both 0 if nothing is
##   passed: the used-up prompts passed, in order
##   stopped_at_first: the move pointed below the first prompt
##   went_past_last: the move itself pointed past the last prompt. Passing
##       used-up prompts beyond the last one does not set it.
##   no_entries_left: no entry was found, and the marker stayed where it was
##
## to_data() hands out {"marker", "used"} as plain data, and Movement.from_data()
## makes a Movement from it that goes on the same (save-and-resume.md, 2.5). The
## generator is not part of it: its seed and state are the caller's to keep.

const FIRST_PROMPT := 1

var _entry_counts: Array[int] = []
var _used_counts: Array[int] = []
var _wraps: bool
var _rng: RandomNumberGenerator
var _forward_sides: int
var _back_sides: int
var _marker := FIRST_PROMPT


## entry_counts holds the number of entries of each prompt, in order.
## limits holds FORWARD_DIE_SIDES and BACK_DIE_SIDES.
func _init(entry_counts: Array, wraps: bool, rng: RandomNumberGenerator,
		limits: Dictionary) -> void:
	_entry_counts.assign(entry_counts)
	_used_counts.resize(_entry_counts.size())
	_wraps = wraps
	_rng = rng
	_forward_sides = limits["FORWARD_DIE_SIDES"]
	_back_sides = limits["BACK_DIE_SIDES"]


## Makes a Movement again from what to_data() gave. The rest is as for new().
## Draws nothing.
static func from_data(entry_counts: Array, wraps: bool, rng: RandomNumberGenerator,
		limits: Dictionary, data: Dictionary) -> Movement:
	var made := Movement.new(entry_counts, wraps, rng, limits)
	made._marker = data["marker"]
	made._used_counts.assign(data["used"])
	return made


## The whole state as plain data, as a copy.
func to_data() -> Dictionary:
	return {"marker": _marker, "used": used_counts()}


## The number of the current prompt.
func marker() -> int:
	return _marker


## How many entries of each prompt are used, in prompt order, as a copy. Entries
## are used in order, so a count of 2 means the first and the second.
func used_counts() -> Array[int]:
	return _used_counts.duplicate()


## Draws both dice from the generator, the forward die first.
func roll() -> Dictionary:
	var forward_die := _rng.randi_range(1, _forward_sides)
	var back_die := _rng.randi_range(1, _back_sides)
	return _move(forward_die, back_die)


## Uses the given dice and draws nothing.
func roll_known(forward_die: int, back_die: int) -> Dictionary:
	if forward_die < 1 or forward_die > _forward_sides or back_die < 1 or back_die > _back_sides:
		return {"error": "bad_roll"}
	return _move(forward_die, back_die)


func _move(forward_die: int, back_die: int) -> Dictionary:
	var last := FIRST_PROMPT + _entry_counts.size() - 1
	var move := forward_die - back_die
	var pointed := _marker + move
	var target := maxi(pointed, FIRST_PROMPT)
	if target > last:
		target = wrapi(target, FIRST_PROMPT, last + 1) if _wraps else last
	var result := {
		"error": "",
		"forward_die": forward_die,
		"back_die": back_die,
		"move": move,
		"from": _marker,
		"prompt": 0,
		"entry": 0,
		"passed": [],
		"stopped_at_first": pointed < FIRST_PROMPT,
		"went_past_last": pointed > last,
		"no_entries_left": false,
	}
	var ahead := range(target, last + 1)
	if _wraps:
		ahead += range(FIRST_PROMPT, target)
	for prompt: int in ahead:
		var index := prompt - FIRST_PROMPT
		if _used_counts[index] < _entry_counts[index]:
			_used_counts[index] += 1
			_marker = prompt
			result["prompt"] = prompt
			result["entry"] = _used_counts[index]
			return result
		result["passed"].append(prompt)
	result["no_entries_left"] = true
	return result
