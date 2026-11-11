extends Control
## Hilfsszene für `tools/screenshot.gd` (Zustand `items`, mit `start`): zeigt die beiden Raster des
## Inventars, das offene Fenster des Erzbeutels und eine Kurzmeldung, damit sich der Inventar-Look
## mit
## `docs/reference/Taschen_Inventar_Prototyp_Referenz.png` vergleichen lässt (PRD Inventar-Look).
## Gehört nicht zum Spiel.

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")

@onready var _grids: InventoryGrids = GridsScene.instantiate()


func _ready() -> void:
	add_child(_grids)
	await get_tree().process_frame
	var window_manager := _grids.get_node("%WindowManager") as InventoryWindowManager
	# Das Fenster des Erzbeutels öffnet sich wie nach einem Doppelklick auf die Tasche.
	(_grids.get_node("%StorageBoard") as ItemGridBoard).bag_open_requested.emit(
		"starter-bag-0-bag_ore"
	)
	# Der Schmelzofen mit Erz und Kohle: einfüllen, dann sein Fenster öffnen.
	var smelter_id := "starter-station-0-station_smelter"
	GameState.fill_smelter_with_ore(smelter_id)
	for storage_stack in GameState.save_data.holdings.get_all_entries():
		if storage_stack.item_id == "glow_coal":
			GameState.transfer_item(storage_stack.instance_id, smelter_id)
			break
	(_grids.get_node("%StorageBoard") as ItemGridBoard).bag_open_requested.emit(smelter_id)
	window_manager.show_toast("→ Erzbeutel")
