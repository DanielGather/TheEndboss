extends GutTest

# Neu (PRD Damage-Meter A5, Regel 14, Etappe 5): Der Balken einer Zeile hat die Akzentfarbe ihrer
# Quelle. Start-Zauber nehmen die Farbe ihrer Fertigkeits-Rune, Glutbeben und Weltenbrand die ihrer
# Config, Todesfunke die der Unterstützungs-Rune, Gewitterzelle die des Runenworts; alle anderen die
# Farbe aus der Meter-Config. Geprüft mit den echten Inhalten: Jede Zeile bekommt eine Farbe, keine
# mit eigener Akzentfarbe fällt auf einen Standard zurück.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const CONFIG_PATH: String = "res://src/config/damage_meter/damage_meter_config.tres"

var _content: GameContent
var _config: DamageMeterConfig


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent
	_config = load(CONFIG_PATH) as DamageMeterConfig


func _color(owner_id: StringName) -> Color:
	return DamageMeterColors.for_owner(owner_id, _config, _content)


func test_every_start_spell_takes_the_color_of_its_skill_rune() -> void:
	for rune in _content.runes.skill_runes:
		var owner_id := DamageMeterSource.owner_of_ability(rune.ability_id)

		assert_eq(_color(owner_id), rune.accent_color, str(owner_id))


func test_ember_quake_and_world_blaze_take_the_color_of_their_config() -> void:
	var abilities := _content.dungeon.abilities

	assert_eq(_color(DamageMeterSource.OWNER_EMBER_QUAKE), abilities.ember_quake.accent_color)
	assert_eq(_color(DamageMeterSource.OWNER_WORLD_BLAZE), abilities.world_blaze.accent_color)


func test_death_spark_and_storm_cell_take_the_color_of_their_rune_and_word() -> void:
	var death_spark := _content.runes.get_support_rune(DamageMeterSource.OWNER_DEATH_SPARK)
	var storm_cell := _content.runes.words.get_word(DamageMeterSource.OWNER_STORM_CELL)

	assert_eq(_color(DamageMeterSource.OWNER_DEATH_SPARK), death_spark.accent_color)
	assert_eq(_color(DamageMeterSource.OWNER_STORM_CELL), storm_cell.accent_color)


func test_owners_with_own_accent_never_fall_back_to_a_default() -> void:
	for owner_id in DamageMeterConfig.OWNERS_WITH_OWN_ACCENT:
		var color := _color(owner_id)

		assert_ne(color, Color.WHITE, str(owner_id))
		assert_ne(color, _config.owner_colors[DamageMeterSource.OWNER_OTHER], str(owner_id))


func test_every_other_owner_takes_the_color_of_the_meter_config() -> void:
	for owner_id in DamageMeterSource.ALL_OWNERS:
		if DamageMeterConfig.OWNERS_WITH_OWN_ACCENT.has(owner_id):
			continue

		assert_eq(_color(owner_id), _config.owner_colors[owner_id], str(owner_id))


func test_without_content_the_meter_color_of_other_is_used() -> void:
	var color := DamageMeterColors.for_owner(DamageMeterSource.OWNER_FIREBALL, _config, null)

	assert_eq(color, _config.owner_colors[DamageMeterSource.OWNER_OTHER])
