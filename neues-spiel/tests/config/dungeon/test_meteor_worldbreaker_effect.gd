extends GutTest

# Neu (PRD Fähigkeiten-Wandlung 4.1): die Wandlung Weltenbrecher als Effekt.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"


func test_the_real_option_transforms_the_meteor_shower() -> void:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	var option := abilities.get_upgrade("meteor_worldbreaker")

	assert_not_null(option)
	assert_true(option.is_transformation())
	assert_eq(option.transforms_option_id, "unlock_meteor_shower")
	assert_eq(option.scope, AbilityUpgradeOption.Scope.METEOR_SHOWER)
	assert_eq(option.max_picks_per_run, 1)
	var effect := option.effect as MeteorWorldbreakerEffect
	assert_eq(effect.radius_multiplier, 2.0)
	assert_eq(effect.interval_multiplier, 1.3)
	assert_eq(effect.warning_multiplier, 1.5)


func test_the_card_shows_the_price() -> void:
	var effect := MeteorWorldbreakerEffect.new()

	assert_eq(
		effect.describe_strength(UpgradeStrengthTexts.new()),
		"Preis: +30 % Abklingzeit, ×1,5 Vorwarnzeit"
	)


func test_a_default_effect_is_valid() -> void:
	assert_eq(MeteorWorldbreakerEffect.new().validate(), [] as Array[String])


func test_a_price_below_one_or_a_zero_radius_is_rejected() -> void:
	var effect := MeteorWorldbreakerEffect.new()
	effect.interval_multiplier = 0.9
	effect.radius_multiplier = 0.0
	effect.knockback_px = -1.0

	assert_eq(effect.validate().size(), 3)
