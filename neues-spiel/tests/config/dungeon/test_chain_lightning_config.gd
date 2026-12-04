extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 5.1, Etappe 3): die Config des Kettenblitzes. Regel 8: die echte
# `.tres` lädt und ist gültig; Startwerte aus der Tabelle in 5.1.

const CONFIG_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _config: ChainLightningConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as ChainLightningConfig


func test_the_config_loads_and_is_valid() -> void:
	assert_not_null(_config)
	assert_eq(_config.validate(), [] as Array[String])


func test_it_hangs_on_the_abilities_of_the_dungeon() -> void:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	assert_same(abilities.chain_lightning, _config)
	assert_eq(abilities.validate(), [] as Array[String])
	assert_eq(abilities.get_ability_tags()[DungeonAbility.Id.CHAIN_LIGHTNING], _config.traits.tags)


func test_the_start_values_of_the_prd() -> void:
	assert_eq(_config.base_damage_factor, 0.8)
	assert_eq(_config.base_cooldown_ms, 900.0)
	assert_eq(_config.base_range_px, 520.0)
	assert_eq(_config.projectile_speed_px, 0.0)
	assert_eq(_config.jump_count, 3)
	assert_eq(_config.jump_radius_px, 200.0)
	assert_eq(_config.jump_damage_percent, 75.0)
	assert_eq(_config.aim_width_px, 24.0)
	assert_eq(_config.repeat_damage_percent, 30.0)


func test_it_is_lightning_and_chain_but_no_projectile() -> void:
	assert_eq(_config.traits.tags, AbilityTag.Tag.LIGHTNING | AbilityTag.Tag.CHAIN)
	assert_eq(_config.traits.get_element(), Element.Kind.LIGHTNING)
	assert_false(_config.traits.can_receive_extra_projectiles)


func test_broken_values_are_reported() -> void:
	var broken := _config.duplicate_deep() as ChainLightningConfig
	broken.jump_count = -1
	broken.jump_radius_px = 0.0
	broken.jump_damage_percent = 0.0
	broken.aim_width_px = 0.0
	broken.arena_range_px = 0.0
	broken.repeat_damage_percent = 0.0
	broken.traits.tags = AbilityTag.Tag.LIGHTNING

	var problems := " ".join(broken.validate())

	for field: String in [
		"jump_count",
		"jump_radius_px",
		"jump_damage_percent",
		"aim_width_px",
		"arena_range_px",
		"repeat_damage_percent",
		"Kette"
	]:
		assert_string_contains(problems, field)


func test_the_chain_tag_has_a_name() -> void:
	var ui := RuneUiConfig.new()
	assert_eq(ui.describe_tags(AbilityTag.Tag.CHAIN), "Kette")
	assert_eq(ui.validate(), [] as Array[String])
