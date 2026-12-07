class_name GearAffixBlock
extends VBoxContainer
## Die gewürfelten Werte eines Stücks als Block (PRD Item-Affixe 7): oben abgesetzt der Grundwert,
## eine dünne Linie, darunter die Affixe. Jede Zeile hat den Wert und dahinter Tier und Bereich in
## der Farbe des Tiers („Leben +31“ „(T2, 30–39)“); „T2“ steht als Text da, die Farbe ist nie der
## einzige Träger. Im Infokasten (`ItemTooltip`) und im Detail-Fenster (`ItemDetailPanel`). Rechnet
## nichts: Die Zeilen baut `GearAffixLines`.

## Theme-Variante des Werts; der Tier-Vermerk nimmt dieselbe Größe in seiner Farbe.
@export var label_variation: StringName = &"InventoryTextLabel"
## Theme-Variante der Linie unter dem Grundwert.
@export var separator_variation: StringName = &""

var _tier_labels: Array[Label] = []


## Zeigt diese Zeilen, die erste als Grundwert über der Linie. Leer = kein Block.
func show_lines(lines: Array[GearAffixLine]) -> void:
	for old_child in get_children():
		remove_child(old_child)
		old_child.queue_free()
	_tier_labels.clear()
	visible = not lines.is_empty()
	for line_index in lines.size():
		if line_index == 1:
			var separator := HSeparator.new()
			separator.theme_type_variation = separator_variation
			add_child(separator)
		add_child(_build_row(lines[line_index]))


## Die Zeilen, wie sie zu lesen sind: "Leben +31 (T2, 30–39)" (für Tests).
func get_row_texts() -> Array[String]:
	var texts: Array[String] = []
	for row in get_children():
		if not row is HBoxContainer:
			continue
		var parts := PackedStringArray()
		for part in row.get_children():
			if not (part as Label).text.is_empty():
				parts.append((part as Label).text)
		texts.append(" ".join(parts))
	return texts


## Die Zeilen von oben nach unten, die erste ist der Grundwert (für das Schauspiel der Werkbank).
func get_rows() -> Array[HBoxContainer]:
	var rows: Array[HBoxContainer] = []
	for child in get_children():
		if child is HBoxContainer and not child.is_queued_for_deletion():
			rows.append(child as HBoxContainer)
	return rows


## Die Tier-Vermerke von oben nach unten (für Tests der Farbe).
func get_tier_labels() -> Array[Label]:
	return _tier_labels


func _build_row(line: GearAffixLine) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var value_label := Label.new()
	value_label.text = line.text
	value_label.theme_type_variation = label_variation
	row.add_child(value_label)
	var tier_label := Label.new()
	tier_label.text = line.tier_text
	tier_label.theme_type_variation = label_variation
	tier_label.add_theme_color_override(&"font_color", line.tier_color)
	tier_label.visible = not line.tier_text.is_empty()
	row.add_child(tier_label)
	if tier_label.visible:
		_tier_labels.append(tier_label)
	return row
