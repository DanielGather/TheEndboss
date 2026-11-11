class_name ContainerIds
extends RefCounted
## Die Namen der Container eines `ItemHoldings`: das aktive Raster, das Lager, und jede Tasche
## heißt wie ihre Instanz-ID. So lässt sich ein Container als Text weitergeben (Verschiebewunsch,
## Oberfläche), ohne dass der Rest ein eigenes Objekt je Container kennen muss.

## Das aktive Raster (dessen Items zählen für die Charakterwerte).
const ACTIVE: String = "active"
## Das Lager.
const STORAGE: String = "storage"


## Der Name des Rasters mit diesem Enum-Wert.
static func of_grid(grid_name: GridLayouts.GridName) -> String:
	if grid_name == GridLayouts.GridName.ACTIVE:
		return ACTIVE
	return STORAGE
