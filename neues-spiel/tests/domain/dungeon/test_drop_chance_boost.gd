extends GutTest

# Neu (Wunsch von Daniel vom 21.11.2026): Die Drop-Chancen der Gegner steigen nicht mehr um 10
# Prozentpunkte je Stufe ohne Grenze. Jede Chance steigt von Stufe 1 an gleichmäßig auf höchstens
# 40 % und erreicht sie auf Stufe 10; danach bleibt sie. Chancen über 40 % bleiben, wie sie sind.

var _dungeon: DungeonDef


func before_each() -> void:
	_dungeon = DungeonDef.new()
	_dungeon.drop_chance_max_percent = 40.0
	_dungeon.drop_chance_max_tier = 10


func test_tier_1_adds_nothing() -> void:
	var boost := DropChanceBoost.for_tier(_dungeon, 1)

	assert_eq(boost.share, 0.0)
	assert_eq(boost.apply(15.0), 15.0)
	assert_false(boost.is_active())


func test_the_chance_climbs_evenly_up_to_the_limit_on_tier_10() -> void:
	# Stufe 5 ist 4 von 9 Schritten weit: 15 % + 25 × 4/9 = 26,1 %.
	assert_almost_eq(DropChanceBoost.for_tier(_dungeon, 5).apply(15.0), 26.111, 0.001)
	assert_true(DropChanceBoost.for_tier(_dungeon, 5).is_active())
	assert_eq(DropChanceBoost.for_tier(_dungeon, 10).apply(15.0), 40.0)
	assert_eq(DropChanceBoost.for_tier(_dungeon, 10).apply(5.0), 40.0)
	assert_eq(DropChanceBoost.for_tier(_dungeon, 50).apply(15.0), 40.0, "danach bleibt sie")


func test_a_chance_above_the_limit_stays_as_it_is() -> void:
	assert_eq(DropChanceBoost.for_tier(_dungeon, 20).apply(60.0), 60.0)


func test_without_a_boost_every_chance_stays() -> void:
	assert_eq(DropChanceBoost.none().apply(15.0), 15.0)
	assert_false(DropChanceBoost.none().is_active())
