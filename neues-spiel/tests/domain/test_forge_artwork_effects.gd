extends GutTest

# Neu (PRD Schmiede-Kunstwerke 2): Die Schmiede hat ihren eigenen Pool. Würfelt sie "Kunstwerk",
# zieht sie einen Effekt nach Gewicht daraus; die Chance eines Effekts ist sein Gewicht durch die
# Summe. Ein Effekt steht in genau einem Pool, das Effekt-Set des Laufs kennt beide.

const INGOT := "ingot_copper"
const BONE_DUST := "bone_dust"


func _effect(effect_id: String) -> SparkShieldEffectDef:
	var effect := SparkShieldEffectDef.new()
	effect.id = effect_id
	effect.display_name = effect_id
	effect.icon_ref = "x"
	effect.description = "{charges}"
	return effect


func _pool(weights: Dictionary[String, int]) -> ArtworkEffectPool:
	var pool := ArtworkEffectPool.new()
	for effect_id in weights:
		var entry := ArtworkEffectPoolEntry.new()
		entry.effect = _effect(effect_id)
		entry.weight = weights[effect_id]
		pool.entries.append(entry)
	return pool


func test_the_chance_is_the_weight_through_the_sum() -> void:
	var pool := _pool({"heat": 10, "orbit": 8, "ring": 2} as Dictionary[String, int])

	assert_almost_eq(pool.get_chance("heat"), 0.5, 0.0001)
	assert_almost_eq(pool.get_chance("ring"), 0.1, 0.0001)
	assert_eq(pool.get_chance("unknown"), 0.0)


func test_an_artwork_from_the_forge_draws_its_effect_from_the_forge_pool() -> void:
	var content := ForgeFixture.content_with_fixed_chances()
	content.forge_artwork_effect_pool = _pool({"forge_only": 1} as Dictionary[String, int])
	var state := ForgeFixture.state([[INGOT, 3]], [], [], {BONE_DUST: 1})

	var outcome := ForgeCraft.forge(
		state,
		ForgeFixture.STATION_ID,
		"craft_iron_hat",
		BONE_DUST,
		RandomNumberGenerator.new(),
		content
	)

	var forge_result := outcome as ForgeResult
	assert_eq(forge_result.tier, ItemQuality.Tier.ARTWORK)
	assert_eq(forge_result.state.item_artwork_effects[forge_result.instance_id], "forge_only")


func test_without_a_forge_pool_an_artwork_has_no_effect() -> void:
	var content := ForgeFixture.content_with_fixed_chances()
	content.forge_artwork_effect_pool = null
	var state := ForgeFixture.state([[INGOT, 3]], [], [], {BONE_DUST: 1})

	var outcome := ForgeCraft.forge(
		state,
		ForgeFixture.STATION_ID,
		"craft_iron_hat",
		BONE_DUST,
		RandomNumberGenerator.new(),
		content
	)

	var forge_result := outcome as ForgeResult
	assert_false(forge_result.state.item_artwork_effects.has(forge_result.instance_id))


func test_an_effect_in_both_pools_is_rejected_and_both_pools_are_searched() -> void:
	var content := SaveFixture.load_content()
	content.forge_artwork_effect_pool = _pool(
		{"twin_fire": 1, "heat": 1} as Dictionary[String, int]
	)

	assert_true(content.validate().has('Kunstwerk-Effekt "twin_fire" steht in beiden Pools.'))
	assert_eq(content.find_artwork_effect("heat").id, "heat")
	assert_eq(content.find_artwork_effect("melting_point").id, "melting_point")
	assert_null(content.find_artwork_effect("unknown"))


func test_the_effect_set_of_a_run_knows_both_pools() -> void:
	var content := SaveFixture.load_content()
	var forge_pool := _pool({"heat": 1} as Dictionary[String, int])
	var grid: Array[GridItemEntry] = [
		GridItemEntry.create("a", "copper_ring", 0, 0, 0),
		GridItemEntry.create("b", "copper_gloves", 2, 0, 0),
	]
	var effects: Dictionary[String, String] = {"a": "twin_fire", "b": "heat"}

	var effect_set := ArtworkEffectSet.from_grid(
		grid, effects, content.artwork_effect_pool, forge_pool
	)

	assert_eq(effect_set.get_effect_ids(), ["twin_fire", "heat"] as Array[String])
