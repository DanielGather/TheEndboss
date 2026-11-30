class_name DebugItemGiverConfig
extends Resource
## Einstellungen des Debug-Item-Gebers (Beschluss 23): Er gibt Rohstoffe und Barren, damit Schmelze
## und Schmiede vor dem Dungeon testbar sind. Nur im Debug-Build wirksam (Regel 10).

@export_group("Geben")
## Wie viele Stück ein Klick gibt. Zehn Kupfererz sind genau ein Kupferbarren (recipes.config.ts).
@export var quantity_per_click: int = 10

## Wie viele Runen ein Klick auf einen Runen-Knopf gibt. Drei sind genau ein Verschmelzen.
@export var runes_per_click: int = 3

@export_group("Kunstwerk-Ringe")
## Das Item, das die Knöpfe "Kunstwerk-Ring mit Effekt X" als Kunstwerk ins Lager legen.
@export var artwork_ring_item_id: String = "copper_ring"

@export_group("Kunstwerk-Rüstung")
## Das Item aus der Schmiede, das die Knöpfe "Kunstwerk-Rüstung mit Effekt X" als Kunstwerk ins
## Lager legen (PRD Schmiede-Kunstwerke). Beispiel: "copper_gloves".
@export var artwork_armor_item_id: String = "copper_gloves"


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if quantity_per_click <= 0:
		problems.append("quantity_per_click muss größer als 0 sein (ist %d)." % quantity_per_click)
	if runes_per_click <= 0:
		problems.append("runes_per_click muss größer als 0 sein (ist %d)." % runes_per_click)
	if artwork_ring_item_id.strip_edges().is_empty():
		problems.append("artwork_ring_item_id darf nicht leer sein.")
	if artwork_armor_item_id.strip_edges().is_empty():
		problems.append("artwork_armor_item_id darf nicht leer sein.")
	return problems
