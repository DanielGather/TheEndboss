class_name ContainerIds
extends RefCounted
## Die Namen der Container eines `ItemHoldings`: das aktive Raster, das Lager, jede Tasche heißt
## wie ihre Instanz-ID und jedes Fach einer Station `<Instanz-ID der Station>/<Name des Fachs>`.
## So lässt sich ein Container als Text weitergeben (Verschiebewunsch, Oberfläche), ohne dass der
## Rest ein eigenes Objekt je Container kennen muss.

## Das aktive Raster (dessen Items zählen für die Charakterwerte).
const ACTIVE: String = "active"
## Das Lager.
const STORAGE: String = "storage"
## Trennt in der ID eines Stationsfachs die Station vom Namen des Fachs.
const COMPARTMENT_SEPARATOR: String = "/"


## Der Name des Rasters mit diesem Enum-Wert.
static func of_grid(grid_name: GridLayouts.GridName) -> String:
	if grid_name == GridLayouts.GridName.ACTIVE:
		return ACTIVE
	return STORAGE


## Der Name des Fachs `compartment_id` der Station `station_instance_id`.
static func of_compartment(station_instance_id: String, compartment_id: String) -> String:
	return station_instance_id + COMPARTMENT_SEPARATOR + compartment_id


## Ist das der Name eines Stationsfachs?
static func is_compartment(container_id: String) -> bool:
	return container_id.contains(COMPARTMENT_SEPARATOR)


## Die Instanz-ID der Station, zu der das Fach gehört (leer, wenn es kein Stationsfach ist).
static func get_station_id(container_id: String) -> String:
	if not is_compartment(container_id):
		return ""
	return container_id.get_slice(COMPARTMENT_SEPARATOR, 0)


## Der Name des Fachs innerhalb seiner Station (leer, wenn es kein Stationsfach ist).
static func get_compartment_name(container_id: String) -> String:
	if not is_compartment(container_id):
		return ""
	return container_id.get_slice(COMPARTMENT_SEPARATOR, 1)
