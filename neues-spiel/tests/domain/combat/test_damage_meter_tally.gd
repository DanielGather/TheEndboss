extends GutTest

# Das Zählwerk des Damage-Meters (PRD Damage-Meter A3, Etappe 2): Summen je Zeile und Teil
# (effektiver Schaden, Overkill, Treffer, Takte, Krits, höchster Treffer und Krit, Durchschnitt,
# Kills), „Sonstiges“ für Treffer ohne Quelle, Gnadenstoß als eigener Teil, Heilung, Absorb und
# gewählte Karten. Zeiten und DPS in test_damage_meter_tally_dps.gd.

const RUN_MS: float = 60000.0


func _tally() -> DamageMeterTally:
	return DamageMeterTally.create(10000.0, 5000.0, 240)


func _source(owner_id: StringName, part_id: StringName) -> DamageMeterSource:
	return DamageMeterSource.create(owner_id, part_id)


func _fireball(part_id: StringName = DamageMeterSource.PART_DIRECT) -> DamageMeterSource:
	return _source(DamageMeterSource.OWNER_FIREBALL, part_id)


func _only_row(tally: DamageMeterTally) -> DamageMeterRow:
	var rows := tally.get_rows(RUN_MS)
	assert_eq(rows.size(), 1)
	return rows[0]


func test_a_row_sums_hits_ticks_crits_kills_and_overkill() -> void:
	var tally := _tally()

	tally.record_hit(_fireball(), 100.0, 0.0, false, false, false, 1000.0)
	tally.record_hit(_fireball(), 250.0, 0.0, true, false, false, 2000.0)
	tally.record_hit(_fireball(DamageMeterSource.PART_BURN), 20.0, 0.0, false, true, false, 2500.0)
	tally.record_hit(_fireball(), 30.0, 70.0, true, false, true, 3000.0)

	var row := _only_row(tally)
	assert_eq(row.owner_id, DamageMeterSource.OWNER_FIREBALL)
	assert_false(row.is_part())
	assert_almost_eq(row.total_effective, 400.0, 0.0001)
	assert_almost_eq(row.overkill, 70.0, 0.0001)
	assert_eq(row.hit_count, 3)
	assert_eq(row.tick_count, 1)
	assert_eq(row.crit_count, 2)
	assert_eq(row.kill_count, 1)
	assert_almost_eq(row.highest_hit, 250.0, 0.0001)
	assert_almost_eq(row.highest_crit, 250.0, 0.0001)
	assert_almost_eq(row.get_crit_rate(), 2.0 / 3.0, 0.0001, "Takte zählen nicht als Treffer")
	assert_almost_eq(row.get_average(), 100.0, 0.0001, "400 Schaden aus 3 Treffern und 1 Takt")


func test_parts_are_counted_separately_under_their_row() -> void:
	var tally := _tally()

	tally.record_hit(_fireball(), 50.0, 0.0, false, false, false, 1000.0)
	tally.record_hit(
		_fireball(DamageMeterSource.PART_SPLASH), 40.0, 0.0, false, false, false, 1000.0
	)
	tally.record_hit(
		_fireball(DamageMeterSource.PART_SPLASH), 60.0, 0.0, false, false, true, 1500.0
	)

	var parts := tally.get_parts(DamageMeterSource.OWNER_FIREBALL, RUN_MS)
	assert_eq(parts.size(), 2)
	assert_eq(parts[0].part_id, DamageMeterSource.PART_SPLASH, "mehr Schaden zuerst")
	assert_true(parts[0].is_part())
	assert_almost_eq(parts[0].total_effective, 100.0, 0.0001)
	assert_eq(parts[0].kill_count, 1)
	assert_eq(parts[1].part_id, DamageMeterSource.PART_DIRECT)
	assert_almost_eq(_only_row(tally).total_effective, 150.0, 0.0001)


func test_a_mercy_kill_counts_as_its_own_part_of_the_hit() -> void:
	var tally := _tally()
	var hit_source := _source(DamageMeterSource.OWNER_PULSE, DamageMeterSource.PART_DIRECT)

	tally.record_hit(hit_source, 80.0, 0.0, false, false, false, 1000.0)
	tally.record_hit(
		hit_source.with_part(DamageMeterSource.PART_EXECUTE), 15.0, 0.0, false, false, true, 1000.0
	)

	var parts := tally.get_parts(DamageMeterSource.OWNER_PULSE, RUN_MS)
	assert_eq(parts.size(), 2)
	assert_eq(parts[1].part_id, DamageMeterSource.PART_EXECUTE)
	assert_almost_eq(parts[1].total_effective, 15.0, 0.0001)
	assert_eq(parts[1].kill_count, 1)
	assert_eq(_only_row(tally).kill_count, 1)


