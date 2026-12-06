class_name ShatterRain
extends RefCounted
## Scherbenregen des Frostwebers im Dungeon (`ShatterRainRule`, PRD Zauber, Auslöser, Runenwörter
## 4.8): Stirbt oder taut ein eingefrorener Gegner, trifft ein Anteil seines vollen Lebens als
## Frostschaden alle anderen Gegner im Umkreis. `EnemyHorde` (Auftauen) und `DungeonRuleEffects`
## (Tod) rufen es; der Aufrufer wendet die Treffer wie alle an. Rein, ohne Zustand.


## Die Scherben des Gegners `source` an `targets` (ohne ihn selbst). Ohne Regel keine.
static func hits_around(
	source: DungeonEnemy, targets: Array[TargetCandidate], rule: ShatterRainRule
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	if rule == null:
		return hits
	var damage := source.get_def().hp * rule.max_hp_percent / 100.0
	var source_id := str(source.id)
	for target_id in Targeting.find_enemies_in_radius(source.position, targets, rule.radius_px):
		if target_id == source_id:
			continue
		var hit := AbilityHit.create(target_id, damage)
		hit.element = Element.Kind.FROST
		hit.lifesteal_coefficient = rule.lifesteal_coefficient
		hit.meter_source = DamageMeterSource.create(
			DamageMeterSource.OWNER_SHATTER_RAIN, DamageMeterSource.PART_DIRECT
		)
		hits.append(hit)
	return hits
