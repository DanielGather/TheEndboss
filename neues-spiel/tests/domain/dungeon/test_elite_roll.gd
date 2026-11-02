extends GutTest

# Neu (PRD_Dungeon_Skalierung 8.1 und 8.2, Akzeptanzkriterien 15 und 16): die Wahrscheinlichkeit
# eines Elites (Formel, Obergrenze, `minTierForElites`), die Zahl der Affixe je Stufe und die
# Wahl der Affixe (Gewicht, `minTier`, Art des Gegners, Unverträglichkeit).

const TOLERANCE: float = 0.0001

var _config: EliteConfig
var _enemy_def: MeleeEnemyDef


func before_each() -> void:
	_config = ScalingFixture.build_elite()
	_config.base_chance = 0.02
	_config.max_chance = 0.35
	_enemy_def = EnemyFixture.build_melee()


func _affix(affix_id: String, weight: float = 1.0) -> AffixDef:
	var affix := AffixDef.new()
	affix.id = affix_id
	affix.display_name = affix_id
	affix.weight = weight
	affix.effect = AffixEffect.new()
	return affix


func test_the_chance_is_the_base_on_tier_one_in_minute_zero() -> void:
	assert_almost_eq(EliteRoll.get_chance(_config, 1, 0.0), 0.02, TOLERANCE)


func test_the_chance_follows_the_tier_and_time_curves() -> void:
	_config.chance_per_tier = ScalingFixture.build_linear(0.10)
	_config.chance_per_minute = ScalingFixture.build_linear(0.25)

	# Stufe 11 (x = 10): x2. Minute 4: x2. 0,02 mal 4 = 0,08.
	assert_almost_eq(EliteRoll.get_chance(_config, 11, 4.0), 0.08, TOLERANCE)


func test_the_chance_is_capped_at_the_maximum() -> void:
	_config.chance_per_tier = ScalingFixture.build_linear(100.0)

	assert_eq(EliteRoll.get_chance(_config, 50, 10.0), 0.35)


func test_no_elites_when_disabled_or_below_the_minimum_tier() -> void:
	_config.min_tier_for_elites = 5
	assert_eq(EliteRoll.get_chance(_config, 4, 0.0), 0.0)
	assert_gt(EliteRoll.get_chance(_config, 5, 0.0), 0.0)

	_config.enabled = false
	assert_eq(EliteRoll.get_chance(_config, 9, 0.0), 0.0)


func test_a_chance_of_zero_never_rolls_and_does_not_use_the_generator() -> void:
	var rng := DirectorFixture.seeded(1)
	var untouched := DirectorFixture.seeded(1)

	assert_false(EliteRoll.roll_is_elite(0.0, rng))

	assert_eq(rng.randf(), untouched.randf())


func test_the_roll_hits_with_about_the_given_chance() -> void:
	var rng := DirectorFixture.seeded(7)
	var hits := 0

	for _roll in 10000:
		hits += 1 if EliteRoll.roll_is_elite(0.2, rng) else 0

	assert_between(hits, 1800, 2200)


func test_the_affix_count_uses_the_entry_with_the_highest_from_tier_up_to_the_tier() -> void:
	_config.affix_count = (
		[
			ScalingFixture.build_affix_count(1, 1, 1),
			ScalingFixture.build_affix_count(10, 2, 2),
			ScalingFixture.build_affix_count(20, 3, 3),
		]
		as Array[EliteAffixCount]
	)
	var rng := DirectorFixture.seeded(1)

	assert_eq(EliteRoll.roll_affix_count(_config, 1, rng), 1)
	assert_eq(EliteRoll.roll_affix_count(_config, 9, rng), 1)
	assert_eq(EliteRoll.roll_affix_count(_config, 10, rng), 2)
	assert_eq(EliteRoll.roll_affix_count(_config, 25, rng), 3)


func test_the_affix_count_is_within_min_and_max() -> void:
	_config.affix_count = [ScalingFixture.build_affix_count(1, 1, 3)] as Array[EliteAffixCount]
	var rng := DirectorFixture.seeded(2)
	var seen: Dictionary[int, bool] = {}

	for _roll in 200:
		seen[EliteRoll.roll_affix_count(_config, 1, rng)] = true

	var counts := seen.keys()
	counts.sort()
	assert_eq(counts, [1, 2, 3] as Array)


