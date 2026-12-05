extends GutTest

# Neu (PRD Elemente und Zustände 5.1, Etappe 2): Ab Dungeon-Stufe 5 steigt jede positive Resistenz
# des Gegnertyps je Stufe um 5 Punkte (Stufe 5 gibt +5), ein Elite verdoppelt danach, das Ergebnis
# ist höchstens 75 %. Schwächen und Werte von 0 wachsen nicht (Annahme A2). Die Beispiele stehen
# wörtlich in PRD 5.1 (Skelett-Krieger gegen Frost, Grundwert 25).

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const SCALING_PATH: String = "res://src/config/dungeon/scaling/enemy_scaling.tres"
const ELITE_PATH: String = "res://src/config/dungeon/scaling/elite.tres"
const TOLERANCE: float = 0.0001

var _scaling: EnemyScalingConfig
var _elite: EliteMultipliers
var _content: DungeonContent


func before_all() -> void:
	_scaling = load(SCALING_PATH) as EnemyScalingConfig
	_elite = (load(ELITE_PATH) as EliteConfig).multipliers
	_content = load(CONTENT_PATH) as DungeonContent


func _frost_at(tier: int, elite: EliteMultipliers = null) -> float:
	var base := ElementResistances.create(0.0, 25.0, -25.0)
	var resolved := EnemyResistanceScaling.resolve(base, _scaling, tier, elite)
	return resolved.frost_percent


func test_the_skeleton_against_frost_follows_the_example_of_the_prd() -> void:
	assert_almost_eq(_frost_at(1), 25.0, TOLERANCE, "Stufe 1")
	assert_almost_eq(_frost_at(4), 25.0, TOLERANCE, "Stufe 4: noch kein Zuschlag")
	assert_almost_eq(_frost_at(5), 30.0, TOLERANCE, "Stufe 5: +5")
	assert_almost_eq(_frost_at(6), 35.0, TOLERANCE, "Stufe 6: +10")
	assert_almost_eq(_frost_at(14), 75.0, TOLERANCE, "Stufe 14: 75")
	assert_almost_eq(_frost_at(30), 75.0, TOLERANCE, "darüber gedeckelt")


func test_an_elite_skeleton_against_frost_follows_the_example_of_the_prd() -> void:
	assert_almost_eq(_frost_at(1, _elite), 50.0, TOLERANCE, "Stufe 1")
	assert_almost_eq(_frost_at(5, _elite), 60.0, TOLERANCE, "Stufe 5")
	assert_almost_eq(_frost_at(6, _elite), 70.0, TOLERANCE, "Stufe 6")
	assert_almost_eq(_frost_at(7, _elite), 75.0, TOLERANCE, "ab Stufe 7 gedeckelt")
	assert_almost_eq(_frost_at(20, _elite), 75.0, TOLERANCE, "Deckel auch für Elite")


func test_weaknesses_and_zero_values_do_not_grow() -> void:
	var base := ElementResistances.create(0.0, 25.0, -25.0)

	for tier: int in [1, 5, 10, 30]:
		for elite: EliteMultipliers in [null, _elite]:
			var resolved := EnemyResistanceScaling.resolve(base, _scaling, tier, elite)
			assert_eq(resolved.lightning_percent, -25.0, "Schwäche bleibt, Stufe %d" % tier)
			assert_eq(resolved.fire_percent, 0.0, "0 bleibt 0, Stufe %d" % tier)


func test_the_cap_comes_from_the_config() -> void:
	var scaling := _scaling.duplicate_deep() as EnemyScalingConfig
	scaling.resistance_cap_percent = 40.0
	var base := ElementResistances.create(0.0, 25.0, 0.0)

	var resolved := EnemyResistanceScaling.resolve(base, scaling, 1, _elite)

	assert_almost_eq(resolved.frost_percent, 40.0, TOLERANCE)


func test_an_enemy_without_resistances_stays_without() -> void:
	assert_null(EnemyResistanceScaling.resolve(null, _scaling, 10, _elite))


func test_the_base_values_stay_untouched() -> void:
	var base := ElementResistances.create(0.0, 25.0, -25.0)

	var resolved := EnemyResistanceScaling.resolve(base, _scaling, 10, _elite)

	assert_ne(resolved, base)
	assert_eq(base.frost_percent, 25.0)


func test_a_spawned_enemy_carries_the_resistances_of_its_tier() -> void:
	var run_scaling := RunEnemyScaling.create(
		_content.create_resolver(), _content.get_dungeon("crypt"), _content.enemies, 5
	)

	var normal := run_scaling.scale("skeleton_melee", 0.0)
	var elite := run_scaling.scale("skeleton_melee", 0.0, true)

	assert_almost_eq(normal.resistances.frost_percent, 30.0, TOLERANCE)
	assert_almost_eq(elite.resistances.frost_percent, 60.0, TOLERANCE)
	assert_eq(elite.resistances.lightning_percent, -25.0)
	assert_eq(
		_content.get_enemy("skeleton_melee").resistances.frost_percent,
		25.0,
		"der Gegnertyp bleibt, wie er war"
	)
