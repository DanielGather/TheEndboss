extends GutTest

# Neu (PRD_Dungeon_Skalierung 6 und Akzeptanzkriterien 4, 5, 7, 8): `EnemyStatMultipliers.compute`
# und `EnemyDef.scaled` für alle drei Gegner-Arten: Basiswerte auf Stufe 1 in Minute 0, Wachstum
# nach Kurve, Teilung der Abklingzeiten durch das Angriffstempo und die harten Grenzen. Erwartete
# Werte aus den Formeln des PRD nachgerechnet.

const TOLERANCE: float = 0.001

var _scaling: EnemyScalingConfig


func before_each() -> void:
	_scaling = ScalingFixture.build_scaling()


func _scaled(enemy_def: EnemyDef, tier: int = 1, minutes: float = 0.0) -> EnemyDef:
	var multipliers := EnemyStatMultipliers.compute(_scaling, tier, minutes)
	return enemy_def.scaled(multipliers, _scaling.limits)


func test_on_tier_one_in_minute_zero_every_enemy_has_exactly_its_base_values() -> void:
	# Auch mit den echten Kurven des PRD, nicht nur mit "keine Skalierung".
	_scaling = load("res://src/config/dungeon/scaling/enemy_scaling.tres") as EnemyScalingConfig

	for enemy_def: EnemyDef in [
		EnemyFixture.build_melee(), EnemyFixture.build_ranged(), EnemyFixture.build_mage()
	]:
		var scaled_def := _scaled(enemy_def)

		assert_eq(scaled_def.hp, enemy_def.hp, enemy_def.id)
		assert_eq(scaled_def.move_speed_px, enemy_def.move_speed_px, enemy_def.id)
		assert_eq(scaled_def.xp_reward, enemy_def.xp_reward, enemy_def.id)


func test_the_original_is_not_changed_and_the_copy_shares_sprite_and_drops() -> void:
	var melee := EnemyFixture.build_melee()
	_scaling.hp = ScalingFixture.build_stat(ScalingFixture.build_exponential(2.0))

	var scaled_def := _scaled(melee, 3)

	assert_ne(scaled_def, melee)
	assert_eq(melee.hp, 10.0)
	assert_eq(scaled_def.hp, 40.0)
	assert_same(scaled_def.get_sprite(), melee.get_sprite())
	assert_eq(scaled_def.id, melee.id)
	assert_eq(scaled_def.drops.size(), melee.drops.size())


func test_hp_follows_the_tier_curve() -> void:
	_scaling.hp = ScalingFixture.build_stat(ScalingFixture.build_exponential(1.18))

	# Stufe 10: 1,18 hoch 9 = 4,4355.
	assert_almost_eq(_scaled(EnemyFixture.build_melee(), 10).hp, 10.0 * 4.4355, 0.01)


func test_hp_follows_the_time_curve_in_minutes() -> void:
	_scaling.hp = ScalingFixture.build_stat(null, ScalingFixture.build_linear(0.08))

	assert_almost_eq(_scaled(EnemyFixture.build_melee(), 1, 5.0).hp, 14.0, TOLERANCE)
	assert_almost_eq(_scaled(EnemyFixture.build_melee(), 1, 2.5).hp, 12.0, TOLERANCE)


func test_tier_and_time_multiply() -> void:
	_scaling.hp = ScalingFixture.build_stat(
		ScalingFixture.build_exponential(2.0), ScalingFixture.build_linear(0.5)
	)

	# Stufe 3: x4, Minute 2: x2.
	assert_almost_eq(_scaled(EnemyFixture.build_melee(), 3, 2.0).hp, 80.0, TOLERANCE)


func test_damage_scales_the_contact_arrow_and_laser_damage() -> void:
	_scaling.damage = ScalingFixture.build_stat(ScalingFixture.build_exponential(2.0))

	assert_eq((_scaled(EnemyFixture.build_melee(), 2) as MeleeEnemyDef).contact_damage, 16.0)
	assert_eq((_scaled(EnemyFixture.build_ranged(), 2) as RangedEnemyDef).arrow_damage, 12.0)
	assert_eq((_scaled(EnemyFixture.build_mage(), 2) as MageEnemyDef).laser_damage, 8.0)


func test_move_speed_scales_and_is_capped() -> void:
	_scaling.move_speed = ScalingFixture.build_stat(ScalingFixture.build_linear(0.5))

	assert_almost_eq(_scaled(EnemyFixture.build_melee(), 2).move_speed_px, 150.0, TOLERANCE)
	assert_eq(_scaled(EnemyFixture.build_melee(), 100).move_speed_px, 320.0, "Grenze 320")


