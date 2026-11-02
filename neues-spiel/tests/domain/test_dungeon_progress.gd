extends GutTest

# Neu (PRD_Dungeon_Skalierung 13 und Akzeptanzkriterien 23 und 24): die Regeln um den Fortschritt in
# den Dungeons: Freischaltung der Stufen (`SEQUENTIAL`, `ALL`, `start_unlocked_tier`,
# `unlock_ahead`), Freischaltung der Dungeons und die Wirkung eines Laufergebnisses.

var _config: DungeonConfig
var _dungeon: DungeonDef
var _progress: Dictionary[String, DungeonProgressEntry]


func before_each() -> void:
	_config = DungeonConfigFixture.build_config()
	_dungeon = DungeonConfigFixture.build_dungeon("crypt")
	_progress = {}


func _cleared(tier: int) -> Dictionary[String, DungeonProgressEntry]:
	return {"crypt": DungeonProgressEntry.create(tier, tier)}


func test_a_dungeon_without_an_entry_has_no_progress_and_the_lowest_tier_selected() -> void:
	_dungeon.min_tier = 2

	var entry := DungeonProgress.get_entry(_progress, _dungeon)

	assert_eq(entry.highest_cleared_tier, 0)
	assert_eq(entry.last_selected_tier, 2)


func test_without_progress_only_the_start_tier_is_unlocked_plus_one_ahead() -> void:
	# Standard: start_unlocked_tier 1, unlock_ahead 1 — die Stufe 1 ist frei, Stufe 2 noch nicht.
	_config.unlock_ahead = 0
	assert_true(DungeonProgress.is_tier_unlocked(_progress, _dungeon, _config, 1))
	assert_false(DungeonProgress.is_tier_unlocked(_progress, _dungeon, _config, 2))


func test_a_cleared_tier_unlocks_the_next_ones_by_unlock_ahead() -> void:
	_config.unlock_ahead = 1
	var progress := _cleared(3)

	assert_true(DungeonProgress.is_tier_unlocked(progress, _dungeon, _config, 4))
	assert_false(DungeonProgress.is_tier_unlocked(progress, _dungeon, _config, 5))
	_config.unlock_ahead = 3
	assert_true(DungeonProgress.is_tier_unlocked(progress, _dungeon, _config, 6))
	assert_false(DungeonProgress.is_tier_unlocked(progress, _dungeon, _config, 7))


func test_start_unlocked_tier_is_free_without_any_progress() -> void:
	_config.start_unlocked_tier = 4
	_config.unlock_ahead = 0

	assert_true(DungeonProgress.is_tier_unlocked(_progress, _dungeon, _config, 4))
	assert_false(DungeonProgress.is_tier_unlocked(_progress, _dungeon, _config, 5))


func test_all_mode_unlocks_every_tier_of_the_dungeon() -> void:
	_config.tier_unlock_mode = DungeonConfig.TierUnlockMode.ALL

	assert_true(DungeonProgress.is_tier_unlocked(_progress, _dungeon, _config, 500))
	_dungeon.max_tier = 10
	assert_true(DungeonProgress.is_tier_unlocked(_progress, _dungeon, _config, 10))
	assert_false(DungeonProgress.is_tier_unlocked(_progress, _dungeon, _config, 11))


func test_a_tier_outside_the_dungeon_is_never_unlocked() -> void:
	_dungeon.min_tier = 3
	_dungeon.max_tier = 5
	_config.start_unlocked_tier = 3
	var progress := _cleared(5)

	assert_false(DungeonProgress.is_tier_unlocked(progress, _dungeon, _config, 2), "unter min_tier")
	assert_false(DungeonProgress.is_tier_unlocked(progress, _dungeon, _config, 6), "über max_tier")
	assert_true(DungeonProgress.is_tier_unlocked(progress, _dungeon, _config, 5))


func test_a_dungeon_without_a_requirement_is_unlocked() -> void:
	assert_true(DungeonProgress.is_dungeon_unlocked(_progress, _dungeon))


