class_name UpgradePanelTestCase
extends UiStateTestCase
## Gemeinsame Hilfen der Tests von `UpgradePanel` (Verbessern-Fenster): Das Panel liest den echten
## Autoload `GameState` (wie die anderen Panels, `UiStateTestCase`). Der Standardfall ist ein
## Kupferhut (iron_hat, Instanz hat-1) im aktiven Raster.
##
## Erwartete Werte (aus der Config, von Hand): iron_hat (Kupferhut) hat +5 Leben und +0,05
## Regeneration und drei Upgrade-Schritte: +5 % für 2, +10 % für 4 und +15 % für 6 Kupferbarren
## (Gesamtbonus +5 %, +15 %, +30 %). warlock_ring: Schritte +5/+5/+5 %. Texte: `UpgradeUiConfig`.

const PanelScene = preload("res://src/features/inventory_grid/upgrade_panel.tscn")
const HAT: String = "hat-1"
const RING: String = "ring-1"


## Lädt einen Spielstand mit dem Kupferhut hat-1 im aktiven Raster und einem Warlock-Ring ring-1 im
## Lager, mit diesem Inventar und diesen Upgrade-Stufen.
func start_with_hat(
	inventory: Dictionary[String, int] = {}, item_upgrades: Dictionary[String, int] = {}
) -> void:
	var base := new_character_with_inventory(inventory)
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(RING, "warlock_ring", 6, 0, 0))
	var active: Array[GridItemEntry] = [GridItemEntry.create(HAT, "iron_hat", 0, 0, 0)]
	start_game_with(
		base.with_active_grid(active).with_storage_grid(storage).with_item_upgrades(item_upgrades)
	)


func build_panel() -> UpgradePanel:
	return add_child_autofree(PanelScene.instantiate()) as UpgradePanel


## Ein Panel mit dem Kupferhut gewählt.
func build_panel_with_hat_selected() -> UpgradePanel:
	var panel := build_panel()
	panel.show_selection(HAT)
	return panel


func label_text(panel: UpgradePanel, unique_name: String) -> String:
	return (panel.get_node("%" + unique_name) as Label).text


func is_shown(panel: UpgradePanel, unique_name: String) -> bool:
	return (panel.get_node("%" + unique_name) as Control).visible


## Die Zeilen der Werte, die das Panel zeigt: vor der nächsten Stufe "Leben: +5 → +5,25" (jetzt →
## danach, PRD GUI-Untermenüs P1), sonst die aktuellen Werte ("+6,5 Leben").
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
