extends WarlockBossTestCase

# Portiert aus `WarlockBoss` (warlock.behavior.ts, TheIdle: der Teil, der Pixi-Objekte anlegt,
# bewegt und aufräumt), ohne TS-Test (die Referenz hat keinen). Die Boss-Szene besitzt den
# Domain-Zustand (`WarlockBossState`), führt ihn pro Frame weiter (`advance`) und hält ihre
# Ansichten nach: Körper, Lebensleiste, Debug-Overlay. Die Ansichten der Angriffe stehen in
# `test_warlock_boss_orb_views.gd`, `test_warlock_boss_wall_view.gd` und
# `test_warlock_boss_beams_view.gd`, der Tod und die Anbindung an die Arena in
# `test_warlock_boss_defeat.gd`. Der Boss steht anfangs bei (900, 506).

# --- Anfang ---


func test_the_boss_begins_at_the_given_position_with_full_health() -> void:
	var boss := build_boss()

	assert_eq(boss.get_hitbox().center, START)
	assert_eq(boss.get_hitbox().radius, 55.0)
	assert_eq(boss.get_hp_fraction(), 1.0)
	assert_eq(boss.get_phase(), BossPhase.Phase.ONE)
	assert_false(boss.is_defeated())


func test_the_body_and_the_bar_sit_on_the_boss() -> void:
	var boss := build_boss()

	assert_eq(body_of(boss).position, START)
	assert_eq(bar_of(boss).position, START)
	assert_eq(bar_of(boss).get_fraction(), 1.0)


func test_before_the_boss_begins_nothing_happens() -> void:
	var boss := WarlockBossScene.instantiate() as WarlockBoss
	boss.gameplay_config = WarlockFixture.build_gameplay_config()
	boss.visual_config = WarlockFixture.build_visual_config()
	add_child_autofree(boss)

	var damage := step(boss)

	assert_eq(damage, 0.0)
	assert_false(boss.has_begun())


func test_the_boss_has_begun_after_begin() -> void:
	assert_true(build_boss().has_begun())


func test_the_boss_uses_the_configs_given_to_it() -> void:
	var gameplay := WarlockFixture.build_gameplay_config()
	gameplay.max_hp = 250.0
	var visual := WarlockFixture.build_visual_config()
	visual.hitbox_radius_px = 20.0

	var boss := build_boss(gameplay, visual)

	assert_eq(boss.get_max_hp(), 250.0)
	assert_eq(boss.get_hitbox().radius, 100.0)


func test_the_body_gets_the_visual_config_of_the_boss() -> void:
	# Skalierung 2 statt 5: Der Körper nimmt sie aus der Config des Boss, nicht aus seiner eigenen.
	var visual := WarlockFixture.build_visual_config()
	visual.scale = 2.0

	var boss := build_boss(null, visual)

	assert_eq((body_of(boss).get_node("%Sprite") as AnimatedSprite2D).scale, Vector2(2.0, 2.0))


# --- Schaden an der Figur, Heilung ---


func test_the_damage_to_the_player_comes_back_from_the_step() -> void:
	# Figur bei (980, 506), 80 vom Boss (er schiebt sie erst unter 73 weg). Die Kugel (nach 1 s
	# Abklingzeit, ohne Verzögerung am Freisetzungsbild) liegt im Schritt des Abschusses bei 938 und
	# trifft mit Trefferradius 40 (40 + 18 = 58 gegen Abstand 42) mit 15.
	var visual := WarlockFixture.build_visual_config()
	visual.cast_sync_ability_to_release_frame = false
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.arcane_orb.enabled = true
	gameplay.arcane_orb.cooldown_s = 1.0
	gameplay.arcane_orb.hitbox_radius_px = 40.0
	var boss := build_boss(gameplay, visual)
	var player := player_at(Vector2(980.0, 506.0))

	assert_eq(steps(boss, 10, player), 15.0)


func test_a_miss_heals_the_boss() -> void:
	var boss := build_quiet_boss()
	boss.take_damage(50.0)

	boss.heal_on_player_miss(2)

	assert_almost_eq(boss.get_hp_fraction(), 0.54, 0.0001)


func test_the_bar_shows_the_heal_in_the_next_frame() -> void:
	var boss := build_quiet_boss()
	boss.take_damage(50.0)
	step(boss)

	boss.heal_on_player_miss(5)
	step(boss)

	assert_almost_eq(bar_of(boss).get_fraction(), 0.6, 0.0001)


func test_the_bar_shows_the_heal_at_once() -> void:
	var boss := build_quiet_boss()
	boss.take_damage(50.0)

	boss.heal_on_player_miss(5)

	assert_almost_eq(bar_of(boss).get_fraction(), 0.6, 0.0001)


# --- Debug-Overlay ---


func test_the_overlay_is_hidden_at_the_start() -> void:
	var boss := build_boss()

	assert_false(boss.is_debug_visible())
	assert_false(overlay_of(boss).visible)


func test_the_overlay_can_be_switched_on_and_off() -> void:
	var boss := build_boss()

	boss.set_debug_visible(true)
	assert_true(boss.is_debug_visible())
	assert_true(overlay_of(boss).visible)

	boss.set_debug_visible(false)
	assert_false(overlay_of(boss).visible)


func test_the_overlay_shows_the_shapes_of_the_boss_and_the_player_once_on() -> void:
	var boss := build_boss()
	boss.set_debug_visible(true)

	step(boss, player_at(Vector2(300.0, 800.0)))

	var outlines := overlay_of(boss).build_outlines()
	assert_gte(outlines.size(), 2)
	assert_almost_eq(outlines[1].points[0].distance_to(Vector2(300.0, 800.0)), 18.0, 0.01)


func test_the_overlay_takes_the_orb_radius_from_the_gameplay_config() -> void:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.arcane_orb.enabled = true
	gameplay.arcane_orb.cooldown_s = 1.0
	gameplay.arcane_orb.hitbox_radius_px = 33.0
	var visual := WarlockFixture.build_visual_config()
	visual.cast_sync_ability_to_release_frame = false
	var boss := build_boss(gameplay, visual)
	boss.set_debug_visible(true)
	steps(boss, 10, player_at(Vector2(1700.0, 506.0)))

	var outlines := overlay_of(boss).build_outlines()

	assert_eq(outlines.size(), 3)
	var orb_position := boss.get_state().get_attacks().orbs.get_orbs()[0].position
	assert_almost_eq(outlines[2].points[0].distance_to(orb_position), 33.0, 0.01)


func test_switching_the_overlay_on_shows_the_shapes_of_the_last_frame_at_once() -> void:
	var boss := build_boss()
	step(boss, player_at(Vector2(300.0, 800.0)))

	boss.set_debug_visible(true)

	assert_gte(overlay_of(boss).build_outlines().size(), 2)


func test_switching_the_overlay_on_before_the_first_frame_shows_nothing_yet() -> void:
	var boss := build_boss()

	boss.set_debug_visible(true)

	assert_eq(overlay_of(boss).build_outlines().size(), 0)
