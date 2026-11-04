extends GutTest

# Neu (PRD_Dungeon_Skalierung 8.2, Affix "Explosiv", Akzeptanzkriterium 17): Die Explosion warnt
# erst (`telegraph_ms`), trifft dann genau einmal die Figur im Radius, blitzt und ist vorbei. Der
# Schaden wächst mit dem Schaden-Multiplikator des Gegners, wenn die Config es will. Ein Elite mit
# dem Affix hinterlässt sie beim Tod (`EnemyHorde`).

const TOLERANCE: float = 0.0001

var _effect: DeathExplosionEffect


func before_each() -> void:
	_effect = DeathExplosionEffect.new()
	_effect.telegraph_ms = 600.0
	_effect.radius_px = 90.0
	_effect.damage = 15.0
	_effect.flash_ms = 200.0


func _explosion(damage: float = 15.0) -> DeathExplosion:
	return DeathExplosion.create(Vector2(100.0, 100.0), damage, _effect, Color.ORANGE)


func _player_at(offset: Vector2, radius: float = 24.0) -> CircleHitbox:
	return CircleHitbox.create(Vector2(100.0, 100.0) + offset, radius)


func test_it_does_no_damage_during_the_warning() -> void:
	var explosion := _explosion()

	assert_eq(explosion.advance(599.0, _player_at(Vector2.ZERO)), 0.0)
	assert_false(explosion.has_exploded())


func test_it_hits_a_player_in_the_radius_once_when_the_warning_ends() -> void:
	var explosion := _explosion()

	assert_eq(explosion.advance(600.0, _player_at(Vector2(50.0, 0.0))), 15.0)
	assert_true(explosion.has_exploded())
	assert_eq(explosion.advance(16.0, _player_at(Vector2(50.0, 0.0))), 0.0, "nur einmal")


func test_the_player_circle_counts_by_its_edge_not_its_center() -> void:
	# Radius 90 plus Radius der Figur 24 = 114.
	assert_eq(_explosion().advance(600.0, _player_at(Vector2(114.0, 0.0))), 15.0)
	assert_eq(_explosion().advance(600.0, _player_at(Vector2(115.0, 0.0))), 0.0)


func test_a_player_who_left_the_radius_in_time_takes_no_damage() -> void:
	var explosion := _explosion()

	explosion.advance(300.0, _player_at(Vector2.ZERO))
	var damage := explosion.advance(300.0, _player_at(Vector2(300.0, 0.0)))

	assert_eq(damage, 0.0)
	assert_true(explosion.has_exploded(), "sie explodiert trotzdem")


func test_the_warning_progress_runs_from_zero_to_one() -> void:
	var explosion := _explosion()
	assert_eq(explosion.get_telegraph_progress(), 0.0)

	explosion.advance(300.0, _player_at(Vector2(500.0, 0.0)))
	assert_almost_eq(explosion.get_telegraph_progress(), 0.5, TOLERANCE)

	explosion.advance(600.0, _player_at(Vector2(500.0, 0.0)))
	assert_eq(explosion.get_telegraph_progress(), 1.0)


func test_the_flash_fades_and_then_the_explosion_is_finished() -> void:
	var explosion := _explosion()
	var far_away := _player_at(Vector2(500.0, 0.0))
	explosion.advance(600.0, far_away)

	assert_eq(explosion.get_flash_remaining(), 1.0)
	assert_false(explosion.is_finished())
	explosion.advance(100.0, far_away)
	assert_almost_eq(explosion.get_flash_remaining(), 0.5, TOLERANCE)
	explosion.advance(100.0, far_away)
	assert_eq(explosion.get_flash_remaining(), 0.0)
	assert_true(explosion.is_finished())


func test_without_a_flash_it_is_finished_at_once() -> void:
	_effect.flash_ms = 0.0
	var explosion := _explosion()

	explosion.advance(600.0, _player_at(Vector2(500.0, 0.0)))

	assert_true(explosion.is_finished())
	assert_eq(explosion.get_flash_remaining(), 0.0)


func test_the_effect_creates_an_explosion_with_scaled_damage() -> void:
	var explosion := _effect.create_death_explosion(Vector2(5.0, 6.0), 1.5, Color.RED)

	assert_eq(explosion.position, Vector2(5.0, 6.0))
	assert_almost_eq(explosion.damage, 22.5, TOLERANCE)
	assert_eq(explosion.color, Color.RED)
	assert_eq(explosion.get_radius(), 90.0)


