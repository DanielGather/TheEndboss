class_name StationItemDef
extends ItemDef
## Eine Station (PRD Inventar 5.1): ein Item mit Form im Lager, das ein Arbeitsfenster mit Fächern
## öffnet (Schmelzofen, Schmiede, Juwelier). Wie eine Tasche liegt sie nur direkt im
## Lager. Form und Fächer sind Pflicht; `validate()` meldet, was fehlt.

## Welche Arbeit die Station macht; danach richtet sich ihr Fenster.
enum StationType {
	SMELTER,
	FORGE,
	JEWELER,
}

@export_group("Station")
## Form im Lager. Pflicht, siehe `ItemShape`; eine Station hat keine Bonusfelder.
@export var shape: ItemShape
## Die Art der Station.
@export var station_type: StationType = StationType.SMELTER
## Die Fächer, in der Reihenfolge, in der das Fenster sie zeigt. Mindestens eines.
@export var compartments: Array[StationCompartmentDef] = []


func get_shape() -> ItemShape:
	return shape


## Das Fach mit diesem Namen, oder null.
func get_compartment(compartment_id: String) -> StationCompartmentDef:
	for compartment in compartments:
		if compartment.id == compartment_id:
			return compartment
	return null


## Das erste Fach mit dieser Rolle, oder null.
func get_compartment_by_role(role: StationCompartmentDef.Role) -> StationCompartmentDef:
	for compartment in compartments:
		if compartment.role == role:
			return compartment
	return null


func validate() -> Array[String]:
	var problems := super.validate()
	if shape == null:
		problems.append("shape fehlt.")
	else:
		for shape_problem in shape.validate():
			problems.append("shape: %s" % shape_problem)
		if shape.has_bonus_cells():
			problems.append("shape darf keine Bonusfelder (O) haben.")
	if compartments.is_empty():
		problems.append("compartments fehlt (mindestens ein Fach).")
	var seen_ids: Array[String] = []
	for compartment in compartments:
		for compartment_problem in compartment.validate():
			problems.append("Fach %s: %s" % [compartment.id, compartment_problem])
		if seen_ids.has(compartment.id):
			problems.append('Fach "%s" kommt doppelt vor.' % compartment.id)
		seen_ids.append(compartment.id)
	return problems