func test_a_requirement_needs_the_tier_cleared_in_the_other_dungeon() -> void:
	var tower := DungeonConfigFixture.build_dungeon("tower")
	tower.unlock_requirement = DungeonUnlockRequirement.new()
	tower.unlock_requirement.dungeon_id = "crypt"
	tower.unlock_requirement.tier = 5

	assert_false(DungeonProgress.is_dungeon_unlocked(_progress, tower), "kein Fortschritt")
	assert_false(DungeonProgress.is_dungeon_unlocked(_cleared(4), tower))
	assert_true(DungeonProgress.is_dungeon_unlocked(_cleared(5), tower))
	assert_true(DungeonProgress.is_dungeon_unlocked(_cleared(9), tower))


func test_a_cleared_run_raises_the_highest_cleared_tier_and_selects_the_tier() -> void:
	var updated := DungeonProgress.apply_run_result(_progress, _dungeon, 1, true)

	assert_eq(updated["crypt"].highest_cleared_tier, 1)
	assert_eq(updated["crypt"].last_selected_tier, 1)


func test_clearing_a_lower_tier_never_lowers_the_highest() -> void:
	var updated := DungeonProgress.apply_run_result(_cleared(7), _dungeon, 2, true)

	assert_eq(updated["crypt"].highest_cleared_tier, 7)
	assert_eq(updated["crypt"].last_selected_tier, 2)


func test_a_failed_run_keeps_the_highest_but_remembers_the_selected_tier() -> void:
	var updated := DungeonProgress.apply_run_result(_cleared(3), _dungeon, 4, false)

	assert_eq(updated["crypt"].highest_cleared_tier, 3)
	assert_eq(updated["crypt"].last_selected_tier, 4)


func test_applying_a_result_leaves_the_given_progress_and_other_dungeons_alone() -> void:
	var progress := _cleared(3)
	progress["tower"] = DungeonProgressEntry.create(1, 2)

	var updated := DungeonProgress.apply_run_result(progress, _dungeon, 4, true)

	assert_eq(progress["crypt"].highest_cleared_tier, 3, "das Übergebene bleibt")
	assert_eq(updated["tower"].highest_cleared_tier, 1)
	assert_eq(updated["tower"].last_selected_tier, 2)
	assert_ne(updated, progress)


func test_the_config_checks_its_unlock_values() -> void:
	_config.start_unlocked_tier = 0
	_config.unlock_ahead = -1
	var problems := " ".join(_config.validate())

	assert_string_contains(problems, "start_unlocked_tier")
	assert_string_contains(problems, "unlock_ahead")


func test_a_requirement_is_checked() -> void:
	var requirement := DungeonUnlockRequirement.new()
	assert_string_contains(" ".join(requirement.validate()), "dungeon_id fehlt")
	requirement.dungeon_id = "crypt"
	requirement.tier = 0
	assert_string_contains(" ".join(requirement.validate()), "tier")

	var dungeon := DungeonConfigFixture.build_dungeon("crypt")
	dungeon.unlock_requirement = DungeonUnlockRequirement.new()
	dungeon.unlock_requirement.dungeon_id = "crypt"
	assert_string_contains(" ".join(dungeon.validate()), "nicht selbst freischalten")


func test_the_content_checks_that_the_required_dungeon_and_tier_exist() -> void:
	var content := DungeonContentFixture.build_content()
	var tower := DungeonConfigFixture.build_dungeon("tower")
	tower.unlock_requirement = DungeonUnlockRequirement.new()
	tower.unlock_requirement.dungeon_id = "nowhere"
	content.dungeons.append(tower)
	assert_string_contains(" ".join(content.validate()), 'Dungeon "nowhere" ist unbekannt')

	tower.unlock_requirement.dungeon_id = "test_dungeon"
	content.dungeons[0].max_tier = 3
	tower.unlock_requirement.tier = 5
	assert_string_contains(" ".join(content.validate()), "hat keine Stufe 5")

	tower.unlock_requirement.tier = 3
	assert_eq(content.validate(), [] as Array[String])
