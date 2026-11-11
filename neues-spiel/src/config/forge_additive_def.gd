class_name ForgeAdditiveDef
extends Resource
## Die Qualitätschancen der Schmiede für einen Zusatz (PRD Inventar 5.3): Welche Stufe ein Stück
## bekommt, hängt nur davon ab, welcher Zusatz im Zusatzfach gewählt ist. Die Chance von Normal ist
## der Rest. Ein Eintrag mit leerer `item_id` gilt, wenn kein Zusatz gewählt ist.

@export_group("Zusatz")
## Item-ID des Zusatzes (z. B. "bone_dust"); leer = kein Zusatz.
@export var item_id: String = ""

@export_group("Chancen")
## Chance auf Gut (0 bis 1).
@export_range(0.0, 1.0, 0.001) var good_chance: float = 0.0
## Chance auf Erlesen (0 bis 1).
@export_range(0.0, 1.0, 0.001) var fine_chance: float = 0.0
## Chance auf Meisterwerk (0 bis 1).
@export_range(0.0, 1.0, 0.001) var masterwork_chance: float = 0.0
## Chance auf Kunstwerk (0 bis 1). Rüstung hat in dieser Version keinen Kunstwerk-Effekt, nur den
## Wertebonus der Stufe.
@export_range(0.0, 1.0, 0.001) var artwork_chance: float = 0.0


## Die Chance jeder Stufe außer Normal (Normal ist der Rest).
func get_chances() -> Dictionary[ItemQuality.Tier, float]:
	return {
		ItemQuality.Tier.GOOD: good_chance,
		ItemQuality.Tier.FINE: fine_chance,
		ItemQuality.Tier.MASTERWORK: masterwork_chance,
		ItemQuality.Tier.ARTWORK: artwork_chance,
	}


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jede Chance zwischen 0 und 1, zusammen
## höchstens 1.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var total := 0.0
	var chances := get_chances()
	for tier in chances:
		problems.append_array(
			ConfigChecks.find_range_problems(
				"Chance %s" % ItemQuality.Tier.keys()[tier], chances[tier], 0.0, 1.0
			)
		)
		total += chances[tier]
	if total > 1.0 + 0.000001:
		problems.append("Die Chancen zusammen dürfen 1 nicht übersteigen (sind %s)." % total)
	return problems
