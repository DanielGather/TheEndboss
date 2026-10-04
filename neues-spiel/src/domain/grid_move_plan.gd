class_name GridMovePlan
extends Outcome
## Erfolg von `InventoryGrid.plan_grid_move` (GridMoveResult in inventoryGrid.ts): das Verschieben
## ist gültig, dazu die Raster, wie sie danach aussehen. Das Eingangs-Layout bleibt unverändert;
## wer den Plan ausführt, ersetzt seinen Zustand durch `resulting_layouts` und speichert.

## Die beiden Raster nach dem Verschieben. Das verschobene Item steht am Ende seines Rasters.
var resulting_layouts: GridLayouts


func _init() -> void:
	super(true, "", "")


static func create(layouts_after_move: GridLayouts) -> GridMovePlan:
	var plan := GridMovePlan.new()
	plan.resulting_layouts = layouts_after_move
	return plan
