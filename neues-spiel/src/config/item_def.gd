@abstract class_name ItemDef
extends Resource
## Basis aller Items (ItemDef in items.config.ts). Es gibt zwei Arten, jede mit eigener Klasse
## (Regel 4): `StackableItemDef` (Rohstoffe, Barren: Menge im Inventar) und
## `GridEquipmentItemDef` (Ausrüstung: liegt im Raster und hat deshalb eine Form). Eine Instanz
## der Basis gibt es nie.

@export_group("Item")
## Eindeutige ID, auch im Spielstand gespeichert (z. B. "ingot_copper"). Nie nachträglich ändern.
@export var id: String = ""
## Name im Spiel.
@export var display_name: String = ""
## Verweis auf das Icon des Items (die Darstellung folgt mit dem Item-Icon in Phase 5).
@export var icon_ref: String = ""

@export_group("Darstellung im Inventar")
## Kurzname für Items mit höchstens zwei Feldern, deren Schriftzug sonst nicht passt (z. B. "Erz").
## Leer = der volle Name.
@export var short_name: String = ""
## Hintergrundfarbe des Items im Raster. Durchsichtig (Alpha 0) = die normale Zellfarbe der
## `InventoryGridUiConfig`.
@export var color: Color = Color.TRANSPARENT
## Beschreibung im Infokasten. Leer = keine Zeile.
@export_multiline var description: String = ""


## Der Schriftzug im Raster: bei höchstens `short_label_max_cells` Feldern der Kurzname (falls es
## einen gibt), sonst der volle Name.
func get_grid_label(cell_count: int, short_label_max_cells: int) -> String:
	if cell_count <= short_label_max_cells and not short_name.is_empty():
		return short_name
	return display_name


## Die Form des Items im Raster (bei Material ein Feld). Null, wenn sie fehlt; `validate()` meldet
## das.
@abstract func get_shape() -> ItemShape


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Doppelte IDs prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id.is_empty():
		problems.append("id fehlt.")
	if display_name.is_empty():
		problems.append("display_name fehlt.")
	if icon_ref.is_empty():
		problems.append("icon_ref fehlt.")
	return problems
