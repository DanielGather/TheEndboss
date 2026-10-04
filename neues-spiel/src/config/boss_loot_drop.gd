class_name BossLootDrop
extends Resource
## Ein mögliches Beuteteil eines Bosses (BossLootDrop in bossLoot.types.ts): welches Item und wie
## wahrscheinlich es angeboten wird. Die Item-Definition und die Stat-Boni stehen am Item selbst
## (`GridEquipmentItemDef` in `src/config/items/`, Pflichtfelder `shape` und `stats`); in der
## Referenz stehen alle drei an einer Stelle. Steht als Sub-Resource in einer `BossLootTable`.

@export_group("Beute")
## ID des Ausrüstungs-Items (siehe `ItemDef.id`), eindeutig über alle Items des Spiels, Präfix =
## Boss (z. B. "warlock_helm"). Pflicht; ob das Item existiert und Ausrüstung ist, prüft
## `GameContent`.
@export var item_id: String = ""
## Relatives Gewicht beim Ziehen der Auswahl (nicht zwingend in Prozent, die Summe muss nicht 100
## ergeben). 0 = fällt nie. Je höher, desto öfter wird das Teil angeboten.
@export var drop_chance: float = 0.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if item_id.is_empty():
		problems.append("item_id fehlt.")
	if not is_finite(drop_chance) or drop_chance < 0.0:
		problems.append("drop_chance muss eine Zahl ab 0 sein (ist %s)." % drop_chance)
	return problems
