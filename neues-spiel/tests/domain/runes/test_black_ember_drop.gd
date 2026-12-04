extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 5, Etappe 3): Woher Schwarzglut fällt. Ein Boss-Sieg gibt
# sie fest (ab Stufe 3 eine, ab Stufe 5 zwei, ein Boss ohne Stufen eine) und würfelt dafür nicht;
# Elite und Schatz-Goblin würfeln je einmal mit ihrer Chance. Werte aus der echten Config.

var _catalog: RuneCatalog


func before_all() -> void:
	_catalog = SaveFixture.load_content().runes


func _seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_a_boss_gives_it_from_tier_three_and_two_from_tier_four() -> void:
	var quantities: Array[int] = []
	for tier in range(1, 7):
		quantities.append(BlackEmberDrop.for_boss(tier, true, _catalog))

	assert_eq(quantities, [0, 0, 1, 2, 2, 2] as Array[int])


func test_a_boss_without_tiers_gives_one() -> void:
	assert_eq(
		BlackEmberDrop.for_boss(1, false, _catalog), _catalog.black_ember.untiered_boss_quantity
	)
	assert_eq(BlackEmberDrop.for_boss(1, false, _catalog), 1)


func test_elite_and_goblin_roll_with_a_fixed_seed() -> void:
	var config := _catalog.black_ember.duplicate() as BlackEmberConfig
	var catalog := _catalog.duplicate() as RuneCatalog
	catalog.black_ember = config
	# Seed 13: der erste Wurf von randf() liegt bei rund 0,062 (unter 10 %, über 1 %).
	var first_roll := _seeded(13).randf()
	assert_between(first_roll, config.elite_chance, config.goblin_chance)

	assert_eq(BlackEmberDrop.roll_elite(catalog, _seeded(13)), 0)
	assert_eq(BlackEmberDrop.roll_goblin(catalog, _seeded(13)), 1)
	config.elite_chance = 1.0
	config.goblin_chance = 0.0
	assert_eq(BlackEmberDrop.roll_elite(catalog, _seeded(13)), 1)
	assert_eq(BlackEmberDrop.roll_goblin(catalog, _seeded(13)), 0)


func test_each_roll_uses_exactly_one_random_value() -> void:
	var rolled := _seeded(7)
	var reference := _seeded(7)

	BlackEmberDrop.roll_elite(_catalog, rolled)
	BlackEmberDrop.roll_goblin(_catalog, rolled)
	reference.randf()
	reference.randf()

	assert_eq(rolled.randf(), reference.randf())


func test_the_chances_hold_over_many_rolls() -> void:
	var rng := _seeded(11)
	var rolls := 20000
	var elite_embers := 0
	var goblin_embers := 0
	for roll_index in rolls:
		elite_embers += BlackEmberDrop.roll_elite(_catalog, rng)
		goblin_embers += BlackEmberDrop.roll_goblin(_catalog, rng)

	assert_almost_eq(float(elite_embers) / rolls, _catalog.black_ember.elite_chance, 0.003)
	assert_almost_eq(float(goblin_embers) / rolls, _catalog.black_ember.goblin_chance, 0.01)


func test_without_config_nothing_drops() -> void:
	var catalog := _catalog.duplicate() as RuneCatalog
	catalog.black_ember = null

	assert_eq(BlackEmberDrop.for_boss(5, true, catalog), 0)
	assert_eq(BlackEmberDrop.roll_elite(catalog, _seeded(13)), 0)
	assert_eq(BlackEmberDrop.roll_goblin(null, _seeded(1)), 0)
