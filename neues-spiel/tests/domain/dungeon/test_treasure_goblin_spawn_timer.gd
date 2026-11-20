extends GutTest

# PRD_Beute_Fortschrittskette 7.1 und 16 ("Prüfzeitpunkte 60 s, dann alle 30 s, nicht in den letzten
# 20 s; höchstens 1 pro Lauf; garantierter erster Goblin im 2. Lauf; Pity nach 6 Läufen"). Chance 1
# oder 0 macht die Würfe eindeutig; ein Zwillings-Generator zählt sie.

const END: float = 300.0

var _config: TreasureGoblinConfig


func before_each() -> void:
	_config = TreasureGoblinConfig.new()
	_config.goblin = TreasureGoblinDef.new()


func _timer(chance: float, is_guaranteed: bool = false) -> TreasureGoblinSpawnTimer:
	_config.spawn_chance = chance
	return TreasureGoblinSpawnTimer.create(_config, is_guaranteed)


func _rolls_used(timer: TreasureGoblinSpawnTimer, times: Array[float], is_endless: bool) -> int:
	var rng := LootFixture.seeded(7)
	for time in times:
		timer.advance(time, END, is_endless, false, rng)
	var twin := LootFixture.seeded(7)
	var next := rng.randf()
	for used in 20:
		if twin.randf() == next:
			return used
	return -1


func test_the_first_check_is_at_60_s_then_every_30_s() -> void:
	assert_eq(_rolls_used(_timer(0.0), [59.0] as Array[float], false), 0, "vor 60 s keine Prüfung")
	assert_eq(_rolls_used(_timer(0.0), [60.0, 70.0, 89.0] as Array[float], false), 1)
	assert_eq(_rolls_used(_timer(0.0), [60.0, 90.0, 120.0] as Array[float], false), 3)


func test_a_chance_of_1_spawns_at_the_first_check_and_0_never() -> void:
	var rng := LootFixture.seeded(1)
	assert_true(_timer(1.0).advance(60.0, END, false, false, rng))
	var never := _timer(0.0)
	for time in range(60, 300, 30):
		assert_false(never.advance(float(time), END, false, false, rng))


func test_no_check_in_the_last_20_seconds_of_a_normal_run() -> void:
	_config.first_check_s = 281.0
	assert_false(_timer(1.0).advance(281.0, END, false, false, LootFixture.seeded(1)))
	assert_true(_timer(1.0).advance(281.0, END, true, false, LootFixture.seeded(1)), "endlos")


func test_at_most_one_per_run_and_one_per_started_window_when_endless() -> void:
	var rng := LootFixture.seeded(2)
	var normal := _timer(1.0)
	assert_true(normal.advance(60.0, END, false, false, rng))
	assert_false(normal.advance(90.0, END, false, false, rng))
	var endless := _timer(1.0)
	assert_true(endless.advance(60.0, END, true, false, rng))
	assert_false(endless.advance(90.0, END, true, false, rng), "noch im ersten Fenster")
	assert_true(endless.advance(300.0, END, true, false, rng), "das zweite Fenster")
	assert_eq(endless.get_spawned_count(), 2)


func test_a_blocked_check_waits_until_the_block_is_over() -> void:
	var rng := LootFixture.seeded(3)
	var timer := _timer(1.0)

	assert_false(timer.advance(60.0, END, false, true, rng), "Boss oder Horde")
	assert_true(timer.advance(61.0, END, false, false, rng))


func test_a_guaranteed_goblin_comes_at_the_first_check() -> void:
	assert_true(_timer(0.0, true).advance(60.0, END, false, false, LootFixture.seeded(4)))


func test_the_guarantee_comes_from_the_pity_or_the_first_goblin_run() -> void:
	var pity := PityState.create(LootFixture.rules([LootFixture.rule("schatz_goblin_spawn", 6)]))
	var guaranteed := TreasureGoblinSpawnTimer.is_guaranteed_for
	assert_true(guaranteed.call(_config, 1, pity, 0, 1), "2. Lauf, noch nie einer")
	assert_false(guaranteed.call(_config, 1, pity, 0, 0), "1. Lauf")
	assert_false(guaranteed.call(_config, 1, pity, 1, 5), "schon einer gesehen")
	for miss in 6:
		pity.record_attempt("schatz_goblin_spawn", false)
	assert_true(guaranteed.call(_config, 1, pity, 1, 5), "nach 6 Läufen ohne Goblin")
	_config.min_tier = 3
	assert_false(guaranteed.call(_config, 2, pity, 1, 5), "unter min_tier nie")
	_config.min_tier = 1
	_config.enabled = false
	assert_false(guaranteed.call(_config, 1, pity, 1, 5), "abgeschaltet")
