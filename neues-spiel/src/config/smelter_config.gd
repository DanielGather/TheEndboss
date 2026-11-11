class_name SmelterConfig
extends Resource
## Die Regeln des Schmelzofens (PRD Inventar 5.2), die nicht in den Schmelz-Rezepten stehen: was
## Glutkohle bringt. Wie viel Erz ein Barren kostet, steht im Rezept (`SmeltingRecipeDef`).

@export_group("Glutkohle")
## Wie viel Erz ein Barren weniger kostet, wenn für ihn Glutkohle verbraucht wird (10 Erz → 7).
## Ein Barren kostet mindestens 1 Erz; kostet er ohnehin nicht mehr als diese Ersparnis, wird keine
## Kohle verbraucht.
@export var coal_ore_saving: int = 3
## Wie viel Glutkohle ein Barren verbraucht, wenn sie das Erz spart.
@export var coal_per_ingot: int = 1
## Item-ID der Glutkohle.
@export var coal_item_id: String = "glow_coal"


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob das Item existiert, prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if coal_ore_saving < 1:
		problems.append("coal_ore_saving muss mindestens 1 sein (ist %d)." % coal_ore_saving)
	if coal_per_ingot < 1:
		problems.append("coal_per_ingot muss mindestens 1 sein (ist %d)." % coal_per_ingot)
	if coal_item_id.is_empty():
		problems.append("coal_item_id fehlt.")
	return problems
