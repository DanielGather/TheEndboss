extends GutTest

# Zeiten und DPS des Damage-Meters (PRD Damage-Meter A3, E2, Etappe 2): DPS seit Erhalt mit
# Aktivierung in Minute 8, Anlaufzeit, Verschmelzung beendet die aktive Zeit, Treffer danach,
# doppeltes Aktivieren, Zeilen ohne Aktivierung, Laufzeit 0 und die Sortierung nach DPS.

const MIN_ACTIVE_MS: float = 10000.0


func _tally() -> DamageMeterTally:
	return DamageMeterTally.create(MIN_ACTIVE_MS, 5000.0, 240)


func _hit(tally: DamageMeterTally, owner_id: StringName, amount: float, run_ms: float) -> void:
	tally.record_hit(
		DamageMeterSource.create(owner_id, DamageMeterSource.PART_DIRECT),
		amount,
		0.0,
		false,
		false,
		false,
		run_ms
	)


func _row(tally: DamageMeterTally, owner_id: StringName, run_ms: float) -> DamageMeterRow:
	for row in tally.get_rows(run_ms):
		if row.owner_id == owner_id:
			return row
	return null


func test_a_card_taken_in_minute_eight_counts_its_dps_since_then() -> void:
	var tally := _tally()
	tally.activate(DamageMeterSource.OWNER_FIREWAVE, 480000.0)

	for second in 3:
		_hit(tally, DamageMeterSource.OWNER_FIREWAVE, 1000.0, 490000.0 + second * 1000.0)

	var row := _row(tally, DamageMeterSource.OWNER_FIREWAVE, 540000.0)
	assert_almost_eq(row.active_ms, 60000.0, 0.0001)
	assert_almost_eq(row.dps_since_gain, 3000.0 / 60.0, 0.0001)
	assert_almost_eq(row.dps_over_run, 3000.0 / 540.0, 0.0001)


func test_a_freshly_taken_card_counts_at_least_the_warm_up_time() -> void:
	var tally := _tally()
	tally.activate(DamageMeterSource.OWNER_FIREWAVE, 100000.0)

	_hit(tally, DamageMeterSource.OWNER_FIREWAVE, 500.0, 101000.0)

	var row := _row(tally, DamageMeterSource.OWNER_FIREWAVE, 102000.0)
	assert_almost_eq(row.active_ms, 2000.0, 0.0001)
	assert_almost_eq(row.dps_since_gain, 500.0 / 10.0, 0.0001, "10 s Anlaufzeit statt 2 s")


func test_a_fusion_ends_the_active_time_and_keeps_the_damage() -> void:
	var tally := _tally()
	tally.activate(DamageMeterSource.OWNER_FLAME_CLOAK, 60000.0)
	_hit(tally, DamageMeterSource.OWNER_FLAME_CLOAK, 3000.0, 90000.0)

	tally.deactivate(DamageMeterSource.OWNER_FLAME_CLOAK, 120000.0)
	tally.activate(DamageMeterSource.OWNER_FIRESTORM, 120000.0)

	var cloak := _row(tally, DamageMeterSource.OWNER_FLAME_CLOAK, 600000.0)
	assert_almost_eq(cloak.active_ms, 60000.0, 0.0001)
	assert_almost_eq(cloak.dps_since_gain, 50.0, 0.0001)
	assert_almost_eq(
		tally.get_active_ms(DamageMeterSource.OWNER_FIRESTORM, 600000.0), 480000.0, 0.0001
	)


func test_hits_after_the_end_still_count_but_the_time_stands_still() -> void:
	var tally := _tally()
	tally.activate(DamageMeterSource.OWNER_METEOR_SHOWER, 0.0)
	tally.deactivate(DamageMeterSource.OWNER_METEOR_SHOWER, 20000.0)

	_hit(tally, DamageMeterSource.OWNER_METEOR_SHOWER, 400.0, 25000.0)

	var row := _row(tally, DamageMeterSource.OWNER_METEOR_SHOWER, 60000.0)
	assert_almost_eq(row.total_effective, 400.0, 0.0001, "liegende Lava brennt nach")
	assert_almost_eq(row.active_ms, 20000.0, 0.0001)