func test_a_higher_attack_speed_divides_the_cooldowns() -> void:
	# Kürzer, nicht länger (Akzeptanzkriterium 8): Faktor 2 halbiert die Zeiten.
	_scaling.attack_speed = ScalingFixture.build_stat(ScalingFixture.build_linear(1.0))

	var melee := _scaled(EnemyFixture.build_melee(), 2) as MeleeEnemyDef
	var ranged := _scaled(EnemyFixture.build_ranged(), 2) as RangedEnemyDef
	var mage := _scaled(EnemyFixture.build_mage(), 2) as MageEnemyDef

	assert_eq(melee.contact_damage_cooldown_ms, 400.0)
	assert_eq(ranged.attack_cooldown_ms, 1500.0)
	assert_eq(mage.laser_cooldown_ms, 750.0)
	assert_eq(mage.laser_hit_interval_ms, 400.0, "Das Trefferintervall im Strahl bleibt")


func test_the_cooldowns_never_go_below_the_minimum() -> void:
	_scaling.attack_speed = ScalingFixture.build_stat(ScalingFixture.build_linear(100.0))

	assert_eq(
		(_scaled(EnemyFixture.build_melee(), 5) as MeleeEnemyDef).contact_damage_cooldown_ms, 400.0
	)
	assert_eq((_scaled(EnemyFixture.build_ranged(), 5) as RangedEnemyDef).attack_cooldown_ms, 400.0)
	assert_eq((_scaled(EnemyFixture.build_mage(), 5) as MageEnemyDef).laser_cooldown_ms, 400.0)


func test_the_arrow_speed_scales_and_is_capped() -> void:
	_scaling.projectile_speed = ScalingFixture.build_stat(ScalingFixture.build_linear(0.5))

	assert_almost_eq(
		(_scaled(EnemyFixture.build_ranged(), 2) as RangedEnemyDef).arrow_speed_px, 420.0, TOLERANCE
	)
	assert_eq((_scaled(EnemyFixture.build_ranged(), 100) as RangedEnemyDef).arrow_speed_px, 700.0)


func test_the_laser_telegraph_never_gets_shorter_than_the_minimum() -> void:
	var mage := EnemyFixture.build_mage()
	_scaling.limits.laser_telegraph_ms_min = 600.0

	assert_eq((_scaled(mage) as MageEnemyDef).laser_telegraph_ms, 600.0)
	_scaling.limits.laser_telegraph_ms_min = 250.0
	assert_eq((_scaled(mage) as MageEnemyDef).laser_telegraph_ms, 500.0)


func test_the_xp_reward_is_scaled_and_rounded() -> void:
	_scaling.xp_reward = ScalingFixture.build_stat(ScalingFixture.build_linear(0.5))

	assert_eq(_scaled(EnemyFixture.build_melee(), 2).xp_reward, 18, "12 mal 1,5")
	assert_eq(_scaled(EnemyFixture.build_melee(), 1).xp_reward, 12)


func test_no_limit_is_exceeded_with_every_curve_pushed_to_the_extreme() -> void:
	for stat_name: String in ["hp", "damage", "move_speed", "attack_speed", "projectile_speed"]:
		_scaling.set(
			stat_name,
			ScalingFixture.build_stat(
				ScalingFixture.build_exponential(5.0), ScalingFixture.build_linear(50.0)
			)
		)

	var melee := _scaled(EnemyFixture.build_melee(), 20, 30.0) as MeleeEnemyDef
	var ranged := _scaled(EnemyFixture.build_ranged(), 20, 30.0) as RangedEnemyDef
	var mage := _scaled(EnemyFixture.build_mage(), 20, 30.0) as MageEnemyDef

	assert_lte(melee.move_speed_px, 320.0)
	assert_gte(melee.contact_damage_cooldown_ms, 400.0)
	assert_lte(ranged.arrow_speed_px, 700.0)
	assert_gte(ranged.attack_cooldown_ms, 400.0)
	assert_gte(mage.laser_cooldown_ms, 400.0)
	assert_gte(mage.laser_telegraph_ms, 250.0)


func test_a_scaled_enemy_spawns_with_the_scaled_hp() -> void:
	_scaling.hp = ScalingFixture.build_stat(ScalingFixture.build_exponential(2.0))
	var scaled_def := _scaled(EnemyFixture.build_melee(), 4)

	var enemy := scaled_def.spawn_enemy(1, Vector2.ZERO, 0.0)

	assert_eq(enemy.hp, 80.0)
	assert_same(enemy.get_def(), scaled_def)
