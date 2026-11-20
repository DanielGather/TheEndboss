extends GutTest

# PRD_Beute_Fortschrittskette 15: Die Beute-Simulation würfelt Kills mit den Regeln des Laufs
# (echte Krypta): ohne Elites nur Gegner-Drops (kein Eisen), mit Elites auch Elite-Zusatz und
# Truhen. Fester Seed = gleiches Ergebnis. Dazu: Der Pech-Ausgleich lässt sich auf 0 setzen.

var _content: DungeonContent
var _crypt: DungeonDef


func before_each() -> void:
	_content = SaveFixture.load_content().dungeon
	_crypt = _content.get_first_dungeon()


func test_without_elites_only_enemy_drops_fall() -> void:
	var totals := LootSimulation.simulate(_content, _crypt, 3, 1000, 0.0, LootFixture.seeded(1))

	assert_true(totals.has("raw_ore_copper"))
	assert_false(totals.has("raw_ore_iron"), "Eisen nur von Elites und aus Truhen")


func test_with_only_elites_the_bonus_and_chests_fall_too() -> void:
	var totals := LootSimulation.simulate(_content, _crypt, 3, 1000, 1.0, LootFixture.seeded(1))

	assert_gt(totals.get("raw_ore_iron", 0), 0)
	assert_gt(totals.get("ingot_copper", 0), 0, "aus Truhen")


func test_a_fixed_seed_gives_the_same_table() -> void:
	var first := LootSimulation.simulate(_content, _crypt, 3, 300, 0.1, LootFixture.seeded(7))
	var second := LootSimulation.simulate(_content, _crypt, 3, 300, 0.1, LootFixture.seeded(7))

	assert_eq(first, second)
	assert_eq(
		LootSimulation.describe({"raw_ore_iron": 50} as Dictionary[String, int], 1000)[0],
		"raw_ore_iron               50  (5.0 je 100 Kills)"
	)


func test_the_pity_can_be_reset() -> void:
	var pity := PityState.create(LootFixture.rules([LootFixture.rule("chest_gold", 25)]))
	pity.record_attempt("chest_gold", false)

	pity.reset_all()

	assert_eq(pity.get_misses("chest_gold"), 0)
