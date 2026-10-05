extends WarlockBossTestCase

# Zu `isDefeated` und `BossGame.applyDamageToBoss` (warlock.behavior.ts, BossGame.ts, TheIdle) gibt
# es in der Referenz keinen Test; alle Tests sind neu. Bei 0 Leben ist der Boss besiegt: Das Signal
# `defeated` kommt genau einmal (die Arena meldet daraufhin den Sieg, 7d), der Körper spielt den
# Tod, was in der Luft ist, verschwindet, und der Boss bewegt sich, schießt und trifft nicht mehr.
# In der Referenz endet der Kampf beim Sieg sofort (`finish`), der Boss wird nicht mehr angefasst.


func _watched_boss() -> WarlockBoss:
	var boss := build_quiet_boss()
	watch_signals(boss)
	return boss


func test_damage_that_leaves_life_does_not_defeat_the_boss() -> void:
	var boss := _watched_boss()

	boss.take_damage(99.0)

	assert_false(boss.is_defeated())
	assert_signal_not_emitted(boss, "defeated")
	assert_false(body_of(boss).is_dead())


func test_lethal_damage_defeats_the_boss_and_emits_the_signal_once() -> void:
	var boss := _watched_boss()

	boss.take_damage(100.0)

	assert_true(boss.is_defeated())
	assert_signal_emit_count(boss, "defeated", 1)


func test_more_damage_after_the_defeat_does_not_emit_it_again() -> void:
	var boss := _watched_boss()
	boss.take_damage(100.0)

	boss.take_damage(50.0)
	boss.take_damage(50.0)

	assert_signal_emit_count(boss, "defeated", 1)


func test_overkill_defeats_the_boss_too() -> void:
	var boss := _watched_boss()

	boss.take_damage(5000.0)

	assert_true(boss.is_defeated())
	assert_eq(boss.get_hp_fraction(), 0.0)


func test_the_body_plays_the_death_clip() -> void:
	var boss := _watched_boss()

	boss.take_damage(100.0)

	assert_true(body_of(boss).is_dead())
	assert_eq(body_of(boss).get_animation_name(), &"death")


func test_the_body_stays_dead_when_the_boss_is_advanced_further() -> void:
	var boss := _watched_boss()
	boss.take_damage(100.0)

	steps(boss, 5)

	assert_eq(body_of(boss).get_animation_name(), &"death")


func test_the_bar_is_empty() -> void:
	var boss := _watched_boss()

	boss.take_damage(100.0)

	assert_eq(bar_of(boss).get_fraction(), 0.0)


func test_a_defeated_boss_does_not_move_shoot_or_hit_any_more() -> void:
	var boss := build_boss(WarlockBossFixture.wandering_gameplay_config())
	boss.take_damage(100.0)
	var position_before := boss.get_hitbox().center

	var damage := steps(boss, 20, player_at(boss.get_hitbox().center))

	assert_eq(damage, 0.0)
	assert_eq(boss.get_hitbox().center, position_before)


func test_everything_in_the_air_disappears_with_the_defeat() -> void:
	# Phase 3 mit Geschoss, Welle und Säule in der Luft; nach dem Tod sind die Ansichten weg.
	var gameplay := WarlockBossFixture.still_gameplay_config()
	var boss := build_boss(gameplay)
	boss.take_damage(75.0)
	var player := player_at(Vector2(1700.0, 506.0))
	steps(boss, 12, player)
	assert_gt(bolts_of(boss).get_child_count(), 0)
	assert_gt(waves_of(boss).get_child_count(), 0)
	assert_gt(pillars_of(boss).get_child_count(), 0)

	boss.take_damage(100.0)

	assert_eq(bolts_of(boss).get_child_count(), 0)
	assert_eq(waves_of(boss).get_child_count(), 0)
	assert_eq(pillars_of(boss).get_child_count(), 0)


func test_a_fade_out_in_the_air_disappears_with_the_defeat_too() -> void:
	# Eine Säule ist gerade zu Ende und klingt aus: Auch diese Ansicht verschwindet beim Tod.
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.wave.damage = 0.0
	gameplay.wave.interval_s = 100000.0
	gameplay.pillars.zone_count = 1
	gameplay.pillars.spawn_interval_s = 100000.0
	gameplay.pillars.warning_duration_s = 0.1
	gameplay.pillars.active_duration_s = 0.1
	var boss := build_boss(gameplay)
	boss.take_damage(75.0)
	for index in 4:
		boss.advance(50.0, far_player(), ARENA_SIZE)
	assert_eq(pillars_of(boss).get_child_count(), 1, "das Ausklingen läuft noch")

	boss.take_damage(100.0)

	assert_eq(pillars_of(boss).get_child_count(), 0)


func test_a_defeated_boss_is_not_healed_by_a_miss() -> void:
	var boss := _watched_boss()
	boss.take_damage(100.0)

	boss.heal_on_player_miss(3)

	assert_true(boss.is_defeated())
	assert_eq(bar_of(boss).get_fraction(), 0.0)


func test_the_state_of_the_boss_is_readable() -> void:
	var boss := build_quiet_boss()

	assert_true(boss.get_state() is WarlockBossState)
	assert_eq(boss.get_state().get_hp(), 100.0)
