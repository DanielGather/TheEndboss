class_name StationBays
extends RefCounted
## Die drei Fächer einer Station als Container-Namen: Eingabe, Zusatz und Ausgabe (Rollen von
## `StationCompartmentDef`). Schmelzofen und Schmiede haben dieselben drei Rollen.

## Container-Name der Eingabe.
var input_id: String
## Container-Name des Zusatzes.
var additive_id: String
## Container-Name der Ausgabe.
var output_id: String


## Die Fächer dieser Station; null, wenn die Instanz keine Station dieser Art im Lager ist oder ihr
## eine Rolle fehlt.
static func find(
	holdings: ItemHoldings,
	station_id: String,
	station_type: StationItemDef.StationType,
	game_content: GameContent
) -> StationBays:
	var station_entry := holdings.find_entry(station_id)
	if station_entry == null or holdings.find_container_id(station_id) != ContainerIds.STORAGE:
		return null
	var station_def := game_content.get_item(station_entry.item_id) as StationItemDef
	if station_def == null or station_def.station_type != station_type:
		return null
	var input := station_def.get_compartment_by_role(StationCompartmentDef.Role.INPUT)
	var additive := station_def.get_compartment_by_role(StationCompartmentDef.Role.ADDITIVE)
	var output := station_def.get_compartment_by_role(StationCompartmentDef.Role.OUTPUT)
	if input == null or additive == null or output == null:
		return null
	var bays := StationBays.new()
	bays.input_id = ContainerIds.of_compartment(station_id, input.id)
	bays.additive_id = ContainerIds.of_compartment(station_id, additive.id)
	bays.output_id = ContainerIds.of_compartment(station_id, output.id)
	return bays
