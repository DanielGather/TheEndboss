class_name FireballVolley
extends RefCounted
## Die Feuerbälle eines Schusses im Dungeon (`launchProjectiles` in AbilityController.ts in
## TheIdle): je Plan der effektiven Werte ein Feuerball an der Stabspitze, Richtung = Grundwinkel
## plus Versatz des Plans, mit eigenem Krit-Wurf (`FireballDamage.roll_fireball_damage` mit
## `damage_per_hit` mal Faktor des Plans, Krit aus den Charakterwerten, Regel 9), Durchschlag,
## Explosion und Talente aus den effektiven Werten. Eine reine Entscheidung (Regel 5), der Zufall
## als Generator.


## Die Feuerbälle in der Reihenfolge der Pläne; ein Wurf je Feuerball. Mit `is_forced_crit`
## (Blinkfeuer) ist jeder Wurf kritisch.
static func launch(
	stats: EffectiveAbilityStats,
	base_angle_rad: float,
	muzzle: Vector2,
	rng: RandomNumberGenerator,
	is_forced_crit: bool = false
) -> Array[FireballFlight]:
	var crit_chance := (
		1.0 if is_forced_crit and stats.trade_shape.allows_crit() else stats.crit_chance
	)
	var flights: Array[FireballFlight] = []
	for plan in stats.projectiles:
		var combat_stats := SpellCombatStats.create(
			stats.damage_per_hit * plan.damage_multiplier, crit_chance, stats.crit_damage, 0.0
		)
		var flight := FireballFlight.launch(
			muzzle,
			base_angle_rad + deg_to_rad(plan.angle_offset_deg),
			stats.projectile_speed_px,
			FireballDamage.roll_fireball_damage(combat_stats, rng)
		)
		flight.launch_delay_ms = plan.delay_ms
		flight.pierce_hits_remaining = stats.pierce_hit_limit
		flight.explosion_radius = stats.explosion_radius_px
		flight.explosion_damage_multiplier = stats.explosion_damage_multiplier
		flight.talents = stats.talents
		flight.element = stats.element
		flight.status_power_bonus = stats.status_power_bonus
		flight.corruption = stats.corruption_shape
		flight.max_range_px = stats.range_px
		flight.hit_radius_scale = stats.talents.size_multiplier
		flight.visual_scale = stats.talents.size_multiplier
		stats.projectile_course.apply_to(flight)
		RuneWordShots.apply_to(flight, stats.rune_words, stats.rune_words.winter_chill_points)
		if plan.is_ring:
			RuneWordShots.start_spiral(flight, muzzle)
		flights.append(flight)
	return flights
