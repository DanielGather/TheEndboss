class_name ItemDropDef
extends Resource
## Ein mögliches Item, das ein Gegner beim Tod fallen lässt (`ItemDropDef` in enemyTypes.ts in
## TheIdle). Jeder Eintrag wird beim Tod einzeln ausgewürfelt (`EnemyDrops`): Ein Gegner kann also
## mehrere seiner Items gleichzeitig fallen lassen, z. B. Erz UND Barren. Steht als Sub-Resource
## in der Liste `drops` eines Gegners.

@export_group("Item")
## ID des Items (siehe `ItemDef.id`, z. B. "raw_ore_copper"); keine Ausrüstung, die liegt nur in
## den Rastern. Pflicht; ob das Item existiert und kein Ausrüstungs-Item ist, prüft
## `GameContent`.
@export var item_id: String = ""

@export_group("Chance")
## Wahrscheinlichkeit in Prozent: 0 = nie, 100 = immer, 12,5 = 12,5 %.
@export_range(0.0, 100.0, 0.1) var drop_chance_percent: float = 0.0
## Bekommt dieser Gegner-Drop den Zuschlag der Stufe (`DungeonDef.drop_chance_max_percent`,
## `DropChanceBoost`)? Aus = die Chance bleibt auf jeder Stufe gleich (Glutkohle, Wunsch von Daniel
## vom 20.11.2026). In Beute-Tabellen (`LootEntryDef`) gibt es nie einen Zuschlag; dort wirkt der
## Schalter nicht.
@export var gets_tier_bonus: bool = true

@export_group("Menge")
## Kleinste Menge, wenn der Drop fällt (ganze Zahl, mindestens 1).
@export var quantity_min: int = 1
## Größte Menge, wenn der Drop fällt (ganze Zahl, mindestens `quantity_min`). Die Menge ist
## zufällig zwischen `quantity_min` und `quantity_max`, beide eingeschlossen.
@export var quantity_max: int = 1


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Gegen die Items prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if item_id.is_empty():
		problems.append("item_id fehlt.")
	problems.append_array(
		ConfigChecks.find_range_problems("drop_chance_percent", drop_chance_percent, 0.0, 100.0)
	)
	if quantity_min < 1:
		problems.append("quantity_min muss mindestens 1 sein (ist %d)." % quantity_min)
	if quantity_max < quantity_min:
		problems.append(
			(
				"quantity_max (%d) muss mindestens quantity_min (%d) sein."
				% [quantity_max, quantity_min]
			)
		)
	return problems
