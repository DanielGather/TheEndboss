extends GutTest

# PRD_Relikte_Katalog 5 und 12, Etappe 2: Goblinköder (Chance je Prüfung × Faktor, `max_per_run`
# bleibt) und Schatzsucher-Kompass (Truhen-Chance der Elites × Faktor, +1 Truhe je Lauf). Die
# Faktoren addieren ihre Boni.

const CATALOG_PATH: String = "res://src/config/relics/relic_catalog.tres"

var _catalog: RelicCatalog


func before_each() -> void:
	_catalog = load(CATALOG_PATH) as RelicCatalog


func _modifiers_of(relic_ids: Array[String], t: float) -> RunModifiers:
	var candidates: Array[ActiveRelic] = []
	for relic_id in relic_ids:
		var relic := _catalog.get_relic(relic_id)
		var rolls := PackedFloat32Array()
		for roll_def in relic.rolls:
			rolls.append(t)
		candidates.append(ActiveRelic.create(relic, rolls, "item", true))
	var modifiers := RunModifiers.create_neutral()
	RelicEffectSet.build(candidates).apply_to(modifiers)
	return modifiers


func test_the_bait_shows_a_factor_and_adds_its_bonus() -> void:
	var bait := _catalog.get_relic("goblinkoeder")

	assert_eq(bait.describe(PackedFloat32Array([0.4])), "Schatz-Goblins erscheinen ×1,7 so oft.")
	assert_eq(bait.describe_ranges(), "Schatz-Goblins erscheinen ×1,5–2 so oft.")
	assert_almost_eq(
		_modifiers_of(["goblinkoeder"] as Array[String], 0.4).goblin_spawn_chance_mult, 1.7, 0.0001
	)


func test_the_compass_multiplies_the_chest_chance_and_raises_the_cap() -> void:
	var modifiers := _modifiers_of(["schatzsucher_kompass"] as Array[String], 1.0)
	var config := ChestConfig.new()
	config.elite_chest_chance = 0.4
	config.max_elite_chests_per_run = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	assert_almost_eq(modifiers.chest_chance_mult, 2.0, 0.0001)
	assert_eq(modifiers.extra_chest_cap, 1)
	assert_false(ChestRoller.rolls_elite_chest(config, 1, rng), "ohne Kompass ist nach 1 Schluss")
	var hits := 0
	for roll in 1000:
		if ChestRoller.rolls_elite_chest(config, 1, rng, 2.0, 1):
			hits += 1
	assert_almost_eq(hits / 1000.0, 0.8, 0.05)


func test_the_goblin_timer_uses_the_factor_but_keeps_its_cap() -> void:
	var config := TreasureGoblinConfig.new()
	config.spawn_chance = 0.5
	config.first_check_s = 0.0
	config.check_interval_s = 1.0
	config.max_per_run = 1
	config.no_spawn_last_s = 0.0
	var timer := TreasureGoblinSpawnTimer.create(config, false)
	timer.spawn_chance_mult = 2.0
	var rng := RandomNumberGenerator.new()

	assert_true(timer.advance(0.0, 600.0, false, false, rng), "Chance 0,5 × 2 = sicher")
	assert_false(timer.advance(5.0, 600.0, false, false, rng), "max_per_run bleibt")
