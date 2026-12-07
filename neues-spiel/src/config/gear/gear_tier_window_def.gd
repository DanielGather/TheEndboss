class_name GearTierWindowDef
extends Resource
## Ein Tier-Fenster einer Quelle (PRD Item-Affixe 4.5): Ab dieser Stufe des Dungeons oder des
## Bosses würfelt jeder Platz eines Stücks sein Tier zwischen `worst_tier` und `best_tier`. T1 ist
## der beste Tier, T6 der schlechteste; `best_tier` ist deshalb die kleinere Zahl.

## So viele Tiers umfasst ein Fenster höchstens.
const MAX_WIDTH: int = 4

@export_group("Ab Stufe")
## Ab dieser Dungeon- oder Boss-Stufe gilt das Fenster, bis das nächste beginnt (mindestens 1).
@export var from_tier: int = 1

@export_group("Tiers")
## Der beste Tier des Fensters (1 bis 6, die kleinere Zahl).
@export var best_tier: int = GearAffixDef.TIER_COUNT
## Der schlechteste Tier des Fensters (1 bis 6, die größere Zahl).
@export var worst_tier: int = GearAffixDef.TIER_COUNT
## Die Gewichte der Tiers vom schlechtesten zum besten des Fensters, je Tier eins (über 0), z. B.
## [4, 2, 1] für T6–T4 = 57 / 29 / 14 %. Leer = geometrisch: der schlechteste hat das Gewicht 1,
## jeder bessere das des nächstschlechteren mal `GearAffixConfig.better_tier_weight_factor`.
@export var tier_weights: Array[float] = []


## Die Gewichte vom schlechtesten zum besten Tier (nicht normiert): `tier_weights` oder, wenn leer,
## geometrisch mit `default_factor`. Für den Wurf (`GearRoll.roll_tier`) und jede Anzeige der
## Chancen.
func get_tier_weights(default_factor: float) -> Array[float]:
	if not tier_weights.is_empty():
		return tier_weights.duplicate()
	var weights: Array[float] = []
	for tier in range(worst_tier, best_tier - 1, -1):
		weights.append(pow(default_factor, worst_tier - tier))
	return weights


func validate() -> Array[String]:
	var problems: Array[String] = []
	if from_tier < 1:
		problems.append("from_tier muss mindestens 1 sein (ist %d)." % from_tier)
	for tier_name: String in ["best_tier", "worst_tier"]:
		var tier := int(get(tier_name))
		if tier < 1 or tier > GearAffixDef.TIER_COUNT:
			problems.append(
				(
					"%s muss zwischen 1 und %d liegen (ist %d)."
					% [tier_name, GearAffixDef.TIER_COUNT, tier]
				)
			)
	if not problems.is_empty():
		return problems
	var width := worst_tier - best_tier + 1
	if best_tier > worst_tier:
		problems.append(
			(
				"best_tier (%d) darf nicht schlechter sein als worst_tier (%d)."
				% [best_tier, worst_tier]
			)
		)
	elif width > MAX_WIDTH:
		problems.append("Ein Fenster hat höchstens %d Tiers (hat %d)." % [MAX_WIDTH, width])
	elif not tier_weights.is_empty() and tier_weights.size() != width:
		problems.append(
			(
				"tier_weights braucht %d Einträge, je Tier des Fensters einen (hat %d)."
				% [width, tier_weights.size()]
			)
		)
	for weight_index in tier_weights.size():
		if tier_weights[weight_index] <= 0.0:
			problems.append(
				(
					"tier_weights[%d] muss über 0 liegen (ist %s)."
					% [weight_index, tier_weights[weight_index]]
				)
			)
	return problems
