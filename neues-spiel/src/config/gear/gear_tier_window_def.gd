class_name GearTierWindowDef
extends Resource
## Ein Tier-Fenster einer Quelle (PRD Item-Affixe 4.5): Ab dieser Stufe des Dungeons oder des
## Bosses würfelt jeder Platz eines Stücks sein Tier zwischen `worst_tier` und `best_tier`. T1 ist
## der beste Tier, T6 der schlechteste; `best_tier` ist deshalb die kleinere Zahl.

## So viele Tiers umfasst ein Fenster höchstens.
const MAX_WIDTH: int = 3

@export_group("Ab Stufe")
## Ab dieser Dungeon- oder Boss-Stufe gilt das Fenster, bis das nächste beginnt (mindestens 1).
@export var from_tier: int = 1

@export_group("Tiers")
## Der beste Tier des Fensters (1 bis 6, die kleinere Zahl).
@export var best_tier: int = GearAffixDef.TIER_COUNT
## Der schlechteste Tier des Fensters (1 bis 6, die größere Zahl).
@export var worst_tier: int = GearAffixDef.TIER_COUNT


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
	if best_tier > worst_tier:
		problems.append(
			(
				"best_tier (%d) darf nicht schlechter sein als worst_tier (%d)."
				% [best_tier, worst_tier]
			)
		)
	elif worst_tier - best_tier + 1 > MAX_WIDTH:
		problems.append(
			"Ein Fenster hat höchstens %d Tiers (hat %d)." % [MAX_WIDTH, worst_tier - best_tier + 1]
		)
	return problems
