class_name BoundSpellRow
extends VBoxContainer
## Bindungs- und Auslöser-Platz im Runen-Fenster eines Boss-Stabs (PRD Zauber, Auslöser,
## Runenwörter 5.1 und 5.5): links die Auslöser-Rune, ein Pfeil, rechts der gebundene Zauber,
## darunter ein Satz, was das Paar gerade tut (und dass ein gebundener Zauber ohne Auslöser nichts
## tut). Ein Klick auf einen Platz meldet sich über `slot_pressed`. Der Baustein kennt den
## `GameState` nicht; das Runen-Fenster ruft `show_pair`.

## Ein Platz wurde angeklickt (`RuneSocketing.BOUND_SLOT` oder `RuneSocketing.TRIGGER_SLOT`).
signal slot_pressed(slot_index: int)

var _heading: Label
var _trigger_slot: RuneSlotButton
var _bound_slot: RuneSlotButton
var _trigger_caption: Label
var _bound_caption: Label
var _link_label: Label
var _hint_label: Label


func _init() -> void:
	theme_type_variation = &"TightVBox"
	_heading = Label.new()
	_heading.theme_type_variation = &"DimLabel"
	add_child(_heading)
	# Bricht um wie die Plätze im Verbessern-Fenster, damit die Reihe es nicht breiter macht.
	var pair_row := HFlowContainer.new()
	pair_row.theme_type_variation = &"TileFlow"
	add_child(pair_row)
	_trigger_slot = _add_slot_column(pair_row, RuneSocketing.TRIGGER_SLOT)
	_trigger_caption = _trigger_slot.get_parent().get_child(1) as Label
	_link_label = Label.new()
	_link_label.theme_type_variation = &"AccentLabel"
	_link_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_link_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pair_row.add_child(_link_label)
	_bound_slot = _add_slot_column(pair_row, RuneSocketing.BOUND_SLOT)
	_bound_caption = _bound_slot.get_parent().get_child(1) as Label
	_hint_label = Label.new()
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_hint_label)


## Zeigt die beiden Plätze dieses Runensatzes mit den Runen aus `catalog` und den Texten aus `ui`.
func show_pair(rune_set: StaffRuneSet, catalog: RuneCatalog, ui: RuneUiConfig) -> void:
	_heading.text = ui.bound_heading.to_upper()
	_trigger_caption.text = ui.trigger_caption
	_bound_caption.text = ui.bound_caption
	_link_label.text = ui.bound_link_text
	_link_label.custom_minimum_size.y = ui.slot_size_px
	_link_label.add_theme_color_override(&"font_color", ui.accent_color)
	for slot in [_trigger_slot, _bound_slot] as Array[RuneSlotButton]:
		slot.custom_minimum_size = Vector2(ui.slot_size_px, ui.slot_size_px)
	var bound_item := catalog.get_item(RuneItemDef.skill_item_id(rune_set.bound_skill_rune_id))
	var trigger_item := catalog.get_trigger_item(rune_set.get_trigger_item_id())
	_bound_slot.show_rune(bound_item, true, ui.inactive_alpha)
	_bound_slot.tooltip_text = (
		ui.empty_bound_tooltip
		if bound_item == null
		else "%s\n%s\n%s" % [bound_item.display_name, bound_item.description, ui.remove_hint]
	)
	_trigger_slot.show_rune(trigger_item, true, ui.inactive_alpha)
	_trigger_slot.tooltip_text = (
		ui.empty_trigger_tooltip
		if trigger_item == null
		else (
			"%s\n%s\n%s\n%s"
			% [
				trigger_item.display_name,
				trigger_item.description,
				trigger_item.trigger_rune.describe_level(trigger_item.level),
				ui.remove_hint
			]
		)
	)
	_hint_label.text = _describe_pair(bound_item, trigger_item, ui)
	_hint_label.theme_type_variation = (
		&"DangerLabel" if bound_item != null and trigger_item == null else &"DimLabel"
	)


func get_bound_slot() -> RuneSlotButton:
	return _bound_slot


func get_trigger_slot() -> RuneSlotButton:
	return _trigger_slot


## Die Beschriftungen unter den Plätzen: Bindungsplatz, dann Auslöser-Platz.
func get_captions() -> Array[String]:
	return [_bound_caption.text, _trigger_caption.text] as Array[String]


func get_hint_text() -> String:
	return _hint_label.text


func _describe_pair(bound_item: ItemDef, trigger_item: ItemDef, ui: RuneUiConfig) -> String:
	if bound_item == null and trigger_item == null:
		return ui.bound_empty_text
	if trigger_item == null:
		return ui.bound_without_trigger_format.format({"spell": bound_item.short_name})
	if bound_item == null:
		return ui.trigger_without_bound_format.format({"trigger": trigger_item.short_name})
	return ui.bound_ready_format.format(
		{"spell": bound_item.short_name, "trigger": trigger_item.short_name}
	)


## Eine Spalte mit Platz und Beschriftung darunter (wie die Plätze der Unterstützungs-Runen).
func _add_slot_column(row: HFlowContainer, slot_index: int) -> RuneSlotButton:
	var column := VBoxContainer.new()
	column.theme_type_variation = &"TightVBox"
	row.add_child(column)
	var slot := RuneSlotButton.new()
	slot.slot_index = slot_index
	slot.theme_type_variation = &"InventoryButton"
	slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slot.pressed.connect(slot_pressed.emit.bind(slot_index))
	column.add_child(slot)
	var caption := Label.new()
	caption.theme_type_variation = &"DimLabel"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(caption)
	return slot
