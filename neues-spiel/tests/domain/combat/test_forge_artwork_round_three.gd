extends GutTest

# Neu (PRD Schmiede-Kunstwerke 3, Runde 3, 15.11.2026): Feuernova im Lauf. Echte Werte: jeder 30.
# Kill, Welle bis Radius 300 in 0,5 s, 200 % des Treffer-Schadens des Feuerballs. Letzter Funke:
# unter 25 % Leben 3 s lang halbes Tempo für Gegner und Geschosse, alle Treffer kritisch,
# höchstens einmal je 60 s. Phasenglut: Spur des Blinks 2 s, alle 0,5 s 40 %, Explosion am Ziel
# 120 %.

const POOL_PATH: String = "res://src/config/crafting/forge_artwork_effect_pool.tres"

var _nova_def: FireNovaEffectDef
var _spark_def: LastSparkEffectDef
var _phase_def: PhaseEmberEffectDef
var _pool: ArtworkEffectPool


func before_all() -> void:
	_pool = load(POOL_PATH) as ArtworkEffectPool
	_nova_def = _pool.get_effect("fire_nova") as FireNovaEffectDef
	_spark_def = _pool.get_effect("last_spark") as LastSparkEffectDef
	_phase_def = _pool.get_effect("phase_ember") as PhaseEmberEffectDef


func _target(target_id: String, position: Vector2, radius: float = 10.0) -> TargetCandidate:
	return TargetCandidate.create(target_id, position, radius)


# Feuernova


func test_the_real_nova_config_is_valid() -> void:
	assert_not_null(_nova_def)
	assert_eq(_nova_def.validate(), [] as Array[String])
	assert_eq(_nova_def.kills_per_nova, 30)
	assert_eq(_nova_def.max_radius, 300.0)
	assert_eq(_nova_def.damage_percent, 200.0)


func test_the_thirtieth_kill_starts_a_nova_at_the_player() -> void:
	var nova := FireNova.create(_nova_def)

	assert_false(nova.on_kills(29, Vector2.ZERO), "29 Kills reichen nicht")
	assert_false(nova.is_active())
	assert_true(nova.on_kills(1, Vector2(50.0, 60.0)), "der 30.")
	assert_true(nova.is_active())
	assert_eq(nova.get_center(), Vector2(50.0, 60.0))


func test_the_count_carries_over_to_the_next_nova() -> void:
	var nova := FireNova.create(_nova_def)

	assert_true(nova.on_kills(35, Vector2.ZERO), "30 erreicht, 5 bleiben")
	assert_false(nova.on_kills(24, Vector2.ZERO), "29")
	assert_true(nova.on_kills(1, Vector2.ZERO), "wieder 30")


func test_no_kills_start_nothing() -> void:
	var nova := FireNova.create(_nova_def)

	assert_false(nova.on_kills(0, Vector2.ZERO))
	assert_eq(nova.advance(100.0, [_target("a", Vector2.ZERO)]), [] as Array[String])


func test_the_wave_grows_and_hits_each_target_once() -> void:
	var nova := FireNova.create(_nova_def)
	var targets: Array[TargetCandidate] = [
		_target("near", Vector2(100.0, 0.0)),
		_target("far", Vector2(250.0, 0.0)),
		_target("out", Vector2(400.0, 0.0)),
	]
	nova.on_kills(30, Vector2.ZERO)

	assert_eq(nova.advance(250.0, targets), ["near"] as Array[String], "Radius 150")
	assert_eq(nova.advance(100.0, targets), [] as Array[String], "Radius 210, near schon getroffen")
	assert_eq(nova.advance(150.0, targets), ["far"] as Array[String], "Radius 300")
	assert_false(nova.is_active(), "nach 0,5 s vorbei")
	assert_eq(nova.advance(100.0, targets), [] as Array[String])


func test_the_nova_description_names_its_numbers() -> void:
	var text := _nova_def.describe()

	assert_string_contains(text, "30.")
	assert_string_contains(text, "200 %")
	assert_string_contains(text, "300")


# Letzter Funke


func _offense_with(effect_id: String) -> ArtworkOffense:
	var grid: Array[GridItemEntry] = [GridItemEntry.create("i0", "copper_gloves", 0, 0, 0)]
	var effects: Dictionary[String, String] = {"i0": effect_id}
	return ArtworkOffense.create(
		ArtworkEffectSet.from_grid(grid, effects, ArtworkEffectPool.new(), _pool)
	)


func test_the_real_last_spark_config_is_valid() -> void:
	assert_not_null(_spark_def)
	assert_eq(_spark_def.validate(), [] as Array[String])
	assert_eq(_spark_def.trigger_below_hp_fraction, 0.25)
	assert_eq(_spark_def.duration_ms, 3000.0)
	assert_eq(_spark_def.world_time_scale, 0.5)
	assert_eq(_spark_def.cooldown_ms, 60000.0)


func test_falling_below_a_quarter_slows_the_world_for_three_seconds() -> void:
	var spark := LastSpark.create(_spark_def)

	assert_false(spark.on_player_damaged(0.3), "über 25 %")
	assert_eq(spark.get_world_time_scale(), 1.0)
	assert_true(spark.on_player_damaged(0.2))
	assert_eq(spark.get_world_time_scale(), 0.5)
	spark.tick(2999.0)
	assert_true(spark.is_active())
	spark.tick(1.0)
	assert_false(spark.is_active())
	assert_eq(spark.get_world_time_scale(), 1.0)


