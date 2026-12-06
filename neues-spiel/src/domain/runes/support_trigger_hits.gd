class_name SupportTriggerHits
extends RefCounted
## Die Treffer der auslösenden Unterstützungs-Runen im Dungeon (PRD Zauber, Auslöser, Runenwörter
## 5.4, Etappe 11): der Widerhall eines Krits und die Nova des Todesfunkens. Beide tragen das
## Element des Zaubers und legen seinen Zustand auf, sind nie kritisch und haben eine eigene Quelle
## (`AbilityHit.SOURCE_REVERB`, `SOURCE_DEATH_SPARK`), damit sie nichts auslösen. Reine
## Funktionen.


## Der Widerhall des Krit-Treffers `hit`: dasselbe Ziel, `percent` Prozent seines Schadens.
static func reverb_of(hit: AbilityHit, percent: float) -> AbilityHit:
	var reverb := AbilityHit.create(hit.target_id, hit.amount * percent / 100.0)
	reverb.element = hit.element
	reverb.source_ability_id = AbilityHit.SOURCE_REVERB
	reverb.meter_source = DamageMeterSource.part_of(hit.meter_source, DamageMeterSource.PART_REVERB)
	reverb.lifesteal_coefficient = hit.lifesteal_coefficient
	reverb.status_power_bonus = hit.status_power_bonus
	return reverb


## Die Nova eines Kills an `center`: `shape.spark_percent` eines Treffers des Zaubers (`stats`)
## an allen Gegnern, deren Kreis den Umkreis berührt.
static func nova_at(
	center: Vector2,
	shape: SupportTriggerShape,
	stats: EffectiveAbilityStats,
	targets: Array[TargetCandidate]
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var amount := stats.damage_per_hit * shape.spark_percent / 100.0
	var spark_source := DamageMeterSource.create(
		DamageMeterSource.OWNER_DEATH_SPARK, DamageMeterSource.PART_DIRECT
	)
	for target in targets:
		if target.position.distance_to(center) > shape.spark_radius_px + target.radius:
			continue
		var nova := AbilityHit.create(target.id, amount)
		nova.element = stats.element
		nova.source_ability_id = AbilityHit.SOURCE_DEATH_SPARK
		nova.meter_source = spark_source
		nova.status_power_bonus = stats.status_power_bonus
		hits.append(nova)
	return hits
