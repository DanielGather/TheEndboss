class_name SparkChain
extends RefCounted
## Die Seelenkette (PRD_Relikte_Katalog 3.4): Nach jedem Treffer eines Funkens springt er einmal auf
## den nächsten anderen Gegner in `range_px` und fügt ihm `damage_share` des Treffers zu. Ohne Ziel
## in Reichweite kein Sprung. Rein.


## Die Sprünge zu diesen Funken-Treffern (je Treffer höchstens einer).
static func chain(
	spark_hits: Array[AbilityHit],
	targets: Array[TargetCandidate],
	damage_share: float,
	range_px: float
) -> Array[AbilityHit]:
	var chained: Array[AbilityHit] = []
	if damage_share <= 0.0:
		return chained
	var by_id: Dictionary[String, TargetCandidate] = {}
	for target in targets:
		by_id[target.id] = target
	for hit in spark_hits:
		var origin: TargetCandidate = by_id.get(hit.target_id, null)
		if origin == null:
			continue
		var next := _nearest_other(origin, targets, range_px)
		if next == null:
			continue
		var jump := AbilityHit.create(next.id, hit.amount * damage_share, hit.is_crit)
		jump.source_ability_id = hit.source_ability_id
		jump.meter_source = DamageMeterSource.part_of(
			hit.meter_source, DamageMeterSource.PART_CHAIN
		)
		jump.lifesteal_coefficient = hit.lifesteal_coefficient
		jump.element = hit.element
		jump.status_power_bonus = hit.status_power_bonus
		chained.append(jump)
	return chained


static func _nearest_other(
	origin: TargetCandidate, targets: Array[TargetCandidate], range_px: float
) -> TargetCandidate:
	var nearest: TargetCandidate = null
	var nearest_distance := range_px
	for target in targets:
		if target.id == origin.id:
			continue
		var distance := origin.position.distance_to(target.position)
		if distance <= nearest_distance:
			nearest = target
			nearest_distance = distance
	return nearest
