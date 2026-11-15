extends GutTest

# Neu (PRD Schmiede-Kunstwerke 3, Runde 3, 15.11.2026): die Effekte am Blink (bisher nur im
# Boss-Kampf; Phasenglut geändert mit Daniel am selben Tag). Echte Werte: Phasenglut Spur und
# brennender Boden (Radius 180) 3 s, alle 0,5 s 40 %, Explosion am Ziel 120 % (Radius 180);
# Spiegelbild Abbild am Start des Blinks 3 s, schießt mit 50 % Schaden mit.

const POOL_PATH: String = "res://src/config/crafting/forge_artwork_effect_pool.tres"

var _phase_def: PhaseEmberEffectDef
var _mirror_def: MirrorImageEffectDef


func before_all() -> void:
	var pool := load(POOL_PATH) as ArtworkEffectPool
	_phase_def = pool.get_effect("phase_ember") as PhaseEmberEffectDef
	_mirror_def = pool.get_effect("mirror_image") as MirrorImageEffectDef


func _target(target_id: String, position: Vector2, radius: float = 10.0) -> TargetCandidate:
	return TargetCandidate.create(target_id, position, radius)


# Phasenglut


func test_the_real_phase_ember_config_is_valid() -> void:
	assert_not_null(_phase_def)
	assert_eq(_phase_def.validate(), [] as Array[String])
	assert_eq(_phase_def.trail_duration_ms, 3000.0)
	assert_eq(_phase_def.trail_tick_ms, 500.0)
	assert_eq(_phase_def.trail_damage_percent, 40.0)
	assert_eq(_phase_def.explosion_damage_percent, 120.0)
	assert_eq(_phase_def.explosion_radius, 180.0)
	assert_eq(_phase_def.ground_radius, 180.0)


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


func test_the_trail_burns_every_half_second_for_three_seconds() -> void:
	var phase := PhaseEmber.create(_phase_def)
	var targets: Array[TargetCandidate] = [
		_target("on", Vector2(250.0, 0.0)),
		_target("beside", Vector2(250.0, _phase_def.trail_radius + 5.0)),
		_target("far", Vector2(250.0, 200.0)),
	]
	phase.on_blink(Vector2.ZERO, Vector2(500.0, 0.0))

	assert_eq(phase.advance(499.0, targets), [] as Array[String], "noch kein Takt")
	assert_eq(phase.advance(1.0, targets), ["on", "beside"] as Array[String], "der erste Takt")
	assert_eq(phase.advance(2500.0, targets).size(), 10, "fünf weitere Takte")
	assert_eq(phase.get_trails().size(), 0, "nach 3 s erloschen")
	assert_eq(phase.advance(500.0, targets), [] as Array[String])


func test_the_ground_around_the_target_burns_too_but_hits_once_per_tick() -> void:
	var phase := PhaseEmber.create(_phase_def)
	var radius := _phase_def.ground_radius
	var targets: Array[TargetCandidate] = [
		_target("behind", Vector2(500.0 + radius + 5.0, 0.0)),
		_target("aside", Vector2(500.0, radius + 15.0)),
		_target("on_both", Vector2(480.0, 0.0)),
	]
	phase.on_blink(Vector2.ZERO, Vector2(500.0, 0.0))

	assert_eq(
		phase.advance(500.0, targets),
		["behind", "on_both"] as Array[String],
		"hinter dem Ziel nur im Boden, auf Linie und Boden einmal"
	)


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

	assert_string_contains(text, "3 s")
	assert_string_contains(text, "40 %")
	assert_string_contains(text, "120 %")
	assert_string_contains(text, "Umkreis von 180")


# Spiegelbild


func test_the_real_mirror_image_config_is_valid() -> void:
	assert_not_null(_mirror_def)
	assert_eq(_mirror_def.validate(), [] as Array[String])
	assert_eq(_mirror_def.duration_ms, 3000.0)
	assert_eq(_mirror_def.damage_percent, 50.0)


func test_a_blink_leaves_the_image_at_the_start_for_three_seconds() -> void:
	var mirror := MirrorImage.create(_mirror_def)
	assert_false(mirror.is_active())

	mirror.on_blink(Vector2(100.0, 200.0))
	assert_true(mirror.is_active())
	assert_eq(mirror.get_position(), Vector2(100.0, 200.0))
	mirror.tick(2999.0)
	assert_true(mirror.is_active())
	mirror.tick(1.0)

	assert_false(mirror.is_active())


func test_a_new_blink_moves_the_image_and_starts_the_time_again() -> void:
	var mirror := MirrorImage.create(_mirror_def)
	mirror.on_blink(Vector2.ZERO)
	mirror.tick(2000.0)

	mirror.on_blink(Vector2(50.0, 0.0))
	mirror.tick(2000.0)

	assert_true(mirror.is_active())
	assert_eq(mirror.get_position(), Vector2(50.0, 0.0))


func test_the_image_shoots_with_half_the_damage_and_the_same_crits() -> void:
	var mirror := MirrorImage.create(_mirror_def)
	var stats := FireballCombatStats.create(40.0, 0.3, 2.5, 0.2)

	var shot := mirror.build_shot_stats(stats)

	assert_eq(shot.damage, 20.0)
	assert_eq(shot.crit_chance, 0.3)
	assert_eq(shot.crit_damage, 2.5)


func test_the_mirror_image_description_names_its_numbers() -> void:
	var text := _mirror_def.describe()

	assert_string_contains(text, "3 s")
	assert_string_contains(text, "50 %")
