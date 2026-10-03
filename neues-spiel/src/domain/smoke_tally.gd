class_name SmokeTally
extends RefCounted
## Kleine Beispielklasse für den Smoke-Test des Unterbaus: class_name,
## typisiertes Dictionary und GUT-Test. Kann in Phase 1 entfernt werden.

## Zähler je Bezeichnung, z. B. "wood" -> 5.
var counts_by_label: Dictionary[String, int] = {}


## Erhöht den Zähler zu `label` um `amount`.
func add(label: String, amount: int) -> void:
	var current_count: int = counts_by_label.get(label, 0)
	counts_by_label[label] = current_count + amount
