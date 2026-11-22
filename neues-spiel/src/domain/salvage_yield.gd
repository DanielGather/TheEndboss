class_name SalvageYield
extends RefCounted
## Was Einschmelzen zurückgibt (PRD Einschmelzen 3.1): Barren je Item-ID, Essenzen je Item-ID und
## Berufs-XP je Beruf. Für ein Stück (`ItemSalvage.get_yield`) oder die Summe mehrerer.

## Barren je Item-ID.
var ingots: Dictionary[String, int] = {}
## Essenzen je Item-ID.
var essences: Dictionary[String, int] = {}
## XP je Beruf.
var xp_by_skill: Dictionary[Skills.SkillType, int] = {}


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
	total.xp_by_skill = xp_by_skill.duplicate()
	for skill_type in other.xp_by_skill:
		total.xp_by_skill[skill_type] = (
			total.xp_by_skill.get(skill_type, 0) + other.xp_by_skill[skill_type]
		)
	return total