func test_an_elite_gets_the_wanted_number_of_different_affixes() -> void:
	_config.affix_count = [ScalingFixture.build_affix_count(1, 2, 2)] as Array[EliteAffixCount]
	var affixes: Array[AffixDef] = [_affix("a"), _affix("b"), _affix("c")]

	for seed_value in 20:
		var chosen := EliteRoll.roll_affixes(
			_config, affixes, _enemy_def, 1, DirectorFixture.seeded(seed_value)
		)

		assert_eq(chosen.size(), 2)
		assert_ne(chosen[0], chosen[1], "kein Affix doppelt")


func test_fewer_affixes_are_given_when_fewer_fit() -> void:
	_config.affix_count = [ScalingFixture.build_affix_count(1, 3, 3)] as Array[EliteAffixCount]
	var affixes: Array[AffixDef] = [_affix("a")]

	var chosen := EliteRoll.roll_affixes(_config, affixes, _enemy_def, 1, DirectorFixture.seeded(1))

	assert_eq(chosen.size(), 1)


func test_incompatible_affixes_never_appear_together() -> void:
	_config.affix_count = [ScalingFixture.build_affix_count(1, 2, 2)] as Array[EliteAffixCount]
	var swift := _affix("swift")
	var shielded := _affix("shielded")
	swift.incompatible_with = PackedStringArray(["shielded"])
	var affixes: Array[AffixDef] = [swift, shielded]

	for seed_value in 20:
		var chosen := EliteRoll.roll_affixes(
			_config, affixes, _enemy_def, 1, DirectorFixture.seeded(seed_value)
		)

		assert_eq(chosen.size(), 1, "nur einer der beiden, Seed %d" % seed_value)


func test_min_tier_and_archetype_are_respected() -> void:
	_config.affix_count = [ScalingFixture.build_affix_count(1, 1, 1)] as Array[EliteAffixCount]
	var late := _affix("late")
	late.min_tier = 10
	var mage_only := _affix("mage_only")
	mage_only.allowed_archetypes = EnemyDef.Archetype.MAGE
	var for_everyone := _affix("for_everyone")
	var affixes: Array[AffixDef] = [late, mage_only, for_everyone]

	for seed_value in 20:
		var chosen := EliteRoll.roll_affixes(
			_config, affixes, _enemy_def, 1, DirectorFixture.seeded(seed_value)
		)
		assert_eq(chosen, [for_everyone] as Array[AffixDef], "Stufe 1, Nahkämpfer")

	var mage_chosen: Array[String] = []
	for seed_value in 40:
		for affix in EliteRoll.roll_affixes(
			_config, affixes, EnemyFixture.build_mage(), 10, DirectorFixture.seeded(seed_value)
		):
			mage_chosen.append(affix.id)
	assert_true(mage_chosen.has("late") and mage_chosen.has("mage_only"))


func test_the_weight_decides_how_often_an_affix_is_chosen() -> void:
	_config.affix_count = [ScalingFixture.build_affix_count(1, 1, 1)] as Array[EliteAffixCount]
	var affixes: Array[AffixDef] = [_affix("common", 9.0), _affix("rare", 1.0)]
	var rng := DirectorFixture.seeded(3)
	var common := 0

	for _roll in 1000:
		var chosen := EliteRoll.roll_affixes(_config, affixes, _enemy_def, 1, rng)
		common += 1 if chosen[0].id == "common" else 0

	assert_between(common, 850, 950)


func test_the_same_seed_gives_the_same_affixes() -> void:
	_config.affix_count = [ScalingFixture.build_affix_count(1, 2, 2)] as Array[EliteAffixCount]
	var affixes: Array[AffixDef] = [_affix("a"), _affix("b"), _affix("c"), _affix("d")]

	var first := EliteRoll.roll_affixes(_config, affixes, _enemy_def, 1, DirectorFixture.seeded(9))
	var second := EliteRoll.roll_affixes(_config, affixes, _enemy_def, 1, DirectorFixture.seeded(9))

	assert_eq(first, second)


func test_the_elite_info_carries_size_visual_and_the_outline_color_of_the_first_affix() -> void:
	_config.multipliers.size_scale = 1.5
	var red := _affix("red")
	red.color = Color.RED
	var blue := _affix("blue")
	blue.color = Color.BLUE

	var info := EliteInfo.create([red, blue] as Array[AffixDef], _config, 2.0)

	assert_eq(info.size_scale, 1.5)
	assert_eq(info.get_outline_color(), Color.RED)
	assert_eq(info.damage_multiplier, 2.0)
	assert_eq(
		EliteInfo.create([] as Array[AffixDef], _config, 1.0).get_outline_color(), Color.WHITE
	)
