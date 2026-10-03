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
