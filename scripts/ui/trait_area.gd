class_name TraitArea
extends ScrollContainer
## "Your traits so far": what a starting entry can be about, for reading only, as in
## hub/specs/play-screen.md, section 18.5.
##
## The reminder that belongs to it must stay visible while this area scrolls, so it is
## not inside. The caller makes it once and puts it right under the area, in the same
## column:
##
##   var area := TraitArea.new()
##   area.size_flags_vertical = Control.SIZE_EXPAND_FILL
##   column.add_child(area)
##   column.add_child(TraitArea.make_reminder())
##
## and shows or hides both together. The reminder's text never changes.

var _lines := UiParts.column()


func _init() -> void:
	name = "TraitArea"
	# Names are the player's own words, never keys to translate.
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	UiParts.scroll_by_keys(self)
	_lines.add_theme_constant_override("separation", 0)
	add_child(_lines)


## The line under the area, a control named "Reminder".
static func make_reminder() -> Label:
	var made := UiParts.line(CreationWording.REMINDER)
	made.name = "Reminder"
	return made


## Shows these traits in place of those shown before. wizard is the wizard so far, as
## from Creation.wizard(), and limits are those this creation was made with.
func show_traits(wizard: Dictionary, limits: Dictionary) -> void:
	UiParts.clear(_lines)
	_lines.add_child(UiParts.heading(CreationWording.TRAITS_HEADING))
	# In the order of 18.5, with every field that the wording needs.
	var traits := Traits.new(limits, wizard).all_traits()
	var names := {}
	for item: Dictionary in traits:
		names[item["id"]] = item["name"]
	for item: Dictionary in traits:
		_lines.add_child(UiParts.line(Wording.trait_line(item, names, "", true)))
