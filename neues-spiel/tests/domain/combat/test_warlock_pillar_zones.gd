extends WarlockPillarTestCase

# Zu `updateBlizzard`, `spawnPillarFadeOut` und `updatePillarFadeOuts` (warlock.behavior.ts,
# TheIdle) gibt es in der Referenz keinen Test; alle Tests sind neu, die Erwartung von Hand
# gerechnet. Hier: der Lebenszyklus einer Säule (Warnung, aktiv, Ende) und das Ausklingen; Takt in
# `test_warlock_pillar_ability.gd`, Treffer in `test_warlock_pillar_hits.gd`. Eine Säule: Warnung 1
# s, aktiv 2,5 s, danach klingt sie 200 ms aus; es gibt nur diese eine Säule
# (`_single_pillar_config`).


func _ability_with_one_pillar() -> WarlockPillarAbility:
	var ability := _ability(_single_pillar_config())
	_advance(ability, 0.0)
	return ability


# --- Warnung und aktiv ---


func test_a_pillar_warns_for_the_warning_time() -> void:
	var ability := _ability_with_one_pillar()

	_advance(ability, 999.0)

	var zone := ability.get_zones()[0]
	assert_eq(zone.state, HazardZone.State.WARNING)
	assert_almost_eq(zone.remaining_ms, 1.0, 0.0001)


func test_a_pillar_becomes_active_when_the_warning_runs_out() -> void:
	var ability := _ability_with_one_pillar()

	_advance(ability, 1000.0)

	var zone := ability.get_zones()[0]
	assert_eq(zone.state, HazardZone.State.ACTIVE)
	assert_eq(zone.remaining_ms, 2500.0)


func test_an_active_pillar_counts_down() -> void:
	var ability := _ability_with_one_pillar()
	_advance(ability, 1000.0)

	_advance(ability, 1000.0)

	assert_eq(ability.get_zones()[0].remaining_ms, 1500.0)


func test_the_warning_and_active_times_come_from_the_config() -> void:
	var config := _single_pillar_config()
	config.warning_duration_s = 0.5
	config.active_duration_s = 1.5
	var ability := _ability(config)
	_advance(ability, 0.0)

	_advance(ability, 500.0)

	var zone := ability.get_zones()[0]
	assert_eq(zone.state, HazardZone.State.ACTIVE)
	assert_eq(zone.remaining_ms, 1500.0)


# --- Ende und Ausklingen ---


func test_an_active_pillar_ends_when_its_time_is_up_exactly() -> void:
	var ability := _ability_with_one_pillar()
	_advance(ability, 1000.0)

	_advance(ability, 2499.0)
	assert_eq(ability.get_zones().size(), 1, "kurz vor dem Ende steht sie noch")

	_advance(ability, 1.0)
	assert_eq(ability.get_zones().size(), 0)


func test_a_pillar_that_ends_leaves_a_fade_out_at_its_place() -> void:
	# Die Säule endet im letzten Schritt von 100 ms; das Ausklingen läuft in diesem Schritt schon.
	var ability := _ability_with_one_pillar()
	var place := ability.get_zones()[0].position
	_advance(ability, 1000.0)
	_advance(ability, 2400.0)
	_advance(ability, 100.0)

	var fade_outs := ability.get_fade_outs()

	assert_eq(fade_outs.size(), 1)
	assert_eq(fade_outs[0].position, place)
	assert_eq(fade_outs[0].elapsed_ms, 100.0)


func test_a_fade_out_that_is_over_in_the_step_it_starts_does_not_appear() -> void:
	# Endet die Säule in einem Schritt von 2500 ms, ist das Ausklingen (200 ms) im selben Schritt
	# schon vorbei (Referenz: Spawn, dann die Uhr, dann das Aufräumen).
	var ability := _ability_with_one_pillar()
	_advance(ability, 1000.0)

	_advance(ability, 2500.0)

	assert_eq(ability.get_zones().size(), 0)
	assert_eq(ability.get_fade_outs().size(), 0)


func test_a_fade_out_lasts_for_the_duration_of_its_clip() -> void:
	# Ausklingen: 2 Bilder bei 10 fps = 200 ms. Der Schritt, in dem die Säule endet, zählt schon mit
	# (1 ms), danach fehlen noch 199 ms.
	var ability := _ability_with_one_pillar()
	_advance(ability, 1000.0)
	_advance(ability, 2499.0)
	_advance(ability, 1.0)
	assert_eq(ability.get_fade_outs().size(), 1)

	_advance(ability, 198.0)
	assert_eq(ability.get_fade_outs().size(), 1, "199 ms: noch da")

	_advance(ability, 1.0)
	assert_eq(ability.get_fade_outs().size(), 0, "200 ms: vorbei")


func test_the_fade_out_duration_comes_from_the_visual_config() -> void:
	# 2 Bilder bei 5 fps = 400 ms.
	var visual := WarlockFixture.build_visual_config()
	visual.pillar_fade_out.fps = 5.0
	var ability := _ability(_single_pillar_config(), visual)
	_advance(ability, 0.0)
	_advance(ability, 1000.0)
	_advance(ability, 2499.0)
	_advance(ability, 1.0)

	_advance(ability, 398.0)
	assert_eq(ability.get_fade_outs().size(), 1)

	_advance(ability, 1.0)
	assert_eq(ability.get_fade_outs().size(), 0)


func test_a_pillar_in_its_warning_leaves_no_fade_out() -> void:
	# Auch ein sehr langer Schritt macht aus der Warnung nur die aktive Säule, nie ein Ende.
	var ability := _ability_with_one_pillar()

	_advance(ability, 100000.0)

	assert_eq(ability.get_zones().size(), 1)
	assert_eq(ability.get_zones()[0].state, HazardZone.State.ACTIVE)
	assert_eq(ability.get_fade_outs().size(), 0)


func test_every_ended_pillar_gets_its_own_fade_out_with_a_rising_id() -> void:
	# Zwei Säulen, die zusammen altern, enden im selben Schritt von 100 ms.
	var config := _pillars_config()
	config.zone_count = 2
	var ability := _ability(config)
	_advance(ability, 0.0)
	_advance(ability, 250.0)
	_advance(ability, 750.0)
	_advance(ability, 2400.0)
	_advance(ability, 100.0)

	var fade_outs := ability.get_fade_outs()

	assert_eq(fade_outs.size(), 2)
	assert_eq(fade_outs[0].id, 1)
	assert_eq(fade_outs[1].id, 2)
	assert_ne(fade_outs[0].position, fade_outs[1].position)


func test_the_list_of_fade_outs_is_a_copy() -> void:
	var ability := _ability_with_one_pillar()
	_advance(ability, 1000.0)
	_advance(ability, 2400.0)
	_advance(ability, 100.0)

	ability.get_fade_outs().clear()

	assert_eq(ability.get_fade_outs().size(), 1)


# --- WarlockPillarFadeOut ---


func test_a_fade_out_keeps_its_id_and_position_and_starts_at_zero() -> void:
	var fade_out := WarlockPillarFadeOut.create(5, Vector2(30.0, 40.0))

	assert_eq(fade_out.id, 5)
	assert_eq(fade_out.position, Vector2(30.0, 40.0))
	assert_eq(fade_out.elapsed_ms, 0.0)


func test_a_fade_out_is_finished_when_its_duration_is_reached() -> void:
	var fade_out := WarlockPillarFadeOut.create(1, Vector2.ZERO)

	fade_out.advance(199.0)
	assert_false(fade_out.is_finished(200.0))

	fade_out.advance(1.0)
	assert_true(fade_out.is_finished(200.0))
