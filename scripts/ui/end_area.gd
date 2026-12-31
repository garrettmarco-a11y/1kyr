class_name EndArea
extends VBoxContainer
## The left column once the game is over: why it ended, everything the player
## wrote, and starting over. hub/specs/play-screen.md, sections 9 and 25.

signal start_over_pressed

var _list := ScrollContainer.new()
var _start_over := UiParts.button("Start over", start_over_pressed.emit)


## summary is that of the rules, limits are those of the game, and prompt_limit is the
## pack's or null. has_succession is whether the game has succession data: only then is
## what was written grouped by wizard.
func _init(summary: Dictionary, limits: Dictionary, prompt_limit: Variant,
		has_succession: bool) -> void:
	add_theme_constant_override("separation", UiParts.GAP)
	add_child(UiParts.heading("The game is over"))
	var cause := UiParts.line(
			SuccessionWording.ending_text(summary, limits, prompt_limit, has_succession))
	cause.name = "CauseLine"
	add_child(cause)
	var count := UiParts.line(Wording.answered_text(summary["count"], prompt_limit))
	count.name = "CountLine"
	add_child(count)
	add_child(UiParts.heading("What you wrote"))

	_list.name = "HistoryList"
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiParts.scroll_by_keys(_list)
	add_child(_list)
	var lines := UiParts.column()
	_list.add_child(lines)
	var writer := 0
	for written: Dictionary in summary["history"]:
		# The history is oldest first, so each wizard's lines stand together.
		if has_succession and written["wizard"] != writer:
			writer = written["wizard"]
			var heading := UiParts.heading(SuccessionWording.wizard_heading(summary["line"], writer))
			heading.name = "WriterHeading%d" % writer
			lines.add_child(heading)
		lines.add_child(UiParts.line(Wording.history_heading(written)))
		lines.add_child(UiParts.line(written["text"], 1))
	if summary["history"].is_empty():
		lines.add_child(UiParts.line("The game ended before you wrote anything."))

	_start_over.name = "StartOverButton"
	add_child(_start_over)
	UiParts.link_arrows([_start_over])


## The controls in the order Tab goes through them. The list comes first, so that
## a stray key press does not throw the text away.
func controls() -> Array[Control]:
	return [_list, _start_over]
