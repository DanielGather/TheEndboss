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
	# Die Schmiede mit Barren: einfüllen, dann ihr Fenster öffnen.
	var smelter_id := "starter-station-1-station_forge"
	GameState.fill_forge_with_ingots(smelter_id)
	for storage_stack in GameState.save_data.holdings.get_all_entries():
		if storage_stack.item_id == "bone_dust":
			GameState.transfer_item(storage_stack.instance_id, smelter_id)
			break
	(_grids.get_node("%StorageBoard") as ItemGridBoard).bag_open_requested.emit(smelter_id)
	# Rezeptauswahl der Schmiede zeigen, wenn die Umgebungsvariable gesetzt ist.
	var forge_window := window_manager.get_open_window(StringName(smelter_id))
	if forge_window != null and OS.get_environment("DEMO_PICKER") == "1":
		(
			(forge_window.get_content().get_child(0) as ForgeWindowContent)
			. get_node("%PickRecipeButton")
			. pressed
			. emit()
		)
	# Die Juwelier-Station, wenn die Umgebungsvariable gesetzt ist (DEMO_JEWELER=1).
	if OS.get_environment("DEMO_JEWELER") == "1":
		var jeweler_id := "starter-station-2-station_jeweler"
		GameState.fill_jeweler_with_ingots(jeweler_id)
		(_grids.get_node("%StorageBoard") as ItemGridBoard).bag_open_requested.emit(jeweler_id)
		var jeweler_window := window_manager.get_open_window(StringName(jeweler_id))
		var jeweler_content := jeweler_window.get_content().get_child(0) as JewelerWindowContent
		if OS.get_environment("DEMO_PICKER") == "1":
			(jeweler_content.get_node("%PickRecipeButton") as Button).pressed.emit()
		elif OS.get_environment("DEMO_RECIPE") != "":
			jeweler_content.call(&"_on_recipe_chosen", OS.get_environment("DEMO_RECIPE"))
	window_manager.show_toast("→ Erzbeutel")
