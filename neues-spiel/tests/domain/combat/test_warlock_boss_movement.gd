extends GutTest

# Zu `update` (Bewegung und `shouldTelegraph`, warlock.behavior.ts, TheIdle) gibt es in der Referenz
# keinen Test; alle Tests sind neu, die Erwartung von Hand gerechnet. Die Bewegung selbst prüft
# `test_boss_mover*.gd` genau; hier die Verdrahtung im Boss: Er wandert mit den Werten der Config,
# der Radius seiner Hitbox gilt für Rand und Figur, und er bremst (Telegraph), wenn die nächste
# Arkankugel in höchstens 0,5 s fällig ist oder er sie gerade zaubert. Boss bei (900, 506) in einer
# Arena von 1800 x 1013, Radius 55, Rand 95 (x von 95 bis 1705, y von 95 bis 918), Tempo 200,
# Anfahrzeit 0,3 s.  Seed 1 würfelt zuerst (0,3295590877533; 0,27659484744072): Ziel (625,590;
# 322,638), 330,03 vom Start entfernt, also gleich gültig; Richtung (-0,8315; -0,5557),
# Geschwindigkeit (-166,29; -111,12).

const START: Vector2 = WarlockBossFixture.START


func _wandering_boss() -> WarlockBossState:
	return WarlockBossFixture.build(WarlockBossFixture.wandering_gameplay_config())


## Ein Boss, der jede Sekunde eine Kugel schießt, also 0,5 s vor dem Zauber bremst.
func _shooting_boss() -> WarlockBossState:
	return WarlockBossFixture.build(WarlockBossFixture.shooting_gameplay_config())


func test_a_new_boss_stands_still() -> void:
	assert_eq(_wandering_boss().get_velocity(), Vector2.ZERO)


func test_the_boss_drives_toward_a_rolled_target() -> void:
	var boss := _wandering_boss()

	WarlockBossFixture.step(boss, 1000.0)

	assert_almost_eq(boss.get_velocity().x, -166.2918, 0.01)
	assert_almost_eq(boss.get_velocity().y, -111.1172, 0.01)
	assert_almost_eq(boss.get_position().x, 733.7082, 0.01)
	assert_almost_eq(boss.get_position().y, 394.8828, 0.01)


func test_the_hitbox_moves_with_the_boss() -> void:
	var boss := _wandering_boss()

	WarlockBossFixture.step(boss, 1000.0)

	assert_eq(boss.get_hitbox().center, boss.get_position())


func test_the_speed_comes_from_the_config() -> void:
	var gameplay := WarlockBossFixture.wandering_gameplay_config()
	gameplay.movement.speed = 100.0
	var boss := WarlockBossFixture.build(gameplay)

	WarlockBossFixture.step(boss, 1000.0)

	assert_almost_eq(boss.get_velocity().length(), 100.0, 0.001)


func test_the_boss_accelerates_over_time() -> void:
	# Anfahrzeit 0,3 s: in 100 ms ändert sich jede Achse der Geschwindigkeit um höchstens
	# 200 / 0,3 * 0,1 = 66,67 (die Wunschgeschwindigkeit ist (-166,29; -111,12)).
	var boss := _wandering_boss()

	WarlockBossFixture.step(boss, 100.0)

	assert_almost_eq(boss.get_velocity().x, -66.667, 0.01)
	assert_almost_eq(boss.get_velocity().y, -66.667, 0.01)


func test_the_boss_is_pushed_out_of_the_player_by_the_sum_of_the_radii() -> void:
	# Boss-Radius 55 plus Figur 18 = 73: Eine Figur genau auf dem Boss schiebt ihn auf Abstand 73.
	var boss := _wandering_boss()
	var player := WarlockBossFixture.player_at(START, 18.0)

	WarlockBossFixture.step(boss, 16.0, player)

	assert_almost_eq(boss.get_position().distance_to(START), 73.0, 0.01)


func test_the_boss_radius_comes_from_the_visual_config() -> void:
	# Hitbox-Radius 20 mal Skalierung 5 = 100: Die Figur schiebt den Boss auf 100 + 18 = 118.
	var visual := WarlockFixture.build_visual_config()
	visual.hitbox_radius_px = 20.0
	var boss := WarlockBossFixture.build(WarlockBossFixture.wandering_gameplay_config(), visual)
	var player := WarlockBossFixture.player_at(START, 18.0)

	WarlockBossFixture.step(boss, 16.0, player)

	assert_almost_eq(boss.get_position().distance_to(START), 118.0, 0.01)


