class_name QualityRollResult
extends RefCounted
## Das Ergebnis eines Qualitätswurfs (`QualityRoll`): die Stufe, bei einem Kunstwerk der gezogene
## Effekt und der neue Mitleids-Zähler des Berufs. Nach `create` wird das Objekt nicht mehr
## verändert.

## Die gewürfelte Stufe.
var tier: ItemQuality.Tier
## Die Kennung des Kunstwerk-Effekts; leer, wenn die Stufe kein Kunstwerk ist.
var effect_id: String
## Der Mitleids-Zähler des Berufs nach diesem Wurf.
var new_pity_counter: int


static func create(
	rolled_tier: ItemQuality.Tier, rolled_effect_id: String, pity_counter: int
) -> QualityRollResult:
	assert(pity_counter >= 0, "Der Mitleids-Zähler ist nie negativ: %d" % pity_counter)
	assert(
		(rolled_tier == ItemQuality.Tier.ARTWORK) == (not rolled_effect_id.is_empty()),
		"Genau ein Kunstwerk hat einen Effekt."
	)
	var result := QualityRollResult.new()
	result.tier = rolled_tier
	result.effect_id = rolled_effect_id
	result.new_pity_counter = pity_counter
	return result
