class_name EndArea
extends VBoxContainer
## The left column once the game is over: why it ended, everything the player
## wrote, and starting over. hub/specs/play-screen.md, section 9.

signal start_over_pressed

var _list := ScrollContainer.new()
var _start_over := UiParts.button("Start over", start_over_pressed.emit)


## summary is that of the rules, and limit the pack's prompt limit or null.
func _init(summary: Dictionary, limit: Variant) -> void:
	add_theme_constant_override("separation", UiParts.GAP)
	add_child(UiParts.heading("The game is over"))
	add_child(UiParts.line(Wording.cause_text(summary, limit)))
	add_child(UiParts.line(Wording.answered_text(summary["count"], limit)))
	add_child(UiParts.heading("What you wrote"))

	_list.name = "HistoryList"
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiParts.scroll_by_keys(_list)
	add_child(_list)
	var lines := UiParts.column()
	_list.add_child(lines)
	for written: Dictionary in summary["history"]:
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
