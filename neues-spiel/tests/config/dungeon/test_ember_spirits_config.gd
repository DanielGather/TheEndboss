extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.3, Etappe 3): die Config der Glutgeister. Regel 8: die
# echte `.tres` lädt und ist gültig; Startwerte aus der Tabelle in 4.3.

const CONFIG_PATH: String = "res://src/config/dungeon/ember_spirits_config.tres"
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _config: EmberSpiritsConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as EmberSpiritsConfig


func test_the_config_loads_and_is_valid() -> void:
	assert_not_null(_config)
	assert_eq(_config.validate(), [] as Array[String])


func test_it_hangs_on_the_abilities_of_the_dungeon() -> void:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	assert_same(abilities.ember_spirits, _config)
	assert_eq(abilities.validate(), [] as Array[String])
	assert_eq(abilities.get_ability_tags()[DungeonAbility.Id.EMBER_SPIRITS], _config.traits.tags)
	assert_same(abilities.get_start_spell_def(DungeonAbility.Id.EMBER_SPIRITS), _config)


func test_the_start_values_of_the_prd() -> void:
	assert_eq(_config.spirit_count, 2)
	assert_eq(_config.base_damage_factor, 0.6)
	assert_eq(_config.base_cooldown_ms, 1200.0, "der Angriffstakt")
	assert_eq(_config.base_range_px, 320.0)
	assert_eq(_config.lifetime_ms, 12000.0)
	assert_eq(_config.reform_ms, 3000.0)
	assert_eq(_config.command_damage_bonus_percent, 25.0)


func test_it_is_a_fire_companion() -> void:
	assert_eq(_config.traits.tags, AbilityTag.Tag.FIRE | AbilityTag.Tag.COMPANION)
	assert_eq(_config.traits.get_element(), Element.Kind.FIRE)
	assert_eq(_config.traits.lifesteal_coefficient, 1.0, "Lebensraub wie bei jedem Treffer")


func test_broken_values_are_reported() -> void:
	var broken := _config.duplicate_deep() as EmberSpiritsConfig
	broken.spirit_count = 0
	broken.max_spirits = -1
	broken.lifetime_ms = 0.0
	broken.reform_ms = -1.0
	broken.arena_range_px = 0.0
	broken.command_damage_bonus_percent = -5.0
	broken.traits.tags = AbilityTag.Tag.FIRE

	var problems := " ".join(broken.validate())

	for field: String in [
		"spirit_count",
		"max_spirits",
		"lifetime_ms",
		"reform_ms",
		"arena_range_px",
		"command_damage_bonus_percent",
		"Begleiter",
	]:
		assert_string_contains(problems, field)
