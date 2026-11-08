class_name ArtworkEffectBar
extends VBoxContainer
## Die kleine Leiste mit den aktiven Kunstwerk-Effekten (PRD Crafting-Qualität 7.4), heute
## unten links im Boss-Kampf, als Spalte neben den Spells: je Effekt ein Chip mit dem Namen, die
## Erklärung steht im Tooltip. Ohne Effekt ist die Leiste unsichtbar. Ein Baustein: Er kennt weder
## den `GameState` noch die Arena, die Arena gibt ihm das `ArtworkEffectSet` zu Kampfbeginn. Nur
## die Chips fangen die Maus (für den Tooltip).

var _chips: Array[PanelContainer] = []


## Zeigt diese Effekte (ersetzt die alten); ohne Effekt wird die Leiste unsichtbar.
func show_effects(effect_set: ArtworkEffectSet) -> void:
	for old_chip in _chips:
		remove_child(old_chip)
		old_chip.queue_free()
	_chips.clear()
	for effect in effect_set.get_effects():
		var chip := PanelContainer.new()
		chip.tooltip_text = effect.describe()
		var name_label := Label.new()
		name_label.text = effect.display_name
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(name_label)
		add_child(chip)
		_chips.append(chip)
	visible = not _chips.is_empty()


## Die Namen der Chips von oben nach unten (zum Prüfen).
func get_chip_names() -> Array[String]:
	var chip_names: Array[String] = []
	for chip in _chips:
		chip_names.append((chip.get_child(0) as Label).text)
	return chip_names


## Der Tooltip des Chips mit diesem Namen (zum Prüfen); leer, wenn es keinen gibt.
func get_chip_tooltip(effect_name: String) -> String:
	for chip in _chips:
		if (chip.get_child(0) as Label).text == effect_name:
			return chip.tooltip_text
	return ""
