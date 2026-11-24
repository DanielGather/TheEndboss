class_name BagItemDef
extends ItemDef
## Eine Tasche (PRD Inventar 4.1): ein Item mit Form im Lager (außen) und einem eigenen Innenraster
## mit Filter (`container_def`, innen). Sie darf nur direkt im Lager liegen. Außengröße und Inneres
## sind Pflichtfelder; `validate()` meldet, was fehlt.

@export_group("Tasche")
## Form im Lager. Pflicht, siehe `ItemShape`; eine Tasche hat keine Bonusfelder.
@export var shape: ItemShape
## Das Innenraster mit Größe und Filter. Pflicht.
@export var container_def: ContainerDef

@export_group("Einsammeln")
## Zeigt das Fenster der Tasche einen Knopf, der jedes Material, das ihr Filter annimmt (außer
## Essenzen), aus Lager und anderen Taschen hierher holt?
@export var collects_material: bool = false
## Beschriftung dieses Knopfs.
@export var collect_button_text: String = ""
## Tooltip dieses Knopfs.
@export var collect_tooltip: String = ""


func get_shape() -> ItemShape:
	return shape


func validate() -> Array[String]:
	var problems := super.validate()
	if shape == null:
		problems.append("shape fehlt.")
	else:
		for shape_problem in shape.validate():
			problems.append("shape: %s" % shape_problem)
		if shape.has_bonus_cells():
			problems.append("shape darf keine Bonusfelder (O) haben.")
	if container_def == null:
		problems.append("container_def fehlt.")
	else:
		for container_problem in container_def.validate():
			problems.append("container_def: %s" % container_problem)
		if container_def.accepts_bags_and_stations:
			problems.append("container_def darf keine Taschen aufnehmen (keine Verschachtelung).")
	if collects_material and collect_button_text.strip_edges().is_empty():
		problems.append("collect_button_text fehlt.")
	return problems
