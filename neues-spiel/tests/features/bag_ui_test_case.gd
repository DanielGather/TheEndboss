class_name BagUiTestCase
extends ItemGridBoardTestCase
## Gemeinsame Hilfen der Tests mit Taschen und Stapeln im Inventar (PRD Inventar 3 und 4). Der
## Spielstand (`start_with_bags`), von Hand:
##   - aktives Raster: hat-1 (iron_hat, 2 x 2) bei 0,0
##   - Lager: die Starter-Items (Hut bei 0,0, Handschuhe bei 2,0, Stiefel bei 4,0), die Schultern
##     bei 6,0, der Erzbeutel "bag-1" (2 x 2) bei 6,2, der Lederrucksack "pack-1" (3 x 3) bei 9,2
##     und die Erzstapel "ore-a" (30) bei 6,5 und "ore-b" (40) bei 7,5
##   - im Rucksack: der Ring "pack-ring" (1 x 1) bei 1,1

const BAG: String = "bag-1"
const PACK: String = "pack-1"
const ORE_A: String = "ore-a"
const ORE_B: String = "ore-b"
const PACK_RING: String = "pack-ring"


func start_with_bags() -> void:
	var base := new_character_with_inventory({})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(SHOULDERS, "iron_shoulders", 6, 0, 0))
	storage.append(GridItemEntry.create(BAG, "bag_ore", 6, 2, 0))
	storage.append(GridItemEntry.create(PACK, "bag_leather_backpack", 9, 2, 0))
	storage.append(GridItemEntry.create(ORE_A, "raw_ore_copper", 6, 5, 0, false, 30))
	storage.append(GridItemEntry.create(ORE_B, "raw_ore_copper", 7, 5, 0, false, 40))
	var active: Array[GridItemEntry] = [GridItemEntry.create(HAT, "iron_hat", 0, 0, 0)]
	var pack_entries: Array[GridItemEntry] = [
		GridItemEntry.create(PACK_RING, "copper_ring", 1, 1, 0)
	]
	var holdings := (
		base
		. holdings
		. with_active_grid(active)
		. with_storage_grid(storage)
		. with_bag_entries(PACK, pack_entries)
	)
	start_game_with(base.with_holdings(holdings))


## Das Raster mit dem Inhalt dieser Tasche (wie im Fenster einer Tasche).
func build_bag_board(bag_instance_id: String) -> ItemGridBoard:
	var board := BoardScene.instantiate() as ItemGridBoard
	board.grid_name = GridLayouts.GridName.STORAGE
	board.bag_instance_id = bag_instance_id
	return add_child_autofree(board) as ItemGridBoard


## Die Daten des Ziehens für ein Item, das in dieser Tasche liegt.
func bag_drag_data_of(instance_id: String, bag_instance_id: String) -> GridDragData:
	var grid_entry := find_entry(
		GameState.save_data.holdings.get_bag_entries(bag_instance_id), instance_id
	)
	return GridDragData.create(
		instance_id,
		grid_entry.item_id,
		GridLayouts.GridName.STORAGE,
		grid_entry.rotation_quarter_turns,
		false,
		bag_instance_id
	)