func test_a_hit_without_source_counts_as_other() -> void:
	var tally := _tally()

	tally.record_hit(null, 50.0, 0.0, false, false, false, 1000.0)

	var row := _only_row(tally)
	assert_eq(row.owner_id, DamageMeterSource.OWNER_OTHER)
	var parts := tally.get_parts(DamageMeterSource.OWNER_OTHER, RUN_MS)
	assert_eq(parts[0].part_id, DamageMeterSource.PART_DIRECT)


func test_a_hit_without_damage_and_kill_is_not_counted() -> void:
	var tally := _tally()

	tally.record_hit(_fireball(), 0.0, 0.0, false, false, false, 1000.0)

	assert_eq(tally.get_rows(RUN_MS).size(), 0)
	assert_eq(tally.get_total_effective(), 0.0)


func test_a_hit_with_only_overkill_counts_as_a_hit() -> void:
	var tally := _tally()

	tally.record_hit(_fireball(), 0.0, 40.0, false, false, false, 1000.0)

	var row := _only_row(tally)
	assert_eq(row.hit_count, 1)
	assert_almost_eq(row.overkill, 40.0, 0.0001)
	assert_eq(row.total_effective, 0.0)


func test_totals_sum_all_rows() -> void:
	var tally := _tally()

	tally.record_hit(_fireball(), 100.0, 10.0, false, false, true, 1000.0)
	tally.record_hit(
		_source(DamageMeterSource.OWNER_FIREWAVE, DamageMeterSource.PART_DIRECT),
		50.0,
		5.0,
		false,
		false,
		true,
		2000.0
	)

	assert_almost_eq(tally.get_total_effective(), 150.0, 0.0001)
	assert_almost_eq(tally.get_total_overkill(), 15.0, 0.0001)
	assert_eq(tally.get_kill_count(), 2)
	assert_almost_eq(tally.get_total_dps(RUN_MS), 150.0 / 60.0, 0.0001)


func test_heals_count_only_healed_life_per_source() -> void:
	var tally := _tally()

	tally.record_heal(PlayerVitals.SOURCE_LIFESTEAL, 12.0)
	tally.record_heal(PlayerVitals.SOURCE_REGEN, 30.0)
	tally.record_heal(PlayerVitals.SOURCE_LIFESTEAL, 8.0)
	tally.record_heal(PlayerVitals.SOURCE_REWARD, 0.0)

	var heals := tally.get_heals()
	assert_eq(heals.size(), 2, "nichts geheilt, nichts gezählt")
	assert_eq(heals[0].source_id, PlayerVitals.SOURCE_REGEN)
	assert_almost_eq(heals[0].amount, 30.0, 0.0001)
	assert_eq(heals[1].source_id, PlayerVitals.SOURCE_LIFESTEAL)
	assert_almost_eq(heals[1].amount, 20.0, 0.0001)


func test_absorbs_count_what_the_barrier_swallowed() -> void:
	var tally := _tally()

	tally.record_absorb(DamageMeterTally.ABSORB_BARRIER, 25.0)
	tally.record_absorb(DamageMeterTally.ABSORB_BARRIER, 5.0)

	var absorbs := tally.get_absorbs()
	assert_eq(absorbs.size(), 1)
	assert_almost_eq(absorbs[0].amount, 30.0, 0.0001)


func test_card_picks_keep_their_order_level_time_and_rarity() -> void:
	var tally := _tally()
	var wave := AbilityUpgradeOption.new()
	wave.id = "unlock_fire_wave"
	wave.label = "Feuerwelle"
	wave.rarity = UpgradeRarity.Rarity.RARE
	var storm := AbilityUpgradeOption.new()
	storm.id = "fusion_firestorm"
	storm.label = "Feuersturm"
	storm.rarity = UpgradeRarity.Rarity.FUSION

	tally.record_card_pick(wave, 1, 30000.0)
	tally.record_card_pick(storm, 1, 400000.0)

	var picks := tally.get_card_picks()
	assert_eq(picks.size(), 2)
	assert_eq(picks[0].option_id, "unlock_fire_wave")
	assert_eq(picks[0].label, "Feuerwelle")
	assert_eq(picks[0].rarity, UpgradeRarity.Rarity.RARE)
	assert_eq(picks[0].level, 1)
	assert_eq(picks[0].run_ms, 30000.0)
	assert_false(picks[0].is_fusion())
	assert_true(picks[1].is_fusion())
	assert_false(picks[1].is_transformation())
