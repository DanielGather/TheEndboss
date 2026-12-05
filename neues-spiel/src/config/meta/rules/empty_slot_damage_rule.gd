class_name EmptySlotDamageRule
extends PassiveRuleDef
## Schlüsselknoten Reine Lehre (PRD Berufungen und Passivbaum 5.2): Jeder freie Platz für
## Unterstützungs-Runen im Stab des aktiven Rasters gibt mehr Schaden. Frei heißt: Der Stab hat den
## Platz, und nichts steckt darin; eine Rune, die nicht passt, belegt ihren Platz. Wie die anderen
## Schadens-Regeln für Treffer, nicht für Takte; im Dungeon und im Boss-Kampf.

@export_group("Wirkung")
## So viel Prozent mehr Schaden je freiem Platz. Beispiel: 12.
@export var damage_percent_per_empty_slot: float = 12.0


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems(
		"damage_percent_per_empty_slot", damage_percent_per_empty_slot
	)