func test_a_fixed_damage_ignores_the_multiplier() -> void:
	_effect.scales_with_damage = false

	assert_eq(_effect.create_death_explosion(Vector2.ZERO, 3.0, Color.RED).damage, 15.0)


func test_the_base_effect_creates_nothing() -> void:
	assert_null(AffixEffect.new().create_death_explosion(Vector2.ZERO, 1.0, Color.RED))


func test_the_effect_checks_its_values() -> void:
	assert_eq(_effect.validate(), [] as Array[String])
	_effect.telegraph_ms = 0.0
	_effect.radius_px = -1.0
	_effect.damage = 0.0
	_effect.warning_fill_alpha = 2.0
	_effect.arc_points = 3
	var problems := " ".join(_effect.validate())

	for expected_part: String in [
		"telegraph_ms", "radius_px", "damage", "warning_fill_alpha", "arc_points"
	]:
		assert_string_contains(problems, expected_part)


func test_an_elite_with_the_affix_leaves_an_explosion_when_it_dies() -> void:
	var affix := _explosive_affix()
	var elite := EliteInfo.create([affix] as Array[AffixDef], ScalingFixture.build_elite(), 2.0)
	var horde := EnemyHorde.new()
	var enemy := horde.spawn(
		EnemyFixture.build_melee(), Vector2(100.0, 100.0), DirectorFixture.seeded(1), elite
	)
	enemy.hp = 0.0

	horde.update(
		16.0,
		_player_at(Vector2(2000.0, 0.0)),
		DungeonConfigFixture.build_config(),
		DirectorFixture.seeded(1)
	)

	assert_eq(horde.get_explosions().size(), 1)
	assert_almost_eq(horde.get_explosions()[0].damage, 30.0, TOLERANCE, "15 mal Multiplikator 2")


func test_a_normal_enemy_leaves_no_explosion() -> void:
	var horde := EnemyHorde.new()
	var enemy := horde.spawn(
		EnemyFixture.build_melee(), Vector2(100.0, 100.0), DirectorFixture.seeded(1)
	)
	enemy.hp = 0.0

	horde.update(
		16.0,
		_player_at(Vector2(2000.0, 0.0)),
		DungeonConfigFixture.build_config(),
		DirectorFixture.seeded(1)
	)

	assert_eq(horde.get_explosions().size(), 0)


func test_the_horde_reports_the_explosion_damage_once_and_drops_the_finished_explosion() -> void:
	var elite := EliteInfo.create(
		[_explosive_affix()] as Array[AffixDef], ScalingFixture.build_elite(), 1.0
	)
	var horde := EnemyHorde.new()
	var rng := DirectorFixture.seeded(1)
	var config := DungeonConfigFixture.build_config()
	var enemy := horde.spawn(EnemyFixture.build_melee(), Vector2(100.0, 100.0), rng, elite)
	enemy.hp = 0.0
	var near_player := _player_at(Vector2(30.0, 0.0))
	horde.update(16.0, near_player, config, rng)

	var damage_total := 0.0
	var step_count := 0
	while not horde.get_explosions().is_empty() and step_count < 200:
		damage_total += horde.update(100.0, near_player, config, rng).damage_to_player
		step_count += 1

	assert_eq(damage_total, 15.0, "genau einmal")
	assert_true(horde.get_explosions().is_empty())


func _explosive_affix() -> AffixDef:
	var affix := AffixDef.new()
	affix.id = "explosive"
	affix.display_name = "Explosiv"
	affix.effect = _effect
	return affix


func test_the_real_explosive_affix_is_valid_and_has_the_values_of_the_prd() -> void:
	var content := load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent
	var affix := content.get_affix("explosive")

	assert_not_null(affix)
	assert_eq(affix.validate(), [] as Array[String])
	var effect := affix.effect as DeathExplosionEffect
	assert_eq(effect.telegraph_ms, 600.0)
	assert_eq(effect.radius_px, 270.0)
	assert_eq(effect.damage, 30.0)
	assert_true(effect.scales_with_damage)
	assert_eq(affix.allowed_archetypes, 0, "alle Arten")
