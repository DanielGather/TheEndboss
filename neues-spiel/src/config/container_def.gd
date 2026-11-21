class_name ContainerDef
extends Resource
## Ein Raster, das Items aufnimmt (PRD Inventar 7.1): Größe und Filter. Das Lager, das aktive
## Raster, das Innere einer Tasche und jedes Fach einer Station sind je ein Container. Der Filter
## lässt ein Item durch, wenn seine Kategorie oder seine Item-ID in einer der Listen steht; beide
## Listen leer = alles erlaubt. Taschen und Stationen nimmt ein Container nur auf, wenn
## `accepts_bags_and_stations` gesetzt ist (das Lager, auch bei leerem Filter) oder ihre ID einzeln
## in `accepted_item_ids` steht (ein Rucksack nimmt so den Erzbeutel auf). Die Kategorie Tasche in
## `accepted_categories` genügt nie.

@export_group("Raster")
## Größe in Feldern (Spalten, Zeilen).
@export var size: Vector2i = Vector2i(4, 4)

@export_group("Filter")
## Kategorien, die der Container annimmt (siehe `ItemCategory`). Leer und ohne `accepted_item_ids`
## = alles.
@export var accepted_categories: Array[ItemCategory.Kind] = []
## Einzelne Items (IDs), die der Container zusätzlich annimmt, z. B. "ingot_copper".
@export var accepted_item_ids: Array[String] = []
## Nimmt der Container Taschen und Stationen auf? Nur das Lager.
@export var accepts_bags_and_stations: bool = false

@export_group("Rahmen")
## Liegen Rahmen hier als Umrandung (PRD_Rahmen_Umrandung 3.1)? Dann belegen sie keine Felder, nur
## ihre Bonusfläche zählt (gegen die anderer Rahmen). Nur das aktive Raster.
@export var frames_as_outline: bool = false


## Lässt der Filter dieses Item durch?
func accepts(item: ItemDef) -> bool:
	var kind := ItemCategory.of(item)
	if ItemCategory.is_container_kind(kind):
		# Taschen und Stationen nur, wo es erlaubt ist: überall (das Lager) oder einzeln benannt (ein
		# Rucksack nimmt bestimmte Taschen an).
		return accepts_bags_and_stations or accepted_item_ids.has(item.id)
	if accepted_categories.is_empty() and accepted_item_ids.is_empty():
		return true
	return accepted_categories.has(kind) or accepted_item_ids.has(item.id)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if size.x <= 0 or size.y <= 0:
		problems.append("size muss in beiden Richtungen größer als 0 sein (ist %s)." % size)
	for item_id in accepted_item_ids:
		if item_id.is_empty():
			problems.append("accepted_item_ids enthält eine leere ID.")
	return problems
