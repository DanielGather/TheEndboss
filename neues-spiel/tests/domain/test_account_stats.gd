extends GutTest

# Portiert aus accountStats.test.ts (TheIdle), 5 von 11 Tests: "createEmptyAccountStats" (1) und
# "addCombatRunTotals" (4). Die 6 Tests von "findAccountStatsPatchViolation" entfallen mit der
# Server-Plausibilitätsprüfung (Beschluss 7), siehe docs/migration/NOTES.md.
#
# Unterschied zur Referenz: Die Zähler sind eine typisierte Klasse (`AccountStats`), der Beitrag
# eines Laufs ebenfalls (`CombatRunTotals`), keine Records.


func _stats(crafted_count: int, damage_dealt: float, kill_count: int) -> AccountStats:
	return AccountStats.create(crafted_count, damage_dealt, kill_count, 0, 0, 0)


# createEmptyAccountStats


func test_it_starts_every_counter_at_zero() -> void:
	var stats := AccountStats.create_empty()

	assert_eq(stats.equipment_crafted_count, 0)
	assert_eq(stats.total_damage_dealt, 0.0)
	assert_eq(stats.dungeon_kill_count, 0)


# addCombatRunTotals


func test_it_adds_a_runs_damage_and_dungeon_kills_to_the_all_time_counters() -> void:
	var before := _stats(4, 1000.0, 30)

	var after := AccountStats.add_combat_run_totals(before, CombatRunTotals.create(250.5, 12))

	assert_eq(after.total_damage_dealt, 1250.5)
	assert_eq(after.dungeon_kill_count, 42)


func test_it_leaves_the_equipment_counter_untouched() -> void:
	var after := AccountStats.add_combat_run_totals(
		_stats(4, 0.0, 0), CombatRunTotals.create(10.0, 1)
	)

	assert_eq(after.equipment_crafted_count, 4)


func test_it_counts_a_boss_fights_damage_without_adding_dungeon_kills() -> void:
	var after := AccountStats.add_combat_run_totals(
		AccountStats.create_empty(), CombatRunTotals.create(600.0, 0)
	)

	assert_eq(after.equipment_crafted_count, 0)
	assert_eq(after.total_damage_dealt, 600.0)
	assert_eq(after.dungeon_kill_count, 0)


func test_it_does_not_modify_the_input_stats() -> void:
	var before := AccountStats.create_empty()

	AccountStats.add_combat_run_totals(before, CombatRunTotals.create(10.0, 1))

	assert_eq(before.equipment_crafted_count, 0)
	assert_eq(before.total_damage_dealt, 0.0)
	assert_eq(before.dungeon_kill_count, 0)


# Zusätze: Fälle ohne TS-Vorlage


func test_counting_a_crafted_item_raises_only_the_equipment_counter() -> void:
	var before := _stats(4, 1000.0, 30)

	var after := AccountStats.add_crafted_equipment(before)

	assert_eq(after.equipment_crafted_count, 5)
	assert_eq(after.total_damage_dealt, 1000.0)
	assert_eq(after.dungeon_kill_count, 30)
	assert_eq(before.equipment_crafted_count, 4)


func test_a_run_that_did_nothing_changes_no_counter() -> void:
	var before := _stats(4, 1000.0, 30)

	var after := AccountStats.add_combat_run_totals(before, CombatRunTotals.create(0.0, 0))

	assert_eq(after.equipment_crafted_count, 4)
	assert_eq(after.total_damage_dealt, 1000.0)
	assert_eq(after.dungeon_kill_count, 30)


func test_a_combat_run_names_its_damage_and_kills() -> void:
	var run_totals := CombatRunTotals.create(250.5, 12)

	assert_eq(run_totals.damage_dealt, 250.5)
	assert_eq(run_totals.dungeon_kills, 12)
