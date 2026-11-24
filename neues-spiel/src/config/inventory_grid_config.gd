class_name InventoryGridConfig
extends Resource
## Rastergrößen und Starter-Items des Ausrüstungs-Inventars (inventoryGrid.config.ts in TheIdle).
##
## Die FORM eines Ausrüstungs-Items steht nicht hier, sondern am Item
## (`GridEquipmentItemDef.shape`).
##
## Zwei getrennte Raster:
## - aktiv: Items darin zählen für die Charakterwerte (kleines Raster = begrenzter Platz).
## - Lager: Reserve zum Ausprobieren, hier zählen keine Werte.

@export_group("Rastergrößen")
## Größe des aktiven Rasters: x = Spalten, y = Zeilen. Referenzwert 4 x 6; hier 8 x 6, damit der
## Keilrahmen des Juwelier (6 x 5, gedreht 5 x 6) samt Platz für Items hineinpasst.
@export var active_grid_size: Vector2i = Vector2i(8, 6)
## Größe des Lagers: x = Spalten, y = Zeilen. Referenzwert: 12 x 12.
@export var storage_grid_size: Vector2i = Vector2i(12, 12)

## Wie das aktive Raster durch Boss-Siege wächst; `null` = nie.
@export var active_grid_growth: ActiveGridGrowthConfig

@export_group("Bedienung")
## Dürfen Items beim Ziehen gespiegelt werden (Action `mirror_item`)? Aus = nur Drehen.
@export var allow_mirror: bool = true

@export_group("Starter-Items")
## Beispiel-Items zum Ausprobieren: landen im Lager eines neuen Charakters. Leere Liste = keine
## Starter-Items. Jede ID muss eine Ausrüstung sein (hat dann automatisch eine Form); das prüft
## `GameContent.validate()`. Dieselbe ID darf mehrfach vorkommen.
@export var starter_storage_item_ids: Array[String] = []
## Taschen, die jeder neue und jeder umgestellte Spielstand einmalig im Lager bekommt (PRD Inventar
## 4.1, 6). Jede ID muss eine Tasche sein; das prüft `GameContent.validate()`.
@export var starter_bag_item_ids: Array[String] = []
## Stationen, die jeder Spielstand im Lager hat (PRD Inventar 5.1, 6): Neue Spielstände bekommen sie
## beim Anlegen, ältere beim Laden, wenn eine fehlt. Jede ID muss eine Station sein; das prüft
## `GameContent.validate()`.
@export var starter_station_item_ids: Array[String] = []

@export_group("Filter")
## Kategorien, die das aktive Raster annimmt (nur das, was Charakterwerte bringt).
@export var active_grid_categories: Array[ItemCategory.Kind] = [
	ItemCategory.Kind.GEAR, ItemCategory.Kind.JEWEL, ItemCategory.Kind.FRAME
]


## Größe und Filter des Rasters mit diesem Namen als Container: das aktive Raster nimmt nur
## `active_grid_categories` an, das Lager alles samt Taschen und Stationen (PRD Inventar 4.2).
## `gain` sind die zusätzlichen Spalten und Zeilen des Spielers (`ContainerGrowth`).
func get_container_def(
	grid_name: GridLayouts.GridName, gain: Vector2i = Vector2i.ZERO
) -> ContainerDef:
	var container_def := ContainerDef.new()
	container_def.size = get_grid_size(grid_name) + gain
	if grid_name == GridLayouts.GridName.ACTIVE:
		container_def.accepted_categories = active_grid_categories
		container_def.frames_as_outline = true
	else:
		container_def.accepts_bags_and_stations = true
	return container_def


## Die Grundgröße des Rasters mit diesem Namen (x = Spalten, y = Zeilen), ohne `ContainerGrowth`.
func get_grid_size(grid_name: GridLayouts.GridName) -> Vector2i:
	var grid_size := Vector2i.ZERO
	match grid_name:
		GridLayouts.GridName.ACTIVE:
			grid_size = active_grid_size
		GridLayouts.GridName.STORAGE:
			grid_size = storage_grid_size
		_:
			assert(false, "Unbekanntes Raster: %d" % grid_name)
	return grid_size


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Starter-Items Ausrüstung sind und in
## ein leeres Raster passen, prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	_append_grid_size_problem(problems, "active_grid_size", active_grid_size)
	_append_grid_size_problem(problems, "storage_grid_size", storage_grid_size)
	if active_grid_growth != null:
		for problem in active_grid_growth.validate():
			problems.append("active_grid_growth: %s" % problem)
	for item_index in starter_storage_item_ids.size():
		if starter_storage_item_ids[item_index].is_empty():
			problems.append("starter_storage_item_ids[%d]: ID fehlt." % item_index)
	return problems


func _append_grid_size_problem(
	problems: Array[String], field_name: String, grid_size: Vector2i
) -> void:
	if grid_size.x <= 0 or grid_size.y <= 0:
		problems.append(
			(
				"%s braucht mindestens 1 Spalte und 1 Zeile (ist %d x %d)."
				% [field_name, grid_size.x, grid_size.y]
			)
		)
