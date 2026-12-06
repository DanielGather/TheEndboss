class_name SalvageYield
extends RefCounted
## Was Einschmelzen zurückgibt (PRD Einschmelzen 3.1): Barren je Item-ID und Essenzen je Item-ID.
## Für ein Stück (`ItemSalvage.get_yield`) oder die Summe mehrerer.

## Barren je Item-ID.
var ingots: Dictionary[String, int] = {}
## Essenzen je Item-ID.
var essences: Dictionary[String, int] = {}


## Ein Ertrag ohne alles.
static func create_empty() -> SalvageYield:
	return SalvageYield.new()


## Die Summe aus diesem und `other`; beide bleiben unverändert.
func plus(other: SalvageYield) -> SalvageYield:
	var total := SalvageYield.new()
	total.ingots = ingots.duplicate()
	for ingot_id in other.ingots:
		total.ingots[ingot_id] = total.ingots.get(ingot_id, 0) + other.ingots[ingot_id]
	total.essences = essences.duplicate()
	for essence_id in other.essences:
		total.essences[essence_id] = total.essences.get(essence_id, 0) + other.essences[essence_id]
	return total
