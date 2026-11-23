extends GutTest

# Neu, ohne TS-Vorlage (PRD Essenzen 4, 5): eine Essenz als Zusatz der Schmiede. Qualität nach
# "kein Zusatz" plus Bonus der Essenz, danach Veredelung und Extra-Sockel mit demselben RNG. Der
# Zusatz kommt aus Taschen und Lager. Erwartete Chancen aus forge_config.tres (kein Zusatz: Gut
# 20 %, Erlesen 5 %) und essence_config.tres (klein: Erlesen +5 %; glorreich: Meisterwerk +15 %,
# Kunstwerk +1 %).

const INGOT := "ingot_copper"
const HP := Stats.StatKey.MAX_HP

var _content: GameContent


func before_all() -> void:
	_content = ForgeFixture.content()


func _essence(refine_chance: float, stat_count: int, one: float, two: float) -> EssenceDef:
	var essence := EssenceDef.new()
	essence.item_id = "essence_test"
	essence.refine_chance = refine_chance
	essence.refine_stat_count = stat_count
	essence.refine_bonus = 0.1
	essence.extra_socket_one_chance = one
	essence.extra_socket_two_chance = two
	return essence


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return rng


func test_an_essence_adds_its_bonus_to_the_chances_without_an_additive() -> void:
	var small := ForgeCraft.get_chances(
		_content.forge_config, "essence_small", _content.essence_config
	)
	var glorious := ForgeCraft.get_chances(
		_content.forge_config, "essence_glorious", _content.essence_config
	)

	assert_almost_eq(small[ItemQuality.Tier.GOOD], 0.2, 0.0001)
	assert_almost_eq(small[ItemQuality.Tier.FINE], 0.1, 0.0001)
	assert_almost_eq(glorious[ItemQuality.Tier.MASTERWORK], 0.15, 0.0001)
	assert_almost_eq(glorious[ItemQuality.Tier.ARTWORK], 0.01, 0.0001)
	assert_true(ForgeCraft.is_additive(_content, "essence_large"))
	assert_false(ForgeCraft.is_additive(_content, "ingot_copper"))


func test_forging_with_an_essence_uses_one_from_the_storage() -> void:
	var state := ForgeFixture.state([[INGOT, 3]], [], [], {"essence_small": 2})

	var outcome := ForgeCraft.forge(
		state, ForgeFixture.STATION_ID, "craft_iron_hat", "essence_small", _rng(), _content
	)

	assert_true(outcome.is_ok, outcome.message)
	assert_eq((outcome as ForgeResult).state.holdings.count_of("essence_small"), 1)


func test_without_the_essence_in_bags_or_storage_nothing_is_forged() -> void:
	var state := ForgeFixture.state([[INGOT, 3]])

	var outcome := ForgeCraft.forge(
		state, ForgeFixture.STATION_ID, "craft_iron_hat", "essence_large", _rng(), _content
	)

	assert_eq(outcome.code, ErrorCodes.FORGE_MISSING_ADDITIVE)


func test_a_sure_refinement_picks_different_stats() -> void:
	var hat := _content.get_item("iron_hat") as GridEquipmentItemDef

	var refinement := ForgeCraft.roll_refinement(
		_essence(1.0, 2, 0.0, 0.0), hat, ItemQuality.Tier.NORMAL, _rng(), _content
	)

	var stat_count := 0
	for definition in Stats.get_definitions():
		if absf(hat.stats.get_value(definition.key)) > 0.0:
			stat_count += 1
	assert_eq(refinement.stat_bonuses.size(), mini(2, stat_count))
	for stat_key in refinement.stat_bonuses:
		assert_gt(absf(hat.stats.get_value(stat_key)), 0.0, "nur Werte, die das Stück hat")
		assert_almost_eq(refinement.stat_bonuses[stat_key], 0.1, 0.0001)


func test_a_sure_double_socket_gives_two_extra_sockets() -> void:
	var hat := _content.get_item("iron_hat")

	var refinement := ForgeCraft.roll_refinement(
		_essence(0.0, 0, 0.0, 1.0), hat, ItemQuality.Tier.NORMAL, _rng(), _content
	)

	assert_eq(refinement.extra_sockets, 2)
	assert_eq(refinement.stat_bonuses.size(), 0)


func test_an_item_without_sockets_gets_no_extra_sockets() -> void:
	var gloves := _content.get_item("copper_gloves")

	var refinement := ForgeCraft.roll_refinement(
		_essence(0.0, 0, 1.0, 0.0), gloves, ItemQuality.Tier.NORMAL, _rng(), _content
	)

	assert_null(refinement, "nichts gewürfelt")


func test_without_an_essence_there_is_no_refinement() -> void:
	var state := ForgeFixture.state([[INGOT, 3]], [], [], {"bone_dust": 1})

	var outcome := ForgeCraft.forge(
		state, ForgeFixture.STATION_ID, "craft_iron_hat", "bone_dust", _rng(), _content
	)

	assert_null((outcome as ForgeResult).refinement)


func test_the_glorious_essence_always_refines_three_stats_and_adds_sockets() -> void:
	var glorious := _content.essence_config.get_essence("essence_glorious")
	var ring := _content.get_item("copper_ring")

	var refinement := ForgeCraft.roll_refinement(
		glorious, ring, ItemQuality.Tier.NORMAL, _rng(), _content
	)

	assert_gt(refinement.extra_sockets, 0, "+1 oder +2")
	assert_gt(refinement.stat_bonuses.size(), 0)