func test_the_last_spark_waits_sixty_seconds_before_it_starts_again() -> void:
	var spark := LastSpark.create(_spark_def)
	spark.on_player_damaged(0.2)

	spark.tick(59999.0)
	assert_false(spark.on_player_damaged(0.1), "noch keine 60 s")
	spark.tick(1.0)
	assert_true(spark.on_player_damaged(0.1))


func test_the_remaining_fraction_runs_from_one_to_zero() -> void:
	var spark := LastSpark.create(_spark_def)
	assert_eq(spark.get_remaining_fraction(), 0.0)

	spark.on_player_damaged(0.2)
	spark.tick(750.0)

	assert_almost_eq(spark.get_remaining_fraction(), 0.75, 0.0001)


func test_while_the_last_spark_burns_every_hit_is_a_crit() -> void:
	var offense := _offense_with("last_spark")
	assert_true(offense.has_any())
	var normal := DamageRoll.create(10.0, false)

	assert_eq(offense.force_crit(normal, 2.0), normal, "noch nicht ausgelöst")
	assert_true(offense.on_player_damaged(0.2))
	var forced := offense.force_crit(normal, 2.0)

	assert_true(forced.is_crit)
	assert_eq(forced.damage, 20.0, "mal crit_damage")
	var crit := DamageRoll.create(30.0, true)
	assert_eq(offense.force_crit(crit, 2.0), crit, "ein Krit bleibt, wie er ist")
	assert_eq(offense.get_world_time_scale(), 0.5)
	offense.tick(3000.0)
	assert_false(offense.force_crit(normal, 2.0).is_crit, "vorbei")


func test_without_the_last_spark_the_world_keeps_its_pace() -> void:
	var offense := _offense_with("heat_build_up")

	assert_false(offense.on_player_damaged(0.1))
	assert_eq(offense.get_world_time_scale(), 1.0)
	assert_false(offense.force_crit(DamageRoll.create(10.0, false), 2.0).is_crit)


func test_the_last_spark_description_names_its_numbers() -> void:
	var text := _spark_def.describe()

	assert_string_contains(text, "25 %")
	assert_string_contains(text, "3 s")
	assert_string_contains(text, "50 %")
	assert_string_contains(text, "60 s")


# Phasenglut


func test_the_real_phase_ember_config_is_valid() -> void:
	assert_not_null(_phase_def)
	assert_eq(_phase_def.validate(), [] as Array[String])
	assert_eq(_phase_def.trail_duration_ms, 2000.0)
	assert_eq(_phase_def.trail_tick_ms, 500.0)
	assert_eq(_phase_def.trail_damage_percent, 40.0)
	assert_eq(_phase_def.explosion_damage_percent, 120.0)


func test_a_blink_explodes_once_at_its_target() -> void:
	var phase := PhaseEmber.create(_phase_def)
	var radius := _phase_def.explosion_radius
	var targets: Array[TargetCandidate] = [
		_target("in", Vector2(500.0 + radius + 5.0, 0.0)),
		_target("out", Vector2(500.0 + radius + 15.0, 0.0)),
	]

	phase.on_blink(Vector2.ZERO, Vector2(500.0, 0.0))

	assert_eq(phase.take_explosion_hits(targets), ["in"] as Array[String], "Rand des Ziels zählt")
	assert_eq(phase.take_explosion_hits(targets), [] as Array[String], "nur einmal")


func test_the_trail_burns_every_half_second_for_two_seconds() -> void:
	var phase := PhaseEmber.create(_phase_def)
	var targets: Array[TargetCandidate] = [
		_target("on", Vector2(250.0, 0.0)),
		_target("beside", Vector2(250.0, _phase_def.trail_radius + 5.0)),
		_target("far", Vector2(250.0, 200.0)),
	]
	phase.on_blink(Vector2.ZERO, Vector2(500.0, 0.0))

	assert_eq(phase.advance(499.0, targets), [] as Array[String], "noch kein Takt")
	assert_eq(phase.advance(1.0, targets), ["on", "beside"] as Array[String], "der erste Takt")
	assert_eq(phase.advance(1500.0, targets).size(), 6, "drei weitere Takte")
	assert_eq(phase.get_trails().size(), 0, "nach 2 s erloschen")
	assert_eq(phase.advance(500.0, targets), [] as Array[String])


func test_two_blinks_leave_two_trails() -> void:
	var phase := PhaseEmber.create(_phase_def)
	phase.on_blink(Vector2.ZERO, Vector2(500.0, 0.0))
	phase.advance(1000.0, [] as Array[TargetCandidate])

	phase.on_blink(Vector2(500.0, 0.0), Vector2(500.0, 400.0))

	assert_eq(phase.get_trails().size(), 2)
	assert_eq(phase.get_trails()[1].start, Vector2(500.0, 0.0))
	assert_eq(phase.get_trails()[1].end, Vector2(500.0, 400.0))


func test_the_phase_ember_description_names_its_numbers() -> void:
	var text := _phase_def.describe()

	assert_string_contains(text, "2 s")
	assert_string_contains(text, "40 %")
	assert_string_contains(text, "120 %")
