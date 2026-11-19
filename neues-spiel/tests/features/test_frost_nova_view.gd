extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.4, neu nach Daniels Probelauf 19.11.2026):
# Die Warnung des Winters in der Szene des Deathknight. Die Arena färbt sich weiß bis auf den
# freien Kreis. Echte Config der Szene, der Boss steht (Tempo 0,0001), kein Sturm, kein Griff; er
# beginnt in Phase 3 (60 Schaden, Schild aus). Nova 2 s nach Phase 3, Warnung 5 s, Eis 4 s,
# Alpha 0,6.

const DeathknightBossScene = preload("res://src/features/boss_arena/deathknight_boss.tscn")
const START: Vector2 = Vector2(900.0, 506.5)
const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)


func _build_boss() -> DeathknightBoss:
	var boss := DeathknightBossScene.instantiate() as DeathknightBoss
	var config := boss.config.duplicate() as DeathknightConfig
	DeathknightFixture.keep_first_values(config)
	var nova := config.frost_nova
	DeathknightFixture.make_still(config)
	config.frost_nova = nova
	config.shield = BossShieldConfig.new()
	config.shield.max_shield = 0.0
	config.shield.start_shield = 0.0
	boss.config = config
	add_child_autofree(boss)
	boss.rng = DeathknightFixture.rng()
	boss.begin(START)
	boss.take_damage(60.0)
	return boss


func _view(boss: DeathknightBoss) -> FrostNovaView:
	return boss.get_node("NovaView") as FrostNovaView


func test_the_arena_turns_white_around_the_free_circle_while_warning_and_on_the_ice() -> void:
	var boss := _build_boss()
	var player := CircleHitbox.create(START + Vector2(600.0, 0.0), 18.0)
	boss.advance(1999.0, player, ARENA_SIZE)
	assert_false(_view(boss).is_showing())

	boss.advance(1.0, player, ARENA_SIZE)
	boss.advance(2500.0, player, ARENA_SIZE)

	assert_true(_view(boss).is_showing())
	assert_almost_eq(_view(boss).get_current_color().a, 0.6 * 0.5, 0.0001)
	var nova := boss.get_state().get_frost_nova()
	for rect in _view(boss).get_frozen_rects():
		var nearest := nova.get_safe_center().clamp(rect.position, rect.end)
		var gap := nova.get_safe_center().distance_to(nearest)
		assert_true(gap >= nova.get_safe_radius() - 6.0, "kein Rechteck im freien Kreis")

	boss.advance(2500.0, player, ARENA_SIZE)
	assert_true(_view(boss).is_showing(), "das Eis liegt")
	assert_almost_eq(_view(boss).get_current_color().a, 0.6, 0.0001)

	boss.advance(4000.0, player, ARENA_SIZE)
	assert_false(_view(boss).is_showing())


func test_the_frozen_strips_cover_about_92_percent_of_the_arena() -> void:
	var boss := _build_boss()
	var player := CircleHitbox.create(START, 18.0)
	boss.advance(2000.0, player, ARENA_SIZE)
	boss.advance(16.0, player, ARENA_SIZE)

	var area := 0.0
	for rect in _view(boss).get_frozen_rects():
		area += rect.get_area()

	assert_almost_eq(area / (ARENA_SIZE.x * ARENA_SIZE.y), 0.92, 0.01, "eingestellt in Etappe 13")


func test_the_boss_reports_no_dodge_problem_for_the_naked_character() -> void:
	var boss := _build_boss()
	var baseline := PlayerBaseline.create(400.0, 18.0, 250.0, 0.5, ARENA_SIZE)

	assert_eq(boss.find_feasibility_problems(baseline), [] as Array[String])


func test_the_frost_bolts_are_shown_on_the_ice() -> void:
	var boss := _build_boss()
	var player := CircleHitbox.create(START + Vector2(600.0, 0.0), 18.0)
	boss.advance(2000.0, player, ARENA_SIZE)
	boss.advance(5000.0, player, ARENA_SIZE)
	assert_eq(_view(boss).get_bolt_count(), 0, "eingefroren, der erste Blitz kommt 0,3 s später")

	boss.advance(300.0, player, ARENA_SIZE)

	assert_eq(_view(boss).get_bolt_count(), 1)
