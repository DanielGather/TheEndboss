extends GutTest

# Neu (Wunsch von Daniel vom 15.11.2026): Die Features der Schlüsselknoten wirken auch im
# Boss-Kampf. `BossFireballBoost` übersetzt dieselben Effekte wie im Dungeon in den Feuerball der
# Arena: Schaden, Abklingzeit, Tempo, zusätzliche Feuerbälle, Durchschlag und Explosion.


func _projectiles(count: int, angle: float, multiplier: float) -> AdditionalProjectilesEffect:
	var effect := AdditionalProjectilesEffect.new()
	effect.count = count
	effect.angle_offset_deg = angle
	effect.damage_multiplier = multiplier
	return effect


func _boost_with(effects: Array[AbilityUpgradeEffect]) -> BossFireballBoost:
	return BossFireballBoost.from_effects(effects)


func test_without_effects_nothing_changes() -> void:
	var boost := _boost_with([] as Array[AbilityUpgradeEffect])

	assert_eq(boost.damage_factor, 1.0)
	assert_eq(boost.cooldown_multiplier, 1.0)
	assert_eq(boost.speed_factor, 1.0)
	assert_eq(boost.projectile_plans.size(), 1, "nur der Standard-Schuss")
	assert_eq(boost.pierce_hits, 0)
	assert_eq(boost.explosion_radius, 0.0)


func test_damage_cooldown_and_speed_come_from_their_effects() -> void:
	var damage := DamageBonusEffect.new()
	damage.percent = 15.0
	var cooldown := CooldownReductionEffect.new()
	cooldown.percent = 10.0
	var speed := ProjectileSpeedBonusEffect.new()
	speed.percent = 30.0

	var boost := _boost_with([damage, cooldown, speed] as Array[AbilityUpgradeEffect])

	assert_almost_eq(boost.damage_factor, 1.15, 0.0001)
	assert_almost_eq(boost.cooldown_multiplier, 0.9, 0.0001)
	assert_almost_eq(boost.speed_factor, 1.3, 0.0001)


func test_extra_projectiles_get_their_angle_and_damage_share() -> void:
	var boost := _boost_with([_projectiles(2, 25.0, 0.4)] as Array[AbilityUpgradeEffect])

	assert_eq(boost.projectile_plans.size(), 3)
	assert_eq(boost.projectile_plans[0].angle_offset_deg, 0.0)
	assert_eq(boost.projectile_plans[1].angle_offset_deg, -25.0)
	assert_eq(boost.projectile_plans[2].angle_offset_deg, 25.0)
	assert_eq(boost.projectile_plans[1].damage_multiplier, 0.4)


func test_pierce_and_explosion_go_onto_each_flight() -> void:
	var pierce := PiercingEffect.new()
	pierce.additional_hits = 1
	var explosion := ExplosionOnImpactEffect.new()
	explosion.radius_px = 60.0
	explosion.damage_multiplier = 0.5
	var speed := ProjectileSpeedBonusEffect.new()
	speed.percent = 30.0
	var boost := _boost_with([pierce, explosion, speed] as Array[AbilityUpgradeEffect])
	var flight := FireballFlight.launch(Vector2.ZERO, 0.0, 100.0, DamageRoll.create(10.0, false))

	boost.apply_to_flight(flight)

	assert_eq(flight.pierce_hits_remaining, 1)
	assert_eq(flight.explosion_radius, 60.0)
	assert_eq(flight.explosion_damage_multiplier, 0.5)
	assert_almost_eq(flight.velocity.length(), 130.0, 0.0001)


func test_the_damage_factor_raises_only_the_damage_of_the_stats() -> void:
	var damage := DamageBonusEffect.new()
	damage.percent = 50.0
	var boost := _boost_with([damage] as Array[AbilityUpgradeEffect])

	var boosted := boost.apply_to_stats(FireballCombatStats.create(10.0, 0.2, 2.5, 0.1))

	assert_eq(boosted.damage, 15.0)
	assert_eq(boosted.crit_chance, 0.2)
	assert_eq(boosted.crit_damage, 2.5)
	assert_eq(boosted.cooldown_reduction, 0.1)
