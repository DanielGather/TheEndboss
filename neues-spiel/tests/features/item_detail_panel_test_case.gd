class_name ItemDetailPanelTestCase
extends UiStateTestCase
## Gemeinsame Hilfen der Tests von `ItemDetailPanel` (Detail-Fenster eines Items): Das Panel liest
## den echten Autoload `GameState` (wie die anderen Panels, `UiStateTestCase`). Der Standardfall ist
## ein Warlock-Helm (warlock_helm, Instanz hat-1) im aktiven Raster.
##
## Erwartete Werte (aus den Configs, von Hand): Der Helm trägt `SaveFixture.hat_values` (Grundwert
## Leben T6, Wurf 0: 6 * 1,5 = 9 Leben; Lebensregeneration T6, Wurf 0: 0,04 Leben/s; 1 Sockel).
## warlock_ring (ring-1) trägt `ring_values` (Krit-Chance 3,6 %, Abklingzeitverringerung 2,4 %).
## Texte: `ItemDetailUiConfig`.

const PanelScene = preload("res://src/features/inventory_grid/item_detail_panel.tscn")
const HAT: String = "hat-1"
const RING: String = "ring-1"


## Lädt einen Spielstand mit dem Warlock-Helm hat-1 im aktiven Raster und einem Warlock-Ring ring-1
## im Lager (beide mit gewürfelten Werten), mit diesem Inventar.
func start_with_hat(inventory: Dictionary[String, int] = {}) -> void:
	var base := new_character_with_inventory(inventory)
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(RING, "warlock_ring", 6, 0, 0))
	var active: Array[GridItemEntry] = [GridItemEntry.create(HAT, "warlock_helm", 0, 0, 0)]
	var save_data := base.with_active_grid(active).with_storage_grid(storage)
	save_data = SaveFixture.with_affixes(save_data, HAT, SaveFixture.hat_values())
	start_game_with(SaveFixture.with_affixes(save_data, RING, ring_values()))


## Die gewürfelten Werte des Warlock-Rings "ring-1": Grundwert Krit-Chance T4 mit Wurf 0
## (0,024 * 1,5 = 0,036) und Abklingzeitverringerung T4 mit Wurf 0 (0,024).
func ring_values() -> ItemAffixes:
	return SaveFixture.rolled_piece(
		&"crit_chance", 4, 0.0, [SaveFixture.rolled(&"cooldown_reduction", 4, 0.0)]
	)


func build_panel() -> ItemDetailPanel:
	return add_child_autofree(PanelScene.instantiate()) as ItemDetailPanel


## Ein Panel mit dem Warlock-Helm hat-1 gewählt.
func build_panel_with_hat_selected() -> ItemDetailPanel:
	var panel := build_panel()
	panel.show_selection(HAT)
	return panel


func label_text(panel: ItemDetailPanel, unique_name: String) -> String:
	return (panel.get_node("%" + unique_name) as Label).text


func is_shown(panel: ItemDetailPanel, unique_name: String) -> bool:
	return (panel.get_node("%" + unique_name) as Control).visible


## Die Zeilen der Werte, die das Panel zeigt ("+9 Leben").
func stat_lines(panel: ItemDetailPanel) -> Array[String]:
	var lines: Array[String] = []
	for stat_label in panel.get_node("%StatList").get_children():
		lines.append((stat_label as Label).text)
	return lines
