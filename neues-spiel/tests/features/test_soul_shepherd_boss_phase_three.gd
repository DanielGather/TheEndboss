extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 9.7 und 9.9): Seelenflut und
# Berserker in der Szene. Ohne Ernte beginnt Phase 3 mit dem Treffer auf 40 %; die Flut warnt 18 s
# später am Rand (1,2 s), dann fährt die türkise Wand, und die Kamera wackelt (3 px, 200 ms). Der
# Berserker beginnt hier nach 1 s: Der Boss ist rot getönt und hält die Sense, eine rote Leiste
# füllt sich in 8 s, die Arena färbt sich, die Kamera wackelt beim Start (6 px, 400 ms); ist der
# Zauber fertig, blitzt die Arena weiß.

const BossScene = preload("res://src/features/boss_arena/soul_shepherd_boss.tscn")
const STEP_MS: float = 100.0
const PLAYER: Vector2 = Vector2(400.0, 800.0)


func _build_boss(gameplay: SoulShepherdGameplayConfig) -> SoulShepherdBoss:
	var boss := BossScene.instantiate() as SoulShepherdBoss
	boss.gameplay_config = gameplay
	add_child_autofree(boss)
	boss.rng = SoulShepherdFixture.seeded()
	boss.begin(SoulShepherdFixture.START)
	return boss


func _steps(boss: SoulShepherdBoss, count: int) -> void:
	for step in count:
		boss.advance(STEP_MS, SoulShepherdFixture.player_at(PLAYER), SoulShepherdFixture.ARENA_SIZE)


func _flood_view(boss: SoulShepherdBoss) -> SweepWallView:
	return boss.get_node("%SoulFlood") as SweepWallView


func _berserk_view(boss: SoulShepherdBoss) -> BerserkView:
	return boss.get_node("%BerserkView") as BerserkView


# --- Seelenflut ---


func test_the_flood_warns_then_sweeps_and_shakes_the_camera() -> void:
	var boss := _build_boss(SoulShepherdFixture.flood_gameplay_config())
	boss.take_damage(180.0)

	_steps(boss, 180)
	assert_true(_flood_view(boss).is_telegraph_visible())
	assert_false(_flood_view(boss).is_wall_visible())
	assert_eq(boss.get_body().get_animation_name(), &"cast")
	watch_signals(boss)
	_steps(boss, 12)

	assert_true(_flood_view(boss).is_wall_visible())
	assert_signal_emitted_with_parameters(boss, "shake_requested", [3.0, 200.0])


# --- Berserker ---


func test_the_berserk_tints_the_boss_and_fills_a_red_bar() -> void:
	var boss := _build_boss(SoulShepherdFixture.berserk_gameplay_config(1.0))
	var status := boss.visual_config.status_look
	_steps(boss, 9)
	assert_false(_berserk_view(boss).is_bar_visible())
	watch_signals(boss)

	_steps(boss, 1)
	assert_signal_emitted_with_parameters(boss, "shake_requested", [6.0, 400.0])
	_steps(boss, 40)

	assert_true(_berserk_view(boss).is_bar_visible())
	assert_eq(boss.get_body().modulate, status.berserk_body_color)
	assert_eq(boss.get_body().get_animation_name(), &"channel")
	var tint := boss.get_node("%BerserkTint") as AreaTelegraph
	assert_almost_eq(tint.get_progress(), 0.5, 0.0001)


func test_the_full_berserk_flashes_the_arena() -> void:
	var boss := _build_boss(SoulShepherdFixture.berserk_gameplay_config(1.0))
	_steps(boss, 89)
	assert_false(_berserk_view(boss).is_flash_visible())

	_steps(boss, 1)

	assert_true(_berserk_view(boss).is_flash_visible())
