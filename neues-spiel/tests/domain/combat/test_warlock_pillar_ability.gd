extends WarlockPillarTestCase

# Zu `updateBlizzard` und `spawnHazardZone` (warlock.behavior.ts, TheIdle) gibt es in der Referenz
# keinen Test; alle Tests sind neu, die Erwartung von Hand gerechnet. Hier: Takt und Platzieren der
# Säulen; Lebenszyklus in `test_warlock_pillar_zones.gd`, Treffer in `test_warlock_pillar_hits.gd`.
# Zahlen und Arena: siehe `WarlockPillarTestCase` (höchstens 3 Säulen, Abstand 0,25 s, Rand 60).

# --- Takt ---


func test_a_new_ability_has_no_pillars() -> void:
	var ability := _ability()

	assert_eq(ability.get_zones().size(), 0)
	assert_eq(ability.get_fade_outs().size(), 0)


func test_the_first_pillar_comes_right_away() -> void:
	# Der Takt beginnt bei 0: Schon der erste Schritt stellt die erste Säule (der Auftritt von Phase
	# 3).
	var ability := _ability()

	_advance(ability, 16.0)

	assert_eq(ability.get_zones().size(), 1)


func test_the_next_pillar_comes_after_the_interval() -> void:
	# Der Takt startet beim Stellen neu (die 16 ms des ersten Schritts zählen nicht mit).
	var ability := _ability()
	_advance(ability, 16.0)

	_advance(ability, 249.0)
	assert_eq(ability.get_zones().size(), 1, "kurz vor Ablauf noch keine neue Säule")

	_advance(ability, 1.0)
	assert_eq(ability.get_zones().size(), 2)


func test_the_divisor_shortens_the_interval_after_a_pillar() -> void:
	# Wut: Teiler 2, aus 250 ms werden 125 ms.
	var ability := _ability()
	_advance(ability, 16.0, null, 2.0)

	_advance(ability, 124.0, null, 2.0)
	assert_eq(ability.get_zones().size(), 1)

	_advance(ability, 1.0, null, 2.0)
	assert_eq(ability.get_zones().size(), 2)


func test_the_interval_comes_from_the_config() -> void:
	var config := _pillars_config()
	config.spawn_interval_s = 1.0
	var ability := _ability(config)
	_advance(ability, 16.0)

	_advance(ability, 999.0)
	assert_eq(ability.get_zones().size(), 1)

	_advance(ability, 1.0)
	assert_eq(ability.get_zones().size(), 2)


func test_a_pillar_never_triggers_a_cast() -> void:
	# Der Warlock zaubert beim Eintritt in Phase 3 einmal; die einzelnen Säulen lösen es nicht aus.
	var ability := _ability()

	for step in 5:
		assert_false(_advance(ability, 250.0).did_cast, "Schritt %d" % step)


func test_no_more_than_the_pillar_count_stand_at_once() -> void:
	var ability := _ability()

	for step in 10:
		_advance(ability, 250.0)

	assert_eq(ability.get_zones().size(), 3)


func test_the_pillar_count_comes_from_the_config() -> void:
	var config := _pillars_config()
	config.zone_count = 5
	var ability := _ability(config)

	for step in 10:
		_advance(ability, 250.0)

	assert_eq(ability.get_zones().size(), 5)


func test_a_free_slot_is_filled_in_the_next_step_without_waiting() -> void:
	# Höchstens 2 Säulen, Abstand 250 ms. Solange beide stehen, läuft der Takt unter 0 weiter (er
	# wird bei voller Obergrenze nicht zurückgesetzt): Sobald eine Platz macht, kommt die nächste im
	# nächsten Schritt sofort, ohne 250 ms zu warten. Schritt 0 ms: Säule 1. Schritt 250 ms: Säule 2
	# (beide altern 250 ms, Warnung noch 750). Schritt 750 ms: beide werden aktiv (der Takt ist
	# unter 0, aber die Obergrenze ist erreicht). Schritt 2500 ms: beide enden. Schritt 1 ms: sofort
	# eine neue Säule.
	var config := _pillars_config()
	config.zone_count = 2
	var ability := _ability(config)
	_advance(ability, 0.0)
	_advance(ability, 250.0)
	_advance(ability, 750.0)
	assert_eq(ability.get_zones().size(), 2)
	_advance(ability, 2500.0)
	assert_eq(ability.get_zones().size(), 0, "beide Säulen sind am Ende")

	_advance(ability, 1.0)

	assert_eq(ability.get_zones().size(), 1, "sofort eine neue, ohne neue Wartezeit")
	assert_eq(ability.get_zones()[0].id, 3)


