extends GutTest

# Zur Verweisprüfung der Fähigkeits-Config gibt es in der Referenz keinen Test; alle Tests sind
# neu: die Prüfungen von `DungeonAbilitiesConfig.validate()` (Regel 8) an einer kleinen, gültigen
# Config, die ein Test gezielt kaputt macht. Die Werte der echten `.tres` prüft
# `test_dungeon_abilities_config.gd`.

const FIREWAVE_PATH: String = "res://src/config/dungeon/firewave_config.tres"
const FLAME_CLOAK_PATH: String = "res://src/config/dungeon/flame_cloak_config.tres"
const METEOR_SHOWER_PATH: String = "res://src/config/dungeon/meteor_shower_config.tres"
const CHAIN_LIGHTNING_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const PULSE_PATH: String = "res://src/config/dungeon/pulse_config.tres"
const FROST_LANCE_PATH: String = "res://src/config/dungeon/frost_lance_config.tres"
const EMBER_BEAM_PATH: String = "res://src/config/dungeon/ember_beam_config.tres"
const EMBER_SPIRITS_PATH: String = "res://src/config/dungeon/ember_spirits_config.tres"
const RUNE_MINE_PATH: String = "res://src/config/dungeon/rune_mine_config.tres"


func _build_option(option_id: String, required_id: String = "") -> AbilityUpgradeOption:
	return AbilityStatsFixture.build_option(
		option_id,
		AbilityUpgradeOption.Scope.FIREBALL,
		AbilityStatsFixture.build_piercing(),
		0,
		required_id
	)


func _build_config() -> DungeonAbilitiesConfig:
	var config := DungeonAbilitiesConfig.new()
	config.fireball = AbilityStatsFixture.build_fireball()
	config.firewave = load(FIREWAVE_PATH) as FirewaveConfig
	config.flame_cloak = load(FLAME_CLOAK_PATH) as FlameCloakConfig
	config.meteor_shower = load(METEOR_SHOWER_PATH) as MeteorShowerConfig
	config.firestorm = FirestormConfig.new()
	config.ember_quake = EmberQuakeConfig.new()
	config.world_blaze = WorldBlazeConfig.new()
	config.chain_lightning = load(CHAIN_LIGHTNING_PATH) as ChainLightningConfig
	config.pulse = load(PULSE_PATH) as PulseConfig
	config.frost_lance = load(FROST_LANCE_PATH) as FrostLanceConfig
	config.ember_beam = load(EMBER_BEAM_PATH) as EmberBeamConfig
	config.ember_spirits = load(EMBER_SPIRITS_PATH) as EmberSpiritsConfig
	config.rune_mine = load(RUNE_MINE_PATH) as RuneMineConfig
	config.upgrades = [_build_option("a"), _build_option("b", "a")] as Array[AbilityUpgradeOption]
	return config


func _problems_of(config: DungeonAbilitiesConfig) -> String:
	return " ".join(config.validate())


func test_a_small_valid_config_has_no_problems() -> void:
	assert_eq(_build_config().validate(), [] as Array[String])


func test_a_fresh_config_is_invalid() -> void:
	assert_false(DungeonAbilitiesConfig.new().validate().is_empty())


func test_a_missing_ability_config_is_reported_by_name() -> void:
	for property_name: String in [
		"fireball",
		"firewave",
		"flame_cloak",
		"meteor_shower",
		"firestorm",
		"ember_quake",
		"world_blaze",
		"chain_lightning",
		"pulse"
	]:
		var config := _build_config()
		config.set(property_name, null)

		assert_string_contains(_problems_of(config), "%s fehlt" % property_name)


func test_a_problem_of_an_ability_config_is_reported_with_its_name() -> void:
	var config := _build_config()
	config.fireball.base_cooldown_ms = 0.0

	assert_string_contains(_problems_of(config), "fireball: base_cooldown_ms")


func test_a_problem_of_an_option_is_reported_with_its_id() -> void:
	var config := _build_config()
	config.upgrades[1].label = ""

	assert_string_contains(_problems_of(config), 'Option "b": label')


func test_a_missing_option_entry_is_reported() -> void:
	var config := _build_config()
	config.upgrades = [null] as Array[AbilityUpgradeOption]

	assert_string_contains(_problems_of(config), "upgrades[0]")


func test_a_duplicate_option_id_is_reported() -> void:
	var config := _build_config()
	config.upgrades = [_build_option("a"), _build_option("a")] as Array[AbilityUpgradeOption]

	assert_string_contains(_problems_of(config), 'doppelte Option-ID "a"')


func test_a_requirement_on_an_unknown_option_is_reported() -> void:
	var config := _build_config()
	config.upgrades = [_build_option("a", "does_not_exist")] as Array[AbilityUpgradeOption]

	assert_string_contains(_problems_of(config), 'Option "a": requires_upgrade_id "does_not_exist"')


func test_get_upgrade_finds_an_option_by_id_and_gives_null_for_an_unknown_one() -> void:
	var config := _build_config()

	assert_same(config.get_upgrade("b"), config.upgrades[1])
	assert_null(config.get_upgrade("does_not_exist"))


func test_a_wrong_scope_or_effect_does_not_stop_the_check_of_the_other_options() -> void:
	var config := _build_config()
	config.upgrades[0].effect = null
	config.upgrades[1].label = ""

	var problems := _problems_of(config)

	assert_string_contains(problems, 'Option "a": effect')
	assert_string_contains(problems, 'Option "b": label')


func test_a_fusion_requirement_that_names_no_option_is_rejected() -> void:
	var abilities := DungeonContentFixture.build_abilities()
	var fusion := abilities.upgrades[0]
	fusion.rarity = UpgradeRarity.Rarity.FUSION
	fusion.fusion_requires_ids = PackedStringArray(["gibt_es_nicht"])

	assert_string_contains(" ".join(abilities.validate()), "gibt_es_nicht")


func test_a_transformation_must_name_an_option_with_stages() -> void:
	var config := _build_config()
	config.upgrades.append(UpgradeRollFixture.transformation("t_unknown", "missing"))
	config.upgrades.append(UpgradeRollFixture.transformation("t_unlimited", "a"))

	var problems := _problems_of(config)

	assert_string_contains(problems, 'transforms_option_id "missing" nennt keine Option')
	assert_string_contains(problems, 'transforms_option_id "a" hat keine Maximalstufe')


func test_a_transformation_of_an_option_with_stages_is_valid() -> void:
	var config := _build_config()
	config.upgrades[0].max_picks_per_run = 5
	var transformation := UpgradeRollFixture.transformation("t_ok", "a")
	transformation.effect.set("percent", 5.0)
	config.upgrades.append(transformation)

	assert_eq(config.validate(), [] as Array[String])
