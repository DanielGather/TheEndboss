extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.1, Etappe 1): die Config der Frostlanze. Regel 8: die
# echte `.tres` lädt und ist gültig; Startwerte aus der Tabelle in 4.1.

const CONFIG_PATH: String = "res://src/config/dungeon/frost_lance_config.tres"
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _config: FrostLanceConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as FrostLanceConfig


func test_the_config_loads_and_is_valid() -> void:
	assert_not_null(_config)
	assert_eq(_config.validate(), [] as Array[String])


func test_it_hangs_on_the_abilities_of_the_dungeon() -> void:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	assert_same(abilities.frost_lance, _config)
	assert_eq(abilities.validate(), [] as Array[String])
	assert_eq(abilities.get_ability_tags()[DungeonAbility.Id.FROST_LANCE], _config.traits.tags)
	assert_same(abilities.get_start_spell_def(DungeonAbility.Id.FROST_LANCE), _config)


func test_the_start_values_of_the_prd() -> void:
	assert_eq(_config.base_damage_factor, 2.2)
	assert_eq(_config.base_cooldown_ms, 1400.0)
	assert_eq(_config.projectile_speed_px, 420.0)
	assert_eq(_config.pierce_count, 2)
	assert_eq(_config.chill_factor, 2.0)
	assert_eq(_config.shatter_damage_percent, 60.0)
	assert_eq(_config.shatter_radius_px, 120.0)


func test_it_is_a_frost_projectile() -> void:
	assert_eq(_config.traits.tags, AbilityTag.Tag.PROJECTILE | AbilityTag.Tag.FROST)
	assert_eq(_config.traits.get_element(), Element.Kind.FROST)


func test_broken_values_are_reported() -> void:
	var broken := _config.duplicate_deep() as FrostLanceConfig
	broken.pierce_count = -1
	broken.chill_factor = 0.0
	broken.shatter_damage_percent = 0.0
	broken.shatter_radius_px = 0.0
	broken.traits.tags = AbilityTag.Tag.FROST

	var problems := " ".join(broken.validate())

	for field: String in [
		"pierce_count", "chill_factor", "shatter_damage_percent", "shatter_radius_px", "Projektil"
	]:
		assert_string_contains(problems, field)
