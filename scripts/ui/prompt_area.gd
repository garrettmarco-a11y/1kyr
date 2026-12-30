class_name PromptArea
extends ScrollContainer
## The prompt entry the marker is on and its numbered steps, or the wizard before
## the first roll. hub/specs/play-screen.md, sections 3 and 5.

const MARK_WIDTH := 64
## The width of a mark that is followed by a reason.
const REASON_WIDTH := 170
const BORDER := 2
const BORDER_COLOR := Color(0.95, 0.8, 0.4)

var _content := UiParts.column()
var _now_row: Control = null


func _init() -> void:
	UiParts.scroll_by_keys(self)
	add_child(_content)


## wizard_name is "" for a wizard without one.
func show_start(wizard_name: String, concept: String) -> void:
	_clear()
	_content.add_child(UiParts.heading("Your wizard"))
	if wizard_name != "":
		_content.add_child(UiParts.line(wizard_name))
	_content.add_child(UiParts.line(concept))
	_content.add_child(UiParts.line("Your Characters, Skills, Resources and first entries are on"
			+ " the record sheet. Roll to find your first prompt."))


## rows are those of Wording.step_rows().
func show_prompt(title: String, text: String, rows: Array[Dictionary]) -> void:
	_clear()
	_content.add_child(UiParts.heading(title))
	_content.add_child(UiParts.line(text))
	for row: Dictionary in rows:
		var shown := _row(row)
		_content.add_child(shown)
		if row["mark"] == "Now":
			_now_row = shown


## Scrolls to the step marked "Now", if there is one. Sizes must be settled.
func scroll_to_now() -> void:
	if _now_row != null:
		UiParts.scroll_to(self, _now_row)


func _clear() -> void:
	_now_row = null
	UiParts.clear(_content)


func _row(row: Dictionary) -> Control:
	var number := Label.new()
	number.text = "%d." % row["number"]
	number.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	var status := UiParts.line(row["status"])
	status.size_flags_horizontal = Control.SIZE_FILL
	status.custom_minimum_size.x = MARK_WIDTH if row["status"] == row["mark"] else REASON_WIDTH

	var says := UiParts.column()
	says.add_theme_constant_override("separation", 0)
	for line: Dictionary in row["lines"]:
		says.add_child(UiParts.line(line["text"], line["indent"]))
	if row["note"] != "":
		says.add_child(UiParts.line(row["note"]))

	var parts := HBoxContainer.new()
	parts.add_theme_constant_override("separation", UiParts.GAP)
	for part: Control in [number, status, says]:
		parts.add_child(part)

	# Every row has room for the border, so that nothing moves when it appears.
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = BORDER_COLOR if row["mark"] == "Now" else Color.TRANSPARENT
	box.set_border_width_all(BORDER)
	box.set_content_margin_all(BORDER * 2)
	var framed := PanelContainer.new()
	framed.mouse_filter = Control.MOUSE_FILTER_PASS
	framed.name = "Step%d" % row["number"]
	framed.add_theme_stylebox_override("panel", box)
	framed.add_child(parts)
	return framed
