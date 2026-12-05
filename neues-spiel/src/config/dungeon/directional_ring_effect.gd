class_name DirectionalRingEffect
extends AbilityUpgradeEffect
## Feuerring (`directionalRing`): jeder Pick schaltet eine Stufe weiter frei. Stufe N (1-basiert)
## schießt zusätzlich in die Winkel von `tier_angles_deg[N - 1]` relativ zur Zielrichtung, alle
## vorherigen Stufen bleiben aktiv. Die Tabelle (Referenz: [45, -45], [90, -90], [135, -135], [180])
## deckt nach vier Picks alle acht Richtungen im 45°-Raster ab; die Tabelle gibt der erste Stapel
## vor, alle Stapel einer Option tragen dieselbe.

@export_group("Ring")
## Je Stufe die zusätzlichen Winkel in Grad (relativ zur Zielrichtung). Jede Stufe hat mindestens
## einen Winkel. Referenzwert (tierAnglesDeg): vier Stufen wie oben.
@export var tier_angles_deg: Array[PackedFloat64Array] = []
## Schaden eines Ring-Projektils relativ zum Standard-Schuss; 1 = gleicher Schaden. Referenzwert
## (damageMultiplier): 1.
@export var damage_multiplier: float = 1.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_directional_ring_tier(tier_angles_deg, damage_multiplier)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_directional_ring(tier_angles_deg.size())


func validate() -> Array[String]:
	var problems: Array[String] = []
	if tier_angles_deg.is_empty():
		problems.append("tier_angles_deg ist leer.")
	for tier_index in tier_angles_deg.size():
		var tier := tier_angles_deg[tier_index]
		if tier.is_empty():
			problems.append("tier_angles_deg[%d] hat keinen Winkel." % tier_index)
		for angle in tier:
			if not is_finite(angle):
				problems.append("tier_angles_deg[%d] enthält einen ungültigen Winkel." % tier_index)
				break
	problems.append_array(
		ConfigChecks.find_positive_problems("damage_multiplier", damage_multiplier)
	)
	return problems


## Wirkt nur mit Geschossen (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.PROJECTILE
