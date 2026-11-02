extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 4.1): Jede Fähigkeit trägt Tags, einen Lebensraub-Koeffizienten
# und das Zusatzprojektil-Flag. Die Werte des PRD stehen in den echten `.tres`.

const P: int = AbilityTag.Tag.PROJECTILE
const A: int = AbilityTag.Tag.AREA
const F: int = AbilityTag.Tag.FIRE
const U: int = AbilityTag.Tag.AURA

var _abilities: DungeonAbilitiesConfig


func before_each() -> void:
	_abilities = (
		(load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent).abilities
	)


func test_the_fireball_is_a_fire_projectile_that_heals_fully_and_gets_extra_projectiles() -> void:
	var traits := _abilities.fireball.traits

	assert_eq(traits.tags, P | F)
	assert_eq(traits.lifesteal_coefficient, 1.0)
	assert_true(traits.can_receive_extra_projectiles)


func test_the_flame_cloak_is_a_weak_healing_aura() -> void:
	var traits := _abilities.flame_cloak.traits

	assert_eq(traits.tags, U | A | F)
	assert_eq(traits.lifesteal_coefficient, 0.1)
	assert_false(traits.can_receive_extra_projectiles)


func test_the_firewave_is_an_area_effect_with_part_lifesteal() -> void:
	var traits := _abilities.firewave.traits

	assert_eq(traits.tags, A | F)
	assert_eq(traits.lifesteal_coefficient, 0.3)
	assert_false(traits.can_receive_extra_projectiles)


func test_the_meteor_shower_is_an_area_effect_like_the_firewave() -> void:
	var traits := _abilities.meteor_shower.traits

	assert_eq(traits.tags, A | F)
	assert_eq(traits.lifesteal_coefficient, 0.3)
	assert_false(traits.can_receive_extra_projectiles)


func test_a_required_tag_matches_if_one_tag_is_shared() -> void:
	assert_true(AbilityTag.matches_any(A | F, A | U))
	assert_false(AbilityTag.matches_any(P | F, A | U))
	assert_true(AbilityTag.matches_any(0, 0), "keine Voraussetzung trifft immer")
	assert_true(AbilityTag.matches_any(P, 0))


func test_the_mask_is_built_from_tags() -> void:
	var tags: Array[AbilityTag.Tag] = [AbilityTag.Tag.AREA, AbilityTag.Tag.AURA]

	assert_eq(AbilityTag.to_mask(tags), A | U)


func test_a_coefficient_outside_zero_to_one_is_rejected() -> void:
	var traits := AbilityTraits.new()
	traits.lifesteal_coefficient = 1.5

	assert_string_contains(" ".join(traits.validate()), "lifesteal_coefficient")


func test_a_config_without_traits_is_rejected() -> void:
	var firewave := FirewaveConfig.new()
	firewave.traits = null

	assert_string_contains(" ".join(firewave.validate()), "traits fehlt")
