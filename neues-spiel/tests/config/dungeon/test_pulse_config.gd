extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 5.2, Etappe 4): die Config des Pulsschlags. Regel 8: die echte
# `.tres` lädt und ist gültig; Startwerte aus der Tabelle in 5.2.

const CONFIG_PATH: String = "res://src/config/dungeon/pulse_config.tres"
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _config: PulseConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as PulseConfig


func test_the_config_loads_and_is_valid() -> void:
	assert_not_null(_config)
	assert_eq(_config.validate(), [] as Array[String])


func test_it_hangs_on_the_abilities_of_the_dungeon() -> void:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	assert_same(abilities.pulse, _config)
	assert_eq(abilities.validate(), [] as Array[String])
	assert_eq(abilities.get_ability_tags()[DungeonAbility.Id.PULSE], _config.traits.tags)


func test_the_start_values_of_the_prd() -> void:
	assert_eq(_config.base_damage_factor, 1.3)
	assert_eq(_config.base_cooldown_ms, 1100.0)
	assert_eq(_config.base_radius_px, 150.0)
	assert_eq(_config.edge_damage_percent, 50.0)
	assert_eq(_config.projectile_speed_px, 0.0)


func test_it_is_fire_and_area_but_no_projectile() -> void:
	assert_eq(_config.traits.tags, AbilityTag.Tag.FIRE | AbilityTag.Tag.AREA)
	assert_eq(_config.traits.get_element(), Element.Kind.FIRE)
	assert_false(_config.traits.can_receive_extra_projectiles)


func test_broken_values_are_reported() -> void:
	var broken := _config.duplicate_deep() as PulseConfig
	broken.base_radius_px = 0.0
	broken.edge_damage_percent = 0.0
	broken.traits.tags = AbilityTag.Tag.FIRE

	var problems := " ".join(broken.validate())

	for field: String in ["base_radius_px", "edge_damage_percent", "Fläche"]:
		assert_string_contains(problems, field)
	broken.edge_damage_percent = 120.0
	assert_string_contains(" ".join(broken.validate()), "höchstens 100")


# Etappe 10: Die Farbe der Strudel-Striche steht in der Config (Regel 8) und wird geprüft.
func test_the_vortex_colour_blend_is_checked() -> void:
	var look := PulseLook.new()
	assert_eq(look.validate(), [] as Array[String])

	look.vortex_core_blend = 1.5

	assert_string_contains(" ".join(look.validate()), "vortex_core_blend")
