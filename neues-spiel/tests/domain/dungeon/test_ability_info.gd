extends GutTest

# Neu, ohne TS-Vorlage: `AbilityInfo` fasst für die Fähigkeiten-Leiste des Dungeons zusammen,
# was eine
# Fähigkeit gerade kann (Schaden, Abklingzeit, Radius, ...). Es rechnet nichts selbst, sondern
# übernimmt die Zahlen der Stats, die auch den Kampf antreiben (`AbilityStats`, `FirewaveStats`,
# `FlameCloakStats`, `MeteorShowerStats`); die Erwartungen hier sind von Hand gesetzt.


func _fireball_stats() -> EffectiveAbilityStats:
	var plans: Array[AbilityProjectilePlan] = [
		AbilityProjectilePlan.create(0.0, 1.0),
		AbilityProjectilePlan.create(30.0, 1.0),
		AbilityProjectilePlan.create(-30.0, 1.0),
	]
	return EffectiveAbilityStats.create(
		12.0, 400.0, 750.0, 700.0, 0.25, 1.5, 0.1, plans, 2, 80.0, 0.5
	)


func test_the_fireball_info_takes_the_numbers_of_the_effective_stats() -> void:
	var cooldown := AbilityCooldown.new()

	var info := AbilityInfo.from_fireball(_fireball_stats(), cooldown)

	assert_eq(info.ability_id, DungeonAbility.Id.FIREBALL)
	assert_eq(info.damage, 12.0)
	assert_eq(info.cooldown_ms, 400.0)
	assert_eq(info.range_px, 750.0)
	assert_eq(info.crit_chance, 0.25)
	assert_eq(info.crit_damage, 1.5)
	assert_eq(info.projectile_count, 3)
	assert_eq(info.pierce_hit_limit, 2)
	assert_eq(info.explosion_radius_px, 80.0)
	assert_eq(info.explosion_damage_multiplier, 0.5)
	assert_same(info.cooldown, cooldown)


func test_the_firewave_info_has_damage_cooldown_and_radius() -> void:
	var stats := FirewaveStats.new()
	stats.damage_per_pulse = 7.0
	stats.cooldown_ms = 3000.0
	stats.radius_px = 220.0
	stats.crit_chance = 0.1
	stats.crit_damage = 2.0

	var info := AbilityInfo.from_firewave(stats, AbilityCooldown.new())

	assert_eq(info.ability_id, DungeonAbility.Id.FIREWAVE)
	assert_eq(info.damage, 7.0)
	assert_eq(info.cooldown_ms, 3000.0)
	assert_eq(info.radius_px, 220.0)
	assert_eq(info.get_display_radius_px(), 220.0)


func test_the_flame_cloak_info_uses_the_tick_interval_as_cooldown() -> void:
	var stats := FlameCloakStats.new()
	stats.damage_per_tick = 2.0
	stats.tick_interval_ms = 500.0
	stats.radius_px = 260.0

	var info := AbilityInfo.from_flame_cloak(stats, AbilityCooldown.new())

	assert_eq(info.ability_id, DungeonAbility.Id.FLAME_CLOAK)
	assert_eq(info.damage, 2.0)
	assert_eq(info.cooldown_ms, 500.0)
	assert_eq(info.radius_px, 260.0)


func test_the_meteor_shower_info_has_the_strikes_per_volley() -> void:
	var stats := MeteorShowerStats.new()
	stats.damage_per_strike = 30.0
	stats.spawn_interval_ms = 6000.0
	stats.radius_px = 120.0
	stats.strikes_per_spawn = 4

	var info := AbilityInfo.from_meteor_shower(stats, AbilityCooldown.new())

	assert_eq(info.ability_id, DungeonAbility.Id.METEOR_SHOWER)
	assert_eq(info.damage, 30.0)
	assert_eq(info.cooldown_ms, 6000.0)
	assert_eq(info.radius_px, 120.0)
	assert_eq(info.strikes_per_spawn, 4)


func test_the_display_radius_of_the_fireball_is_its_explosion_radius() -> void:
	var info := AbilityInfo.from_fireball(_fireball_stats(), AbilityCooldown.new())

	assert_eq(info.radius_px, 0.0)
	assert_eq(info.get_display_radius_px(), 80.0)


func test_a_fireball_without_explosion_has_no_display_radius() -> void:
	var plans: Array[AbilityProjectilePlan] = [AbilityProjectilePlan.create(0.0, 1.0)]
	var stats := EffectiveAbilityStats.create(
		5.0, 500.0, 750.0, 700.0, 0.0, 1.0, 0.0, plans, 0, 0.0, 0.0
	)

	var info := AbilityInfo.from_fireball(stats, AbilityCooldown.new())

	assert_eq(info.get_display_radius_px(), 0.0)
	assert_eq(info.projectile_count, 1)
