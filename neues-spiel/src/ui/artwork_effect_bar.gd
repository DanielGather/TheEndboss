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
		chip.set_meta(&"effect_id", effect.id)
		chip.set_meta(&"display_name", effect.display_name)
		var name_label := Label.new()
		name_label.text = effect.display_name
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(name_label)
		add_child(chip)
		_chips.append(chip)
	visible = not _chips.is_empty()


## Zeigt den Stand der Schutz-Effekte (PRD Crafting-Qualität 7.4): beim Funkenschild die übrigen
## Ladungen, bei der Phönixfeder, ob sie verbraucht ist (abgeblendet). Texte und Abblendung aus der
## `QualityConfig`. Die Arena ruft es, wenn sich der Stand ändert.
func show_defense(defense: ArtworkDefense, config: QualityConfig) -> void:
	for chip in _chips:
		var label := chip.get_child(0) as Label
		var effect_name: String = chip.get_meta(&"display_name")
		match chip.get_meta(&"effect_id"):
			"spark_shield":
				var placeholders := {
					"name": effect_name,
					"charges": defense.get_charges(),
					"max": defense.get_max_charges(),
				}
				label.text = config.bar_charges_format.format(placeholders)
				chip.modulate.a = 1.0 if defense.get_charges() > 0 else config.bar_used_alpha
			"phoenix_feather":
				var is_used := defense.is_feather_used()
				label.text = (
					config.bar_used_format.format({"name": effect_name}) if is_used else effect_name
				)
				chip.modulate.a = config.bar_used_alpha if is_used else 1.0


## Die Namen der Chips von oben nach unten (zum Prüfen).
func get_chip_names() -> Array[String]:
	var chip_names: Array[String] = []
	for chip in _chips:
		chip_names.append((chip.get_child(0) as Label).text)
	return chip_names


## Der Tooltip des Chips mit diesem Namen (zum Prüfen); leer, wenn es keinen gibt.
func get_chip_tooltip(effect_name: String) -> String:
	for chip in _chips:
		if chip.get_meta(&"display_name") == effect_name:
			return chip.tooltip_text
	return ""
