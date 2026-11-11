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
	window_manager.show_toast("→ Erzbeutel")