func test_the_boss_never_leaves_the_margin_of_the_arena() -> void:
	# Rand = Radius 55 plus 40: x von 95 bis 1705, y von 95 bis 918.
	var boss := _wandering_boss()
	var rng := BossMoverFixture.seeded(7)
	var far_player := BossMoverFixture.far_player()

	for step in 3000:
		boss.advance(16.0, far_player, WarlockBossFixture.ARENA_SIZE, rng)
		var position := boss.get_position()
		assert_between(position.x, 94.99, 1705.01, "Schritt %d" % step)
		assert_between(position.y, 94.99, 918.01, "Schritt %d" % step)


func test_the_margin_follows_the_edge_margin_and_the_radius() -> void:
	# Rand 200 + Radius 100 = 300 (Hitbox-Radius 20 mal 5): x von 300 bis 1500, y von 300 bis 713.
	var gameplay := WarlockBossFixture.wandering_gameplay_config()
	gameplay.movement.edge_margin = 200.0
	var visual := WarlockFixture.build_visual_config()
	visual.hitbox_radius_px = 20.0
	var boss := WarlockBossFixture.build(gameplay, visual)
	var rng := BossMoverFixture.seeded(7)
	var far_player := BossMoverFixture.far_player()

	for step in 1500:
		boss.advance(16.0, far_player, WarlockBossFixture.ARENA_SIZE, rng)
		var position := boss.get_position()
		assert_between(position.x, 299.99, 1500.01, "Schritt %d" % step)
		assert_between(position.y, 299.99, 713.01, "Schritt %d" % step)


func test_the_boss_picks_its_targets_with_the_generator_of_the_step() -> void:
	# Ein Ziel kostet zwei Würfe (erster Versuch gilt), danach fährt er ohne Würfe weiter.
	var boss := _wandering_boss()
	var rng := BossMoverFixture.seeded(1)
	var twin := BossMoverFixture.seeded(1)
	twin.randf()
	twin.randf()

	boss.advance(100.0, BossMoverFixture.far_player(), WarlockBossFixture.ARENA_SIZE, rng)
	boss.advance(100.0, BossMoverFixture.far_player(), WarlockBossFixture.ARENA_SIZE, rng)

	assert_eq(rng.randf(), twin.randf())


# --- Telegraph ---


func test_the_boss_does_not_telegraph_while_the_next_shot_is_far() -> void:
	var boss := _shooting_boss()

	for step in 5:
		WarlockBossFixture.step(boss, 100.0)

	assert_false(boss.is_telegraphing())
	assert_eq(boss.get_attacks().orbs.get_ms_until_next_cast(), 500.0)


func test_the_boss_telegraphs_when_the_next_shot_is_due_within_half_a_second() -> void:
	# Takt 1 s, Schritte zu 100 ms: Vor dem 6. Schritt steht der Zähler auf genau 500 ms: Genau auf
	# der Grenze (`<=`) beginnt das Abbremsen. Vor dem 5. Schritt (600 ms) noch nicht.
	var boss := _shooting_boss()
	for step in 4:
		WarlockBossFixture.step(boss, 100.0)
	assert_eq(boss.get_attacks().orbs.get_ms_until_next_cast(), 600.0)
	WarlockBossFixture.step(boss, 100.0)
	assert_false(boss.is_telegraphing(), "mit 600 ms Rest fährt er noch")
	assert_eq(boss.get_attacks().orbs.get_ms_until_next_cast(), 500.0)

	WarlockBossFixture.step(boss, 100.0)

	assert_true(boss.is_telegraphing(), "mit 500 ms Rest bremst er")


func test_the_boss_slows_down_while_telegraphing() -> void:
	# Der Weg ist leicht gekrümmt (jede Achse beschleunigt für sich, die Richtung zum Ziel ändert
	# sich mit der Position); unabhängig in Python nachgerechnet: Nach fünf Schritten zu 100 ms
	# fährt er mit (-167,594; -109,143); der sechste bremst jede Achse um 66,67: (-100,928;
	# -42,476).
	var boss := _shooting_boss()
	for step in 5:
		WarlockBossFixture.step(boss, 100.0)
	assert_almost_eq(boss.get_velocity().x, -167.5944, 0.01)
	assert_almost_eq(boss.get_velocity().y, -109.1427, 0.01)

	WarlockBossFixture.step(boss, 100.0)

	assert_almost_eq(boss.get_velocity().x, -100.9277, 0.01)
	assert_almost_eq(boss.get_velocity().y, -42.4760, 0.01)


