extends GutTest

# Neu (PRD Elemente und Zustände 5.1 und 5.2, Etappe 2): Gegner haben Schwächen und Resistenzen
# gegen die Elemente. Positiv = Resistenz, negativ = Schwäche, erlaubt -100 bis 75; ein Treffer
# nimmt 1 - Prozent / 100 seines Schadens. Die Werte der sechs Gegner stehen hier wörtlich aus der
# Tabelle in PRD 5.2, damit ein Tippfehler in der .tres auffällt.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const SCALING_PATH: String = "res://src/config/dungeon/scaling/enemy_scaling.tres"
const ELITE_PATH: String = "res://src/config/dungeon/scaling/elite.tres"
const GOBLIN_PATH: String = "res://src/config/dungeon/enemies/treasure_goblin.tres"
const TOLERANCE: float = 0.0001
## PRD 5.2: Feuer, Frost, Blitz je Gegner.
const EXPECTED_PERCENTS: Dictionary[String, Array] = {
	"skeleton_melee": [0.0, 25.0, -25.0],
	"goblin_ranged": [0.0, 25.0, -25.0],
	"cultist_mage": [25.0, -25.0, 0.0],
	"ghoul": [-25.0, 0.0, 25.0],
	"plague_ghoul": [-25.0, 25.0, 0.0],
	"treasure_goblin": [0.0, 0.0, 0.0],
}
const ELEMENTS: Array[Element.Kind] = [
	Element.Kind.FIRE, Element.Kind.FROST, Element.Kind.LIGHTNING
]

var _content: DungeonContent


func before_all() -> void:
	_content = load(CONTENT_PATH) as DungeonContent


func test_the_damage_factor_is_one_minus_the_percent() -> void:
	var resistances := ElementResistances.create(-25.0, 25.0, 0.0)

	assert_almost_eq(resistances.get_damage_factor(Element.Kind.FIRE), 1.25, TOLERANCE)
	assert_almost_eq(resistances.get_damage_factor(Element.Kind.FROST), 0.75, TOLERANCE)
	assert_almost_eq(resistances.get_damage_factor(Element.Kind.LIGHTNING), 1.0, TOLERANCE)
	assert_eq(resistances.get_damage_factor(Element.Kind.NONE), 1.0, "ohne Element kein Faktor")


func test_no_resistances_mean_factor_one_for_every_element() -> void:
	for kind: Element.Kind in [Element.Kind.NONE] + ELEMENTS:
		assert_eq(ElementResistances.get_factor_of(null, kind), 1.0)


func test_values_from_minus_one_hundred_to_seventy_five_are_valid() -> void:
	assert_eq(ElementResistances.create(-100.0, 75.0, 0.0).validate(), [] as Array[String])


func test_values_outside_the_range_are_rejected() -> void:
	assert_eq(ElementResistances.create(-101.0, 0.0, 0.0).validate().size(), 1)
	assert_eq(ElementResistances.create(0.0, 76.0, 0.0).validate().size(), 1)
	assert_eq(ElementResistances.create(0.0, 0.0, NAN).validate().size(), 1)


## Die Gegner des Dungeon-Inhalts und der Schatz-Goblin (er steht in seiner eigenen Config).
func _get_enemy(enemy_id: String) -> EnemyDef:
	if enemy_id == "treasure_goblin":
		return load(GOBLIN_PATH) as EnemyDef
	return _content.get_enemy(enemy_id)


func test_every_enemy_has_the_values_of_the_table() -> void:
	for enemy_id in EXPECTED_PERCENTS:
		var enemy_def := _get_enemy(enemy_id)
		assert_not_null(enemy_def, enemy_id)
		if enemy_def == null:
			continue
		var expected: Array = EXPECTED_PERCENTS[enemy_id]
		for element_index in ELEMENTS.size():
			var kind := ELEMENTS[element_index]
			var percent: float = expected[element_index]
			assert_almost_eq(
				ElementResistances.get_factor_of(enemy_def.resistances, kind),
				1.0 - percent / 100.0,
				TOLERANCE,
				"%s, Element %d" % [enemy_id, kind]
			)


func test_every_enemy_but_the_goblin_has_exactly_one_resistance() -> void:
	for enemy_id in EXPECTED_PERCENTS:
		var enemy_def := _get_enemy(enemy_id)
		var positive := 0
		for kind in ELEMENTS:
			if ElementResistances.get_factor_of(enemy_def.resistances, kind) < 1.0:
				positive += 1
		assert_eq(positive, 0 if enemy_id == "treasure_goblin" else 1, enemy_id)


func test_every_enemy_of_the_dungeons_is_in_the_table() -> void:
	for enemy_def in _content.enemies:
		assert_has(EXPECTED_PERCENTS, enemy_def.id)


func test_an_enemy_with_invalid_resistances_is_invalid() -> void:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.resistances = ElementResistances.create(0.0, 80.0, 0.0)

	assert_eq(enemy_def.validate().size(), 1)


func test_the_real_scaling_has_the_element_values_of_the_prd() -> void:
	var scaling := load(SCALING_PATH) as EnemyScalingConfig

	assert_eq(scaling.resistance_start_tier, 5)
	assert_eq(scaling.resistance_per_tier_percent, 5.0)
	assert_eq(scaling.resistance_cap_percent, 75.0)
	assert_eq(scaling.validate(), [] as Array[String])


func test_the_scaling_rejects_invalid_element_values() -> void:
	var scaling := load(SCALING_PATH).duplicate_deep() as EnemyScalingConfig
	scaling.resistance_start_tier = 0
	scaling.resistance_per_tier_percent = -1.0
	scaling.resistance_cap_percent = 100.0

	assert_eq(scaling.validate().size(), 3)


func test_the_real_elite_doubles_the_resistance() -> void:
	var elite := load(ELITE_PATH) as EliteConfig

	assert_eq(elite.multipliers.resistance_factor, 2.0)
	assert_eq(elite.validate(), [] as Array[String])


func test_the_elite_factor_must_be_positive() -> void:
	var multipliers := EliteMultipliers.new()
	multipliers.resistance_factor = 0.0

	assert_eq(multipliers.validate().size(), 1)
