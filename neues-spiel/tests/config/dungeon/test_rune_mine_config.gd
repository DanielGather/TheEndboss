extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.4, Etappe 4): die Config der Runenmine. Regel 8: die
# echte `.tres` lädt und ist gültig; Startwerte aus der Tabelle in 4.4.

const CONFIG_PATH: String = "res://src/config/dungeon/rune_mine_config.tres"
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _config: RuneMineConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as RuneMineConfig


func test_the_config_loads_and_is_valid() -> void:
	assert_not_null(_config)
	assert_eq(_config.validate(), [] as Array[String])


func test_it_hangs_on_the_abilities_of_the_dungeon() -> void:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	assert_same(abilities.rune_mine, _config)
	assert_eq(abilities.validate(), [] as Array[String])
	assert_eq(abilities.get_ability_tags()[DungeonAbility.Id.RUNE_MINE], _config.traits.tags)
	assert_same(abilities.get_start_spell_def(DungeonAbility.Id.RUNE_MINE), _config)


func test_the_start_values_of_the_prd() -> void:
	assert_eq(_config.base_cooldown_ms, 1600.0, "alle 1600 ms eine Mine")
	assert_eq(_config.max_mines, 6)
	assert_eq(_config.base_range_px, 350.0, "Wurfweite im Boss-Kampf")
	assert_eq(_config.arm_ms, 400.0)
	assert_eq(_config.arena_fuse_ms, 4000.0)
	assert_eq(_config.base_damage_factor, 2.5)
	assert_eq(_config.explosion_radius_px, 110.0)


func test_it_is_a_fire_area_trap() -> void:
	assert_eq(_config.traits.tags, AbilityTag.Tag.FIRE | AbilityTag.Tag.AREA | AbilityTag.Tag.TRAP)
	assert_eq(_config.traits.get_element(), Element.Kind.FIRE)
	assert_eq(_config.traits.lifesteal_coefficient, 1.0, "Lebensraub wie bei jedem Treffer")


func test_broken_values_are_reported() -> void:
	var broken := _config.duplicate_deep() as RuneMineConfig
	broken.max_mines = 0
	broken.arm_ms = -1.0
	broken.explosion_radius_px = 0.0
	broken.trigger_radius_px = 0.0
	broken.look.glyph_radius_px = 0.0
	broken.look.explosion_ms = 0.0
	broken.traits.tags = AbilityTag.Tag.FIRE

	var problems := " ".join(broken.validate())

	for field: String in [
		"max_mines",
		"arm_ms",
		"explosion_radius_px",
		"trigger_radius_px",
		"look: glyph_radius_px",
		"look: explosion_ms",
		"Falle",
	]:
		assert_string_contains(problems, field)


func test_the_fuse_must_outlast_the_arming() -> void:
	var broken := _config.duplicate_deep() as RuneMineConfig
	broken.arena_fuse_ms = broken.arm_ms

	assert_string_contains(" ".join(broken.validate()), "arena_fuse_ms")
