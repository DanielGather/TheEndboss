class_name SpellFusionThrows
extends RefCounted
## Die Würfe der Verschmelzungen des Start-Zaubers (PRD Karten, Builds und Entwicklungen 9.5):
## Glutring wirft bei jeder Welle rundum Feuerbälle, die Gewitterkrone bei jedem Takt des Mantels
## einen Kettenblitz (Etappe B4: Schockfront, Dornenmantel, Sonnenkorona, Feuerdrachen,
## Minenwelle, siehe `SpellFusionEffect`). Wie die Träger der Entwicklungen hat jeder Wurf die
## volle Gestalt der Talente (dieselben Wege wie ein eigener Wurf), zählt aber nicht als eigener
## Wurf. Reine
## Funktionen; `stats` sind die Werte des Start-Zaubers mit der Verschmelzung in `spell_fusion`.


## Glutring: je Welle `count` Feuerbälle, gleichmäßig rundum von ihrer Mitte aus, mit dem Anteil
## der Verschmelzung. Leer ohne Glutring.
static func wave_flights(
	stats: EffectiveAbilityStats, pulses: Array[AreaPulse], rng: RandomNumberGenerator
) -> Array[FireballFlight]:
	var flights: Array[FireballFlight] = []
	var fusion := stats.spell_fusion
	if fusion == null or fusion.trigger != SpellFusionEffect.Trigger.WAVE_PULSE:
		return flights
	var ring_stats := stats.with_damage_factor(fusion.get_damage_factor())
	for pulse in pulses:
		for index in fusion.count:
			var angle := TAU * index / fusion.count
			flights.append_array(FireballVolley.launch(ring_stats, angle, pulse.center, rng))
	for flight in flights:
		flight.is_carrier = true
	return flights


## Gewitterkrone: je Takt des Mantels, der jemanden traf (`target_ids`, je Takt einer), `count`
## Kettenblitze von `origin` auf diesen Getroffenen. Leer ohne Gewitterkrone.
static func cloak_strikes(
	stats: EffectiveAbilityStats, origin: Vector2, target_ids: Array[String]
) -> Array[ChainCarriers.CarrierStrike]:
	var strikes: Array[ChainCarriers.CarrierStrike] = []
	var fusion := stats.spell_fusion
	if fusion == null or fusion.trigger != SpellFusionEffect.Trigger.CLOAK_TICK:
		return strikes
	for target_id in target_ids:
		for _index in fusion.count:
			strikes.append(
				ChainCarriers.CarrierStrike.create(origin, target_id, fusion.get_damage_factor())
			)
	return strikes


## Schockfront: je eigenem Puls `count` Pulse von `origin` aus in Laufrichtung `facing`, je
## `spacing_px` weiter. Leer ohne Schockfront.
static func pulse_fronts(
	stats: EffectiveAbilityStats, origin: Vector2, facing: Vector2
) -> Array[ChainCarriers.CarrierStrike]:
	var strikes: Array[ChainCarriers.CarrierStrike] = []
	var fusion := stats.spell_fusion
	if fusion == null or fusion.trigger != SpellFusionEffect.Trigger.OWN_PULSE:
		return strikes
	var direction := facing.normalized() if facing != Vector2.ZERO else Vector2.RIGHT
	for index in fusion.count:
		var spot := origin + direction * fusion.spacing_px * (index + 1)
		strikes.append(ChainCarriers.CarrierStrike.create(spot, "", fusion.get_damage_factor()))
	return strikes