func test_the_boss_comes_to_a_stop_before_the_shot() -> void:
	# Bremsen ab Schritt 6: y erreicht 0 im 7., x im 8. Schritt; nach dem 9. steht er
	# (Python-Rechnung).
	var boss := _shooting_boss()

	for step in 9:
		WarlockBossFixture.step(boss, 100.0)

	assert_true(boss.is_telegraphing())
	assert_eq(boss.get_velocity(), Vector2.ZERO)


func test_the_boss_is_still_telegraphing_in_the_step_that_starts_the_cast() -> void:
	# Vor dem 10. Schritt stehen noch 100 ms: Er bremst noch, der Zauber beginnt in diesem Schritt.
	var boss := _shooting_boss()

	for step in 10:
		WarlockBossFixture.step(boss, 100.0)

	assert_true(boss.is_telegraphing())
	assert_true(boss.get_attacks().orbs.is_casting())


func test_the_boss_stands_still_during_the_cast_and_wanders_again_after_the_shot() -> void:
	# Der Zauber beginnt im 10. Schritt, die Kugel fliegt 250 ms später im 12. Schritt los: Bis dahin
	# steht der Boss, im 13. Schritt wandert er wieder (700 ms bis zum nächsten Zauber).
	var boss := _shooting_boss()

	for step in 12:
		WarlockBossFixture.step(boss, 100.0)
	assert_true(boss.is_telegraphing(), "im 12. Schritt noch")
	assert_eq(boss.get_attacks().orbs.get_orbs().size(), 1)

	WarlockBossFixture.step(boss, 100.0)

	assert_false(boss.is_telegraphing())
	assert_eq(boss.get_attacks().orbs.get_ms_until_next_cast(), 700.0)


func test_the_telegraph_time_comes_from_the_config() -> void:
	# Telegraph 0,2 s: Mit 500 ms Rest bremst der Boss noch nicht, mit 200 ms schon.
	var gameplay := WarlockBossFixture.shooting_gameplay_config()
	gameplay.telegraph_duration_s = 0.2
	var boss := WarlockBossFixture.build(gameplay)
	for step in 6:
		WarlockBossFixture.step(boss, 100.0)
	assert_eq(boss.get_attacks().orbs.get_ms_until_next_cast(), 400.0)
	assert_false(boss.is_telegraphing())

	WarlockBossFixture.step(boss, 100.0)
	WarlockBossFixture.step(boss, 100.0)
	assert_eq(boss.get_attacks().orbs.get_ms_until_next_cast(), 200.0)
	assert_false(boss.is_telegraphing(), "vor dem Schritt standen noch 300 ms")

	WarlockBossFixture.step(boss, 100.0)
	assert_true(boss.is_telegraphing(), "vor diesem Schritt standen genau 200 ms")


# --- Reihenfolge ---


func test_an_orb_starts_at_the_position_the_boss_has_after_moving() -> void:
	# Referenz: erst die Bewegung, dann der Angriff. Die Kugel startet auf der neuen Position des
	# Boss (hier ohne Verzögerung am Freisetzungsbild), fliegt im selben Schritt (1 s) weiter und liegt
	# danach `Geschwindigkeit * 1 s` davor.
	var gameplay := WarlockBossFixture.shooting_gameplay_config()
	var visual := WarlockFixture.build_visual_config()
	visual.cast_sync_ability_to_release_frame = false
	var boss := WarlockBossFixture.build(gameplay, visual)
	var player := WarlockBossFixture.player_at(Vector2(1700.0, 900.0))

	WarlockBossFixture.step(boss, 1000.0, player)

	var orb := boss.get_attacks().orbs.get_orbs()[0]
	var start_of_orb := orb.position - orb.velocity * 1.0
	assert_almost_eq(start_of_orb.x, boss.get_position().x, 0.01)
	assert_almost_eq(start_of_orb.y, boss.get_position().y, 0.01)
	assert_ne(boss.get_position(), START)
