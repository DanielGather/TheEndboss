extends GutTest

# Neu (PRD Talentbäume der Zauber 8, Etappe 7): Am Laufende erscheint der Hinweis auf einen neuen
# Rang je Zauber, nicht nur für den Start-Zauber. Bäume aus `MasteryFixture` (Rang 1 ab 200 Kills,
# Rang 2 ab 1000).


func _pool() -> MasteryPoolConfig:
	var pool := MasteryPoolConfig.new()
	var fireball := MasteryFixture.build_tree()
	fireball.display_name = "Feuerball"
	var chain := MasteryFixture.build_tree_for(&"chain_lightning", "k_")
	chain.display_name = "Kettenblitz"
	var pulse := MasteryFixture.build_tree_for(&"pulse", "p_")
	pulse.display_name = "Pulsschlag"
	pool.trees = [fireball, chain, pulse] as Array[AbilityMasteryTreeDef]
	return pool


func _mastery(kills: Dictionary[StringName, int]) -> Dictionary[StringName, AbilityMasteryProgress]:
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {}
	for ability_id in kills:
		mastery[ability_id] = AbilityMasteryProgress.create(ability_id, kills[ability_id])
	return mastery


func test_the_kills_of_every_tree_are_read_from_the_save_with_zero_for_missing() -> void:
	var kills := MasteryRunReport.kills_by_tree(_pool(), _mastery({&"chain_lightning": 150}))

	assert_eq(kills, {&"fireball": 0, &"chain_lightning": 150, &"pulse": 0})


func test_other_spells_with_kills_in_the_run_get_their_own_report() -> void:
	var before: Dictionary[StringName, int] = {
		&"fireball": 0, &"chain_lightning": 150, &"pulse": 900
	}
	var after: Dictionary[StringName, int] = {
		&"fireball": 40, &"chain_lightning": 210, &"pulse": 900
	}

	var reports := MasteryRunReport.list_others(_pool(), before, after, &"fireball")

	assert_eq(reports.size(), 1, "Pulsschlag ohne Kills im Lauf und der Start-Zauber fehlen")
	assert_eq(reports[0].ability_name, "Kettenblitz")
	assert_eq(reports[0].kills_gained, 60)
	assert_eq(reports[0].new_rank, 1)


func test_without_kills_of_other_spells_there_are_no_other_reports() -> void:
	var before: Dictionary[StringName, int] = {&"fireball": 0, &"chain_lightning": 0, &"pulse": 0}
	var after: Dictionary[StringName, int] = {&"fireball": 500, &"chain_lightning": 0, &"pulse": 0}

	assert_true(MasteryRunReport.list_others(_pool(), before, after, &"fireball").is_empty())


func test_combat_reports_carry_the_reports_of_other_spells() -> void:
	var before: Dictionary[StringName, int] = {&"fireball": 0, &"chain_lightning": 0, &"pulse": 0}
	var after: Dictionary[StringName, int] = {&"fireball": 0, &"chain_lightning": 0, &"pulse": 1000}
	var others := MasteryRunReport.list_others(_pool(), before, after, &"fireball")

	var reports := CombatRunReports.create(null, null, "", "", others)

	assert_eq(reports.other_masteries.size(), 1)
	assert_eq(reports.other_masteries[0].new_rank, 2)
