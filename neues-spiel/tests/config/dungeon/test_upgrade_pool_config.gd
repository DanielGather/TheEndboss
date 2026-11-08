extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 4.5 und 17.26): Die Regeln der Level-up-Auswahl stehen in einer
# Resource. Die echte `.tres` ist gültig und hat die Startwerte des PRD; jeder Wert wird geprüft.

const POOL_PATH: String = "res://src/config/dungeon/upgrade_pool_config.tres"


func _pool() -> UpgradePoolConfig:
	return load(POOL_PATH) as UpgradePoolConfig


func test_the_real_pool_is_valid() -> void:
	assert_eq(_pool().validate(), [] as Array[String])


func test_the_real_pool_has_the_start_values_of_the_prd() -> void:
	var pool := _pool()

	assert_eq(pool.choices_per_level_up, 4)
	assert_eq([pool.weight_common, pool.weight_rare, pool.weight_legendary], [75.0, 22.0, 3.0])
	assert_eq(pool.legendary_min_player_level, 5)
	assert_eq(pool.max_legendary_per_run, 2)
	assert_eq(pool.pity_after_level_ups, 15)
	assert_eq(pool.max_active_abilities, 4)
	assert_true(pool.fusion_guaranteed)


func test_the_content_references_the_pool() -> void:
	var content := load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent

	assert_eq(content.upgrade_pool, _pool())
	assert_eq(content.validate(), [] as Array[String])


func test_weights_and_colors_belong_to_their_rarity() -> void:
	var pool := UpgradePoolConfig.new()

	assert_eq(pool.get_weight(UpgradeRarity.Rarity.RARE), pool.weight_rare)
	assert_eq(pool.get_weight(UpgradeRarity.Rarity.FUSION), 0.0, "Verschmelzung wird nie gewürfelt")
	assert_eq(pool.get_color(UpgradeRarity.Rarity.LEGENDARY), pool.color_legendary)
	assert_eq(pool.get_color(UpgradeRarity.Rarity.FUSION), pool.color_fusion)


func test_invalid_values_are_rejected() -> void:
	var bad_values: Dictionary[String, float] = {
		"choices_per_level_up": 0.0,
		"weight_rare": -1.0,
		"legendary_min_player_level": 0.0,
		"pity_after_level_ups": -1.0,
		"max_legendary_per_run": -1.0,
		"max_active_abilities": 0.0,
		"rerolls_per_run": -1.0,
	}
	for property_name in bad_values:
		var pool := UpgradePoolConfig.new()
		pool.set(
			property_name, type_convert(bad_values[property_name], typeof(pool.get(property_name)))
		)

		assert_string_contains(" ".join(pool.validate()), property_name)


func test_all_weights_zero_is_rejected() -> void:
	var pool := UpgradePoolConfig.new()
	pool.weight_common = 0.0
	pool.weight_rare = 0.0
	pool.weight_epic = 0.0
	pool.weight_legendary = 0.0

	assert_string_contains(" ".join(pool.validate()), "Mindestens ein Gewicht")


func test_an_unknown_filler_id_is_rejected_by_the_content() -> void:
	var content := DungeonContentFixture.build_content()
	content.upgrade_pool.filler_upgrade_ids = PackedStringArray(["gibt_es_nicht"])

	assert_string_contains(" ".join(content.validate()), "gibt_es_nicht")
