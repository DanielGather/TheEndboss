extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.2, Etappe 2): die Config des Glutstrahls. Regel 8: die
# echte `.tres` lädt und ist gültig; Startwerte aus der Tabelle in 4.2.

const CONFIG_PATH: String = "res://src/config/dungeon/ember_beam_config.tres"
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _config: EmberBeamConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as EmberBeamConfig


func test_the_config_loads_and_is_valid() -> void:
	assert_not_null(_config)
	assert_eq(_config.validate(), [] as Array[String])


func test_it_hangs_on_the_abilities_of_the_dungeon() -> void:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	assert_same(abilities.ember_beam, _config)
	assert_eq(abilities.validate(), [] as Array[String])
	assert_eq(abilities.get_ability_tags()[DungeonAbility.Id.EMBER_BEAM], _config.traits.tags)
	assert_same(abilities.get_start_spell_def(DungeonAbility.Id.EMBER_BEAM), _config)


func test_the_start_values_of_the_prd() -> void:
	assert_eq(_config.base_damage_factor, 0.22)
	assert_eq(_config.base_cooldown_ms, 150.0, "der Takt")
	assert_eq(_config.base_range_px, 380.0)
	assert_eq(_config.heat_step_ms, 500.0)
	assert_eq(_config.heat_step_percent, 10.0)
	assert_eq(_config.heat_max_percent, 100.0)
	assert_eq(_config.move_slow_percent, 20.0)
	assert_almost_eq(_config.get_move_speed_factor(), 0.8, 0.0001)


func test_it_is_a_fire_channel() -> void:
	assert_eq(_config.traits.tags, AbilityTag.Tag.FIRE | AbilityTag.Tag.CHANNEL)
	assert_eq(_config.traits.get_element(), Element.Kind.FIRE)


func test_broken_values_are_reported() -> void:
	var broken := _config.duplicate_deep() as EmberBeamConfig
	broken.heat_step_ms = 0.0
	broken.heat_max_percent = 5.0
	broken.move_slow_percent = 100.0
	broken.arena_range_px = 0.0
	broken.aim_width_px = -1.0
	broken.look.split_width_share = 0.0
	broken.traits.tags = AbilityTag.Tag.FIRE

	var problems := " ".join(broken.validate())

	for field: String in [
		"heat_step_ms",
		"heat_max_percent",
		"move_slow_percent",
		"arena_range_px",
		"aim_width_px",
		"look: split_width_share",
		"Kanal",
	]:
		assert_string_contains(problems, field)