## Dornenmantel: je Takt des Mantels (`pulses`) `count` Lanzen von `origin` auf den kältesten
## Gegner (bei gleicher Kälte der nächste). Leer ohne Dornenmantel oder ohne Gegner.
static func coldest_lances(
	stats: EffectiveAbilityStats,
	origin: Vector2,
	pulses: Array[AreaPulse],
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> Array[FireballFlight]:
	var flights: Array[FireballFlight] = []
	var fusion := stats.spell_fusion
	if fusion == null or fusion.trigger != SpellFusionEffect.Trigger.CLOAK_TICK:
		return flights
	var coldest := find_coldest(origin, enemies)
	if coldest == null:
		return flights
	var lance_stats := stats.with_damage_factor(fusion.get_damage_factor())
	var angle := (coldest.position - origin).angle()
	for _pulse in pulses:
		for _index in fusion.count:
			flights.append_array(FireballVolley.launch(lance_stats, angle, origin, rng))
	for flight in flights:
		flight.is_carrier = true
	return flights


## Der kälteste Gegner (eingefroren zählt als am kältesten); bei gleicher Kälte der `origin`
## nächste. `null` ohne Gegner.
static func find_coldest(origin: Vector2, enemies: Array[TargetCandidate]) -> TargetCandidate:
	var coldest: TargetCandidate = null
	for enemy in enemies:
		if coldest == null or _is_colder(enemy, coldest, origin):
			coldest = enemy
	return coldest


static func _is_colder(enemy: TargetCandidate, other: TargetCandidate, origin: Vector2) -> bool:
	if enemy.is_frozen != other.is_frozen:
		return enemy.is_frozen
	if not is_equal_approx(enemy.cold, other.cold):
		return enemy.cold > other.cold
	return origin.distance_to(enemy.position) < origin.distance_to(other.position)


## Sonnenkorona: je Takt des Mantels jeder Getroffene einmal (`count` mal). Leer ohne Mantel-Takt.
static func cloak_targets(stats: EffectiveAbilityStats, pulses: Array[AreaPulse]) -> Array[String]:
	var ids: Array[String] = []
	var fusion := stats.spell_fusion
	if fusion == null or fusion.trigger != SpellFusionEffect.Trigger.CLOAK_TICK:
		return ids
	for pulse in pulses:
		for hit in pulse.hits:
			for _index in fusion.count:
				ids.append(hit.target_id)
	return ids


## Wo die Gegner `target_ids` stehen, jeder einmal in der Reihenfolge der ersten Nennung; wer
## nicht mehr unter `enemies` ist, fehlt. Für die Strahlen der Sonnenkorona.
static func positions_of(
	target_ids: Array[String], enemies: Array[TargetCandidate]
) -> PackedVector2Array:
	var positions := PackedVector2Array()
	var seen: Dictionary[String, bool] = {}
	for target_id in target_ids:
		if seen.has(target_id):
			continue
		seen[target_id] = true
		for enemy in enemies:
			if enemy.id == target_id:
				positions.append(enemy.position)
				break
	return positions


## Feuerdrachen: je Einschlag jeder Gegner im Umkreis `radius_px` (`count` mal). Leer ohne
## Feuerdrachen.
static func impact_targets(
	stats: EffectiveAbilityStats,
	impacts: Array[Vector2],
	radius_px: float,
	enemies: Array[TargetCandidate]
) -> Array[String]:
	var ids: Array[String] = []
	var fusion := stats.spell_fusion
	if fusion == null or fusion.trigger != SpellFusionEffect.Trigger.METEOR_IMPACT:
		return ids
	for impact in impacts:
		for target_id in Targeting.find_enemies_in_radius(impact, enemies, radius_px):
			for _index in fusion.count:
				ids.append(target_id)
	return ids


## Je Ziel ein Treffer des Start-Zaubers (`source`) mit dem Anteil der Verschmelzung, mit Krit,
## Element und Zusatzboni seiner Werte, dem Schadensmesser unter `part_id`.
static func fusion_hits(
	stats: EffectiveAbilityStats,
	target_ids: Array[String],
	source: StringName,
	part_id: StringName,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	if target_ids.is_empty():
		return hits
	var damage := stats.damage_per_hit * stats.spell_fusion.get_damage_factor()
	for target_id in target_ids:
		var is_crit := rng.randf() < stats.crit_chance
		var hit := AbilityHit.create(
			target_id, damage * (stats.crit_damage if is_crit else 1.0), is_crit
		)
		hit.element = stats.element
		hit.status_power_bonus = stats.status_power_bonus
		hit.corruption = stats.corruption_shape
		hits.append(hit)
	AbilityHit.claim_meter_all(hits, DamageMeterSource.create(source, part_id))
	return AbilityHit.attribute_all(hits, source)


## Minenwelle: je Welle auf `count` Strahlen rundum alle `spacing_px` eine Mine, so weit die Welle
## reicht. Leer ohne Minenwelle.
static func wave_mines(
	stats: EffectiveAbilityStats, pulses: Array[AreaPulse]
) -> Array[ChainCarriers.CarrierStrike]:
	var strikes: Array[ChainCarriers.CarrierStrike] = []
	var fusion := stats.spell_fusion
	if fusion == null or fusion.trigger != SpellFusionEffect.Trigger.WAVE_PULSE:
		return strikes
	if fusion.spacing_px <= 0.0:
		return strikes
	for pulse in pulses:
		for ray in fusion.count:
			var direction := Vector2.RIGHT.rotated(TAU * ray / fusion.count)
			var distance := fusion.spacing_px
			while distance <= pulse.radius:
				strikes.append(
					ChainCarriers.CarrierStrike.create(
						pulse.center + direction * distance, "", fusion.get_damage_factor()
					)
				)
				distance += fusion.spacing_px
	return strikes
