extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 5.8, Etappe 5): woher Runen kommen. Silber-Truhe 15 %, Gold-Truhe
# 50 %, Bronze nie, immer eine Unterstützungs-Rune der Stufe 1, alle sieben gleich wahrscheinlich.
# Boss-Sieg 25 %, ab Boss-Stufe 3 auf Stufe 2. Statistisch mit festem Seed (±2 Prozentpunkte).
# Seit PRD Kettenblitz/Pulsschlag 6 (Etappe 9): 24 Runen, die 15 neuen mit Gewicht 0,6; Silber 21 %,
# Gold 70 %, Boss 35 % (die Chancen mal 1,4, damit die Runen eines Feuerball-Spielers gleich oft
# fallen wie vorher).

const ROLLS: int = 6000
const TOLERANCE: float = 0.02

var _catalog: RuneCatalog


func before_all() -> void:
	_catalog = SaveFixture.load_content().runes


func _rng(rng_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return rng


func _chest_share(tier: ChestTier.Tier) -> float:
	var rng := _rng(11)
	var drops := 0
	for roll_index in ROLLS:
		if not RuneDrop.roll_chest(tier, _catalog, rng).is_empty():
			drops += 1
	return float(drops) / ROLLS


func test_the_config_has_the_start_values_of_the_prd() -> void:
	var drops := _catalog.drops

	assert_eq(drops.validate(_catalog), [] as Array[String])
	assert_almost_eq(drops.silver_chance, 0.21, 0.0001)
	assert_almost_eq(drops.gold_chance, 0.7, 0.0001)
	assert_almost_eq(drops.bronze_chance, 0.0, 0.0001)
	assert_almost_eq(drops.boss_chance, 0.35, 0.0001)
	assert_eq(drops.boss_higher_level_from_tier, 3)
	# Seit PRD Zauber, Auslöser, Runenwörter 4.6 (Etappe 4) mit Sog und Zeitzünder, seit Etappe 11
	# mit Widerhall, Todesfunke und Überladung.
	assert_eq(
		drops.weights.size(), 31, "seit PRD Kettenblitz/Pulsschlag 6 mit den Runen der Zauber"
	)


func test_chests_give_runes_at_their_chance() -> void:
	assert_almost_eq(_chest_share(ChestTier.Tier.SILVER), 0.21, TOLERANCE)
	assert_almost_eq(_chest_share(ChestTier.Tier.GOLD), 0.7, TOLERANCE)
	assert_eq(_chest_share(ChestTier.Tier.BRONZE), 0.0)


func test_a_chest_rune_is_a_level_one_support_rune_and_drops_by_its_weight() -> void:
	var rng := _rng(3)
	var counts: Dictionary[String, int] = {}
	for roll_index in ROLLS:
		var item_id := RuneDrop.roll_chest(ChestTier.Tier.GOLD, _catalog, rng)
		if not item_id.is_empty():
			counts[item_id] = counts.get(item_id, 0) + 1

	assert_eq(counts.size(), 31)
	var total := 0
	for item_id in counts:
		total += counts[item_id]
		var item := _catalog.get_item(item_id)
		assert_false(item.is_skill_rune(), item_id)
		assert_eq(item.level, 1, item_id)
	var weights := _catalog.drops.weights
	var weight_sum := 0.0
	for rune_id in weights:
		weight_sum += weights[rune_id]
	for item_id in counts:
		var share := weights[_catalog.get_item(item_id).get_rune_id()] / weight_sum
		assert_almost_eq(float(counts[item_id]) / total, share, 0.015, item_id)
	# Ein Feuerball-Spieler findet so oft eine Rune, die zu ihm passt, wie vor den neuen Runen (alle
	# neun älteren passten): Chance mal passender Anteil ≈ 0,5 (Gold vorher).
	var fireball_tags := SaveFixture.load_content().dungeon.abilities.fireball.traits.tags
	var fitting_weight := 0.0
	for rune_id in weights:
		if _catalog.get_support_rune(rune_id).fits_tags(fireball_tags):
			fitting_weight += weights[rune_id]
	assert_almost_eq(_catalog.drops.gold_chance * fitting_weight / weight_sum, 0.5, 0.03)


func test_a_boss_gives_a_rune_at_his_chance_and_a_better_one_from_tier_three() -> void:
	var levels_by_tier: Dictionary[int, int] = {1: 1, 2: 1, 3: 2, 4: 2}
	for boss_tier in levels_by_tier:
		var rng := _rng(5 + boss_tier)
		var drops := 0
		for roll_index in ROLLS:
			var item_id := RuneDrop.roll_boss(boss_tier, _catalog, rng)
			if item_id.is_empty():
				continue
			drops += 1
			assert_eq(_catalog.get_item(item_id).level, levels_by_tier[boss_tier])
		assert_almost_eq(float(drops) / ROLLS, 0.35, TOLERANCE, "Stufe %d" % boss_tier)


func test_the_same_seed_gives_the_same_runes() -> void:
	var first: Array[String] = []
	var second: Array[String] = []
	var first_rng := _rng(42)
	var second_rng := _rng(42)
	for roll_index in 50:
		first.append(RuneDrop.roll_chest(ChestTier.Tier.GOLD, _catalog, first_rng))
		second.append(RuneDrop.roll_chest(ChestTier.Tier.GOLD, _catalog, second_rng))

	assert_eq(first, second)


func test_every_roll_takes_the_same_number_of_random_values() -> void:
	# Ob eine Rune fällt oder nicht: Der Zufall danach bleibt derselbe.
	var with_drops := _rng(9)
	var without_drops := _rng(9)
	for roll_index in 20:
		RuneDrop.roll_chest(ChestTier.Tier.GOLD, _catalog, with_drops)
		RuneDrop.roll_chest(ChestTier.Tier.BRONZE, _catalog, without_drops)

	assert_eq(with_drops.randi(), without_drops.randi())
