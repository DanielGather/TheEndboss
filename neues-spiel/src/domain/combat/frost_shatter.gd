class_name FrostShatter
extends RefCounted
## Zersplittern der Frostlanze (PRD Zauber, Auslöser, Runenwörter 4.1): Trifft die Lanze direkt
## einen eingefrorenen Gegner (im Boss-Kampf einen spröden Boss), springt das Eis ab. Ein Anteil des
## Treffers geht als Frostschaden an alle Ziele im Umkreis um das getroffene, auch an dieses selbst;
## der Trefferkreis der Ziele zählt mit. Die Scherben zersplittern nicht weiter. Nur Entscheidung:
## Anwenden muss der Aufrufer.


## Die Scherben im Dungeon um `center` (die Stelle des getroffenen Gegners) als Treffer: Frost,
## mit Quelle, Lebensraub-Anteil und Zuschlag der Zustandsstärke des Lanzen-Treffers `hit`, ohne
## Krit und ohne die Zusatzboni verderbter Runen (die wirkten schon am Treffer). Die Scherben tragen
## die Marke der Lanze und ihren Schaden (Splitterkette, `FrostLanceHitRules`); mit Frostsaat bleibt
## ein Eiskristall liegen (`FrostLanceGround`).
static func shards_in_crowd(
	hit: AbilityHit, center: Vector2, candidates: Array[TargetCandidate]
) -> Array[AbilityHit]:
	var shards: Array[AbilityHit] = []
	var amount := hit.amount * hit.shatter_share
	for target_id in Targeting.find_enemies_in_radius(center, candidates, hit.shatter_radius_px):
		var shard := AbilityHit.create(target_id, amount)
		shard.element = Element.Kind.FROST
		shard.source_ability_id = hit.source_ability_id
		shard.meter_source = DamageMeterSource.part_of(
			hit.meter_source, DamageMeterSource.PART_SHATTER
		)
		shard.lifesteal_coefficient = hit.lifesteal_coefficient
		shard.status_power_bonus = hit.status_power_bonus
		shard.lance = hit.lance
		shard.shard_amount = amount
		shards.append(shard)
	if hit.lance != null and hit.lance.ground != null:
		hit.lance.ground.add_crystal(center, hit.lance, hit.target_id)
	return shards


## Die Scherben im Boss-Kampf um das Ziel `struck_id` als Takte mit `damage` (vor den Faktoren der
## Ziele) und vollem Lebensraub-Anteil; leer, wenn es das Ziel nicht mehr gibt. `meter_source`: ihre
## Zeile und ihr Teil im Damage-Meter (`null` = keine).
static func ticks_in_arena(
	struck_id: int,
	damage: float,
	radius_px: float,
	targets: Array[CombatTarget],
	meter_source: DamageMeterSource = null
) -> Array[BossConditions.BurnTick]:
	var ticks: Array[BossConditions.BurnTick] = []
	var center := Vector2.INF
	for target in targets:
		if target.target_id == struck_id:
			center = target.hitbox.center
	if center == Vector2.INF:
		return ticks
	for target in targets:
		if center.distance_to(target.hitbox.center) > radius_px + target.hitbox.radius:
			continue
		var tick := BossConditions.BurnTick.new()
		tick.target_id = target.target_id
		tick.damage = damage
		tick.lifesteal_coefficient = 1.0
		tick.meter_source = meter_source
		ticks.append(tick)
	return ticks
