class_name OwnedItems
extends RefCounted
## Wie viel von einem Item der Spieler besitzt - für die Anzeigen in den Rezept-Fenstern
## (ownedItems.ts). Rein, kein State: die UI übergibt die beiden Raster.


## Item-ID -> Anzahl der Instanzen im aktiven Raster und im Lager zusammen. Ausrüstung lebt nur
## dort, nicht im Mengen-Inventar. Items, die in keinem Raster liegen, fehlen im Ergebnis (= 0).
static func count_items_in_grids(
	active_grid: Array[GridItemEntry], storage_grid: Array[GridItemEntry]
) -> Dictionary[String, int]:
	var counts: Dictionary[String, int] = {}
	for grid: Array[GridItemEntry] in [active_grid, storage_grid]:
		for grid_entry: GridItemEntry in grid:
			counts[grid_entry.item_id] = counts.get(grid_entry.item_id, 0) + 1
	return counts
