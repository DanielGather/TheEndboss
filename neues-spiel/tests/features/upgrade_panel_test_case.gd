class_name UpgradePanelTestCase
extends UiStateTestCase
## Gemeinsame Hilfen der Tests von `UpgradePanel` (Verbessern-Fenster): Das Panel liest den echten
## Autoload `GameState` (wie die anderen Panels, `UiStateTestCase`). Der Standardfall ist ein
## Warlock-Helm (warlock_helm, Instanz hat-1) im aktiven Raster: Nur Boss-Beute hat noch
## Upgrade-Schritte, die acht neutralen Teile (gear_*) sind "Nicht verbesserbar".
##
## Erwartete Werte (aus den Configs, von Hand): Der Helm trägt `SaveFixture.hat_values` (Grundwert
## Leben T6, Wurf 0: 6 * 1,5 = 9 Leben; Lebensregeneration T6, Wurf 0: 0,04 Leben/s; 1 Sockel) und
## hat drei Upgrade-Schritte (`item_upgrade_config.tres`): je +5 % für 2, 4 und 6 Eisenbarren
## (Gesamtbonus +5 %, +10 %, +15 %; Leben 9,45 / 9,9 / 10,35). warlock_ring (ring-1): Schritte
## +5/+5/+5 % für 3, 6 und 9 Eisenbarren; er trägt `ring_values` (Krit-Chance 3,6 %,
## Abklingzeitverringerung 2,4 %). Texte: `UpgradeUiConfig`.

const PanelScene = preload("res://src/features/inventory_grid/upgrade_panel.tscn")
const HAT: String = "hat-1"
const RING: String = "ring-1"


## Lädt einen Spielstand mit dem Warlock-Helm hat-1 im aktiven Raster und einem Warlock-Ring ring-1
## im Lager (beide mit gewürfelten Werten), mit diesem Inventar und diesen Upgrade-Stufen.
func start_with_hat(
	inventory: Dictionary[String, int] = {}, item_upgrades: Dictionary[String, int] = {}
) -> void:
	var base := new_character_with_inventory(inventory)
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(RING, "warlock_ring", 6, 0, 0))
	var active: Array[GridItemEntry] = [GridItemEntry.create(HAT, "warlock_helm", 0, 0, 0)]
	var save_data := base.with_active_grid(active).with_storage_grid(storage).with_item_upgrades(
		item_upgrades
	)
	save_data = SaveFixture.with_affixes(save_data, HAT, SaveFixture.hat_values())
	start_game_with(SaveFixture.with_affixes(save_data, RING, ring_values()))


## Die gewürfelten Werte des Warlock-Rings "ring-1": Grundwert Krit-Chance T4 mit Wurf 0
## (0,024 * 1,5 = 0,036) und Abklingzeitverringerung T4 mit Wurf 0 (0,024).
func ring_values() -> ItemAffixes:
	return SaveFixture.rolled_piece(
		&"crit_chance", 4, 0.0, [SaveFixture.rolled(&"cooldown_reduction", 4, 0.0)]
	)


func build_panel() -> UpgradePanel:
	return add_child_autofree(PanelScene.instantiate()) as UpgradePanel


## Ein Panel mit dem Warlock-Helm hat-1 gewählt.
func build_panel_with_hat_selected() -> UpgradePanel:
	var panel := build_panel()
	panel.show_selection(HAT)
	return panel


func label_text(panel: UpgradePanel, unique_name: String) -> String:
	return (panel.get_node("%" + unique_name) as Label).text


func is_shown(panel: UpgradePanel, unique_name: String) -> bool:
	return (panel.get_node("%" + unique_name) as Control).visible


## Die Zeilen der Werte, die das Panel zeigt: vor der nächsten Stufe "Leben: +9 → +9,45" (jetzt →
## danach, PRD GUI-Untermenüs P1), sonst die aktuellen Werte ("+10,35 Leben").
func stat_lines(panel: UpgradePanel) -> Array[String]:
	var lines: Array[String] = []
	if is_shown(panel, "StatList"):
		for stat_label in panel.get_node("%StatList").get_children():
			lines.append((stat_label as Label).text)
		return lines
	var cells := panel.get_node("%StatChanges").get_children()
	for cell_index in range(0, cells.size(), 2):
		lines.append(
			"%s: %s" % [(cells[cell_index] as Label).text, (cells[cell_index + 1] as Label).text]
		)
	return lines


## Der Knopf "Verbessern".
func upgrade_button(panel: UpgradePanel) -> Button:
	return panel.get_node("%UpgradeButton") as Button


## Die Kostenzeilen als "Name 2 nötig · 30 da".
func cost_lines(panel: UpgradePanel) -> Array[String]:
	var lines: Array[String] = []
	for entry in panel.get_node("%Materials").get_children():
		var name_label := entry.get_node("%NameLabel") as Label
		var amount_label := entry.get_node("%AmountLabel") as Label
		lines.append("%s %s" % [name_label.text, amount_label.text])
	return lines
