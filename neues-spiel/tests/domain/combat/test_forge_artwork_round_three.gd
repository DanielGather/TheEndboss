extends GutTest

# Neu (PRD Schmiede-Kunstwerke 3, Runde 3, 15.11.2026; Werte geändert mit Daniel am selben Tag):
# Feuernova im Lauf. Echte Werte: jeder 20. Kill, Welle bis Radius 300 in 0,5 s, 200 % des
# Treffer-Schadens des Feuerballs. Letzter Funke: unter 25 % Leben 5 s lang 25 % Tempo für Gegner
# und Geschosse, alle Treffer kritisch, höchstens einmal je 90 s. Phasenglut und Spiegelbild (am
# Blink) stehen in `test_forge_artwork_blink_effects.gd`.

const POOL_PATH: String = "res://src/config/crafting/forge_artwork_effect_pool.tres"

var _nova_def: FireNovaEffectDef
var _spark_def: LastSparkEffectDef
var _pool: ArtworkEffectPool


func before_all() -> void:
	_pool = load(POOL_PATH) as ArtworkEffectPool
	_nova_def = _pool.get_effect("fire_nova") as FireNovaEffectDef
	_spark_def = _pool.get_effect("last_spark") as LastSparkEffectDef


func _target(target_id: String, position: Vector2, radius: float = 10.0) -> TargetCandidate:
	return TargetCandidate.create(target_id, position, radius)


# Feuernova


func test_the_real_nova_config_is_valid() -> void:
	assert_not_null(_nova_def)
	assert_eq(_nova_def.validate(), [] as Array[String])
	assert_eq(_nova_def.kills_per_nova, 20)
	assert_eq(_nova_def.max_radius, 300.0)
	assert_eq(_nova_def.damage_percent, 200.0)


func test_the_twentieth_kill_starts_a_nova_at_the_player() -> void:
	var nova := FireNova.create(_nova_def)

	assert_false(nova.on_kills(19, Vector2.ZERO), "19 Kills reichen nicht")
	assert_false(nova.is_active())
	assert_true(nova.on_kills(1, Vector2(50.0, 60.0)), "der 20.")
	assert_true(nova.is_active())
	assert_eq(nova.get_center(), Vector2(50.0, 60.0))


func test_the_count_carries_over_to_the_next_nova() -> void:
	var nova := FireNova.create(_nova_def)

	assert_true(nova.on_kills(25, Vector2.ZERO), "20 erreicht, 5 bleiben")
	assert_false(nova.on_kills(14, Vector2.ZERO), "19")
	assert_true(nova.on_kills(1, Vector2.ZERO), "wieder 20")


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
	nova.on_kills(20, Vector2.ZERO)

	assert_eq(nova.advance(250.0, targets), ["near"] as Array[String], "Radius 150")
	assert_eq(nova.advance(100.0, targets), [] as Array[String], "Radius 210, near schon getroffen")
	assert_eq(nova.advance(150.0, targets), ["far"] as Array[String], "Radius 300")
	assert_false(nova.is_active(), "nach 0,5 s vorbei")
	assert_eq(nova.advance(100.0, targets), [] as Array[String])


func test_the_nova_description_names_its_numbers() -> void:
	var text := _nova_def.describe()

	assert_string_contains(text, "20.")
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
	assert_eq(_spark_def.duration_ms, 5000.0)
	assert_eq(_spark_def.world_time_scale, 0.25)
	assert_eq(_spark_def.cooldown_ms, 90000.0)


func test_falling_below_a_quarter_slows_the_world_for_five_seconds() -> void:
	var spark := LastSpark.create(_spark_def)

	assert_false(spark.on_player_damaged(0.3), "über 25 %")
	assert_eq(spark.get_world_time_scale(), 1.0)
	assert_true(spark.on_player_damaged(0.2))
	assert_eq(spark.get_world_time_scale(), 0.25)
	spark.tick(4999.0)
	assert_true(spark.is_active())
	spark.tick(1.0)
	assert_false(spark.is_active())
	assert_eq(spark.get_world_time_scale(), 1.0)


func test_the_last_spark_waits_ninety_seconds_before_it_starts_again() -> void:
	var spark := LastSpark.create(_spark_def)
	spark.on_player_damaged(0.2)

	spark.tick(89999.0)
	assert_false(spark.on_player_damaged(0.1), "noch keine 90 s")
	spark.tick(1.0)
	assert_true(spark.on_player_damaged(0.1))


func test_the_remaining_fraction_runs_from_one_to_zero() -> void:
	var spark := LastSpark.create(_spark_def)
	assert_eq(spark.get_remaining_fraction(), 0.0)

	spark.on_player_damaged(0.2)
	spark.tick(1250.0)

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
	assert_eq(offense.get_world_time_scale(), 0.25)
	offense.tick(5000.0)
	assert_false(offense.force_crit(normal, 2.0).is_crit, "vorbei")


func test_without_the_last_spark_the_world_keeps_its_pace() -> void:
	var offense := _offense_with("heat_build_up")

	assert_false(offense.on_player_damaged(0.1))
	assert_eq(offense.get_world_time_scale(), 1.0)
	assert_false(offense.force_crit(DamageRoll.create(10.0, false), 2.0).is_crit)


func test_the_last_spark_description_names_its_numbers() -> void:
	var text := _spark_def.describe()

	assert_string_contains(text, "25 %")
	assert_string_contains(text, "5 s")
	assert_string_contains(text, "um 75 % langsamer")
	assert_string_contains(text, "90 s")