func test_the_ids_of_the_pillars_rise() -> void:
	var ability := _ability()

	_advance(ability, 0.0)
	_advance(ability, 250.0)
	_advance(ability, 250.0)

	var zones := ability.get_zones()
	assert_eq(zones[0].id, 1)
	assert_eq(zones[1].id, 2)
	assert_eq(zones[2].id, 3)


func test_the_list_of_pillars_is_a_copy() -> void:
	var ability := _ability()
	_advance(ability, 16.0)

	ability.get_zones().clear()

	assert_eq(ability.get_zones().size(), 1)


# --- Platzieren ---


func test_a_pillar_is_placed_with_the_first_roll_for_x_and_the_second_for_y() -> void:
	# Rand 60: x = 60 + 0,3295590877533 * 880 = 350,012, y = 60 + 0,27659484744072 * 680 = 248,0845.
	var ability := _ability()

	_advance(ability, 0.0)

	var zone := ability.get_zones()[0]
	assert_almost_eq(zone.position.x, 350.012, 0.01)
	assert_almost_eq(zone.position.y, 248.0845, 0.01)


func test_a_pillar_uses_exactly_two_random_numbers() -> void:
	var twin := BossMoverFixture.seeded(1)
	twin.randf()
	twin.randf()
	var ability := _ability()

	_advance(ability, 0.0)

	assert_eq(rng.randf(), twin.randf())


func test_a_step_without_a_new_pillar_uses_no_random_number() -> void:
	var ability := _ability()
	_advance(ability, 16.0)
	var twin := BossMoverFixture.seeded(1)
	twin.randf()
	twin.randf()

	_advance(ability, 100.0)

	assert_eq(rng.randf(), twin.randf())


func test_a_full_set_of_pillars_uses_no_random_number() -> void:
	# Ist die Obergrenze erreicht, wird auch beim abgelaufenen Takt nichts gewürfelt.
	var ability := _ability()
	for step in 3:
		_advance(ability, 250.0)
	var twin := BossMoverFixture.seeded(1)
	for roll in 6:
		twin.randf()

	_advance(ability, 250.0)

	assert_eq(rng.randf(), twin.randf())


func test_every_pillar_lies_inside_the_margin() -> void:
	# Rand 60 in einer Arena von 1000 x 800: x von 60 bis 940, y von 60 bis 740. 200 Säulen mit
	# einer Obergrenze von 3, die zwischendurch enden.
	var config := _pillars_config()
	config.zone_count = 1
	config.spawn_interval_s = 0.001
	config.warning_duration_s = 0.001
	config.active_duration_s = 0.001
	var ability := _ability(config)
	var seen := 0

	for step in 400:
		_advance(ability, 5.0)
		for zone in ability.get_zones():
			seen += 1
			assert_between(zone.position.x, 60.0, 940.0)
			assert_between(zone.position.y, 60.0, 740.0)

	assert_gt(seen, 100)


func test_the_margin_comes_from_the_radius_and_the_extra_margin_of_the_config() -> void:
	# Zonen-Radius 150 + Zusatz 50 = 200: x von 200 bis 800, y von 200 bis 600.
	var config := _pillars_config()
	config.zone_radius = 150.0
	config.spawn_margin_px = 50.0
	config.spawn_interval_s = 0.001
	config.warning_duration_s = 0.001
	config.active_duration_s = 0.001
	config.zone_count = 1
	var ability := _ability(config)

	for step in 200:
		_advance(ability, 5.0)
		for zone in ability.get_zones():
			assert_between(zone.position.x, 200.0, 800.0)
			assert_between(zone.position.y, 200.0, 600.0)


func test_a_pillar_has_the_radius_and_times_of_the_config() -> void:
	var ability := _ability()

	_advance(ability, 0.0)

	var zone := ability.get_zones()[0]
	assert_eq(zone.radius, 50.0)
	assert_eq(zone.remaining_ms, 1000.0)
	assert_eq(zone.active_duration_ms, 2500.0)
	assert_eq(zone.state, HazardZone.State.WARNING)
