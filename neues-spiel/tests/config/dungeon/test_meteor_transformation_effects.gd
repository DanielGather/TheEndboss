extends GutTest

# Neu (PRD Fähigkeiten-Wandlung 4.1): Sternenregen und Glutkrater als Effekte und in der Config.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"


func test_the_three_meteor_transformations_are_in_the_config() -> void:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig

	for option_id: String in ["meteor_worldbreaker", "meteor_starfall", "meteor_ember_crater"]:
		var option := abilities.get_upgrade(option_id)
		assert_true(option.is_transformation(), option_id)
		assert_eq(option.transforms_option_id, "unlock_meteor_shower", option_id)
	var starfall := abilities.get_upgrade("meteor_starfall").effect as MeteorStarfallEffect
	assert_eq(starfall.damage_multiplier, 0.5)
	assert_eq(starfall.interval_multiplier, 2.0)
	var crater := abilities.get_upgrade("meteor_ember_crater").effect as MeteorEmberCraterEffect
	assert_eq(crater.impact_damage_multiplier, 0.7)
	assert_eq(crater.lava.duration_ms, 3000.0)


func test_default_effects_are_valid_with_lava() -> void:
	var crater := MeteorEmberCraterEffect.new()
	crater.lava = FirePuddleParams.new()

	assert_eq(MeteorStarfallEffect.new().validate(), [] as Array[String])
	assert_eq(crater.validate(), [] as Array[String])


func test_broken_values_are_reported() -> void:
	var starfall := MeteorStarfallEffect.new()
	starfall.damage_multiplier = 1.5
	starfall.interval_multiplier = 0.5
	starfall.max_strikes_per_shower = 0
	var crater := MeteorEmberCraterEffect.new()

	assert_eq(starfall.validate().size(), 3)
	assert_eq(crater.validate(), ["lava fehlt."] as Array[String])
