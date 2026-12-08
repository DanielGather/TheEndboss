extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 10.5, Etappe A7): Die Zähler der Meilensteine addieren
# sich Lauf für Lauf; ein gebuchter Dungeon-Lauf zählt sie in die Account-Stats.


func test_a_run_adds_its_counters() -> void:
	var totals := MilestoneStats.create(1, 2, 3, {"a": 1}, {"fireball": 1}, {})
	var run := MilestoneStats.create(4, 0, 10, {"a": 1, "b": 1}, {"chain_lightning": 1}, {"c": 1})

	var summed := totals.added(run)

	assert_eq([summed.shocked_kills, summed.frozen_kills, summed.crit_hits], [5, 2, 13])
	assert_eq(summed.waypoint_picks, {"a": 2, "b": 1} as Dictionary[String, int])
	assert_eq(summed.count_start_spells(), 2)
	assert_eq(summed.maxed_option_runs, {"c": 1} as Dictionary[String, int])
	assert_eq(totals.waypoint_picks, {"a": 1} as Dictionary[String, int], "unverändert")


func test_a_booked_dungeon_run_counts_its_milestones() -> void:
	var run := MilestoneStats.create(2, 0, 5, {}, {"fireball": 1}, {})

	var stats := AccountStats.add_dungeon_run(
		AccountStats.create_empty(), TreasureGoblinStats.create(), run
	)

	assert_eq(stats.dungeon_run_count, 1)
	assert_eq(stats.milestones.shocked_kills, 2)
	assert_eq(stats.milestones.start_spell_runs, {"fireball": 1} as Dictionary[String, int])


func test_other_counters_keep_the_milestones() -> void:
	var run := MilestoneStats.create(2, 0, 5, {}, {}, {})
	var stats := AccountStats.add_dungeon_run(
		AccountStats.create_empty(), TreasureGoblinStats.create(), run
	)

	var crafted := AccountStats.add_crafted_equipment(stats)

	assert_eq(crafted.milestones.crit_hits, 5)