func test_activating_twice_keeps_the_first_start() -> void:
	var tally := _tally()
	tally.activate(DamageMeterSource.OWNER_FIREBALL, 0.0)

	tally.activate(DamageMeterSource.OWNER_FIREBALL, 30000.0)

	assert_almost_eq(
		tally.get_active_ms(DamageMeterSource.OWNER_FIREBALL, 60000.0), 60000.0, 0.0001
	)


func test_a_row_taken_again_adds_its_new_time() -> void:
	var tally := _tally()
	tally.activate(DamageMeterSource.OWNER_FIREWAVE, 0.0)
	tally.deactivate(DamageMeterSource.OWNER_FIREWAVE, 10000.0)

	tally.activate(DamageMeterSource.OWNER_FIREWAVE, 50000.0)

	assert_almost_eq(
		tally.get_active_ms(DamageMeterSource.OWNER_FIREWAVE, 60000.0), 20000.0, 0.0001
	)


func test_a_row_never_activated_counts_from_the_start_of_the_run() -> void:
	var tally := _tally()

	_hit(tally, DamageMeterSource.OWNER_VULCAN_HEART, 600.0, 50000.0)

	var row := _row(tally, DamageMeterSource.OWNER_VULCAN_HEART, 60000.0)
	assert_almost_eq(row.active_ms, 60000.0, 0.0001)
	assert_almost_eq(row.dps_since_gain, 10.0, 0.0001)


func test_at_run_time_zero_the_dps_uses_the_warm_up_time() -> void:
	var tally := _tally()
	tally.activate(DamageMeterSource.OWNER_FIREBALL, 0.0)

	_hit(tally, DamageMeterSource.OWNER_FIREBALL, 100.0, 0.0)

	var row := _row(tally, DamageMeterSource.OWNER_FIREBALL, 0.0)
	assert_almost_eq(row.dps_since_gain, 10.0, 0.0001)
	assert_almost_eq(row.dps_over_run, 10.0, 0.0001)


func test_without_warm_up_time_and_run_time_the_dps_is_zero() -> void:
	var tally := DamageMeterTally.create(0.0, 5000.0, 240)

	_hit(tally, DamageMeterSource.OWNER_FIREBALL, 100.0, 0.0)

	assert_eq(_row(tally, DamageMeterSource.OWNER_FIREBALL, 0.0).dps_since_gain, 0.0)


func test_rows_are_sorted_by_dps_since_gain() -> void:
	var tally := _tally()
	tally.activate(DamageMeterSource.OWNER_FIREBALL, 0.0)
	tally.activate(DamageMeterSource.OWNER_FIREWAVE, 480000.0)
	_hit(tally, DamageMeterSource.OWNER_FIREBALL, 30000.0, 300000.0)
	_hit(tally, DamageMeterSource.OWNER_FIREWAVE, 6000.0, 500000.0)

	var rows := tally.get_rows(540000.0)

	assert_eq(rows[0].owner_id, DamageMeterSource.OWNER_FIREWAVE, "100 DPS seit Erhalt")
	assert_eq(rows[1].owner_id, DamageMeterSource.OWNER_FIREBALL, "55,6 DPS, aber mehr Schaden")


func test_equal_rows_are_ordered_by_damage_then_by_id() -> void:
	var tally := _tally()
	_hit(tally, DamageMeterSource.OWNER_PULSE, 100.0, 1000.0)
	_hit(tally, DamageMeterSource.OWNER_FIREWAVE, 100.0, 1000.0)
	_hit(tally, DamageMeterSource.OWNER_ASH_CROWN, 100.0, 1000.0)

	var rows := tally.get_rows(60000.0)

	assert_eq(rows[0].owner_id, DamageMeterSource.OWNER_ASH_CROWN)
	assert_eq(rows[1].owner_id, DamageMeterSource.OWNER_FIREWAVE)
	assert_eq(rows[2].owner_id, DamageMeterSource.OWNER_PULSE)


func test_an_activated_row_without_damage_is_not_listed() -> void:
	var tally := _tally()

	tally.activate(DamageMeterSource.OWNER_FIREBALL, 0.0)

	assert_eq(tally.get_rows(60000.0).size(), 0)
