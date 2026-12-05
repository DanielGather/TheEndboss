extends GutTest

# Neu, ohne Vorbild in TheIdle: die Fähigkeitenleiste unten im Boss-Kampf. Die Plätze von links nach
# rechts: Linksklick (Feuerball), Rechtsklick (frei), Leertaste (Blink), 1, 2, 3 (frei). Die Tasten
# stehen in der InputMap (Regel 3), die Config nennt nur die Actions.
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft.

const CONFIG_DIRECTORY: String = "res://src/config"
const ABILITY_BAR_CONFIG_PATH: String = "res://src/config/ability_bar_config.tres"
const DUNGEON_BAR_CONFIG_PATH: String = "res://src/config/dungeon/dungeon_ability_bar_config.tres"


func _slot(
	action: StringName, ability: AbilityBarSlotDef.Ability, placeholder_text: String = "x"
) -> AbilityBarSlotDef:
	var slot := AbilityBarSlotDef.new()
	slot.action = action
	slot.ability = ability
	slot.placeholder_text = placeholder_text
	return slot


func _valid_config() -> AbilityBarConfig:
	var config := AbilityBarConfig.new()
	config.slots = [
		_slot(&"fire", AbilityBarSlotDef.Ability.START_SPELL),
		_slot(&"ability_1", AbilityBarSlotDef.Ability.NONE),
	]
	return config


func _problems_of(config: AbilityBarConfig) -> String:
	return " ".join(config.validate())


func test_all_ability_bar_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, AbilityBarConfig)

	assert_gt(all_configs.size(), 0, "Keine AbilityBarConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as AbilityBarConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_bar_has_start_spell_bound_spell_blink_and_three_free_slots_in_order() -> void:
	var config := load(ABILITY_BAR_CONFIG_PATH) as AbilityBarConfig
	var actions: Array[StringName] = []
	var abilities: Array[AbilityBarSlotDef.Ability] = []
	for slot in config.slots:
		actions.append(slot.action)
		abilities.append(slot.ability)

	assert_eq(
		actions,
		(
			[&"fire", &"ability_secondary", &"blink", &"ability_1", &"ability_2", &"ability_3"]
			as Array[StringName]
		)
	)
	assert_eq(
		abilities,
		(
			[
				AbilityBarSlotDef.Ability.START_SPELL,
				AbilityBarSlotDef.Ability.BOUND_SPELL,
				AbilityBarSlotDef.Ability.BLINK,
				AbilityBarSlotDef.Ability.NONE,
				AbilityBarSlotDef.Ability.NONE,
				AbilityBarSlotDef.Ability.NONE,
			]
			as Array[AbilityBarSlotDef.Ability]
		)
	)


func test_every_action_of_the_real_bar_exists_in_the_input_map() -> void:
	var config := load(ABILITY_BAR_CONFIG_PATH) as AbilityBarConfig

	for slot in config.slots:
		assert_true(InputMap.has_action(slot.action), "Action %s fehlt" % slot.action)


func test_the_fireball_shows_a_picture_of_the_fireball_sheet() -> void:
	var config := load(ABILITY_BAR_CONFIG_PATH) as AbilityBarConfig
	var fireball_icon := config.slots[0].icon as AtlasTexture

	assert_not_null(fireball_icon)
	assert_eq(
		fireball_icon.atlas.resource_path, "res://assets/charakter/wizard/Wizard_Fireball.png"
	)
	# Der Ausschnitt liegt im ersten Bild (0 bis 100 px) des Sheets.
	assert_true(Rect2(0, 0, 100, 100).encloses(fireball_icon.region), str(fireball_icon.region))


func test_the_config_has_no_key_and_no_cooldown_value() -> void:
	# Regel 3: Die Tasten stehen in der InputMap; Regel 9: Die Abklingzeit kommt aus der Fähigkeit.
	var config := AbilityBarConfig.new()
	var slot := AbilityBarSlotDef.new()

	for property_name: String in ["key", "keys", "base_cooldown_s", "cooldown_reduction"]:
		assert_false(
			property_name in config, "AbilityBarConfig darf %s nicht kennen" % property_name
		)
		assert_false(
			property_name in slot, "AbilityBarSlotDef darf %s nicht kennen" % property_name
		)


func test_a_small_valid_config_is_valid() -> void:
	assert_eq(_valid_config().validate(), [] as Array[String])


func test_a_bar_needs_slots() -> void:
	var config := _valid_config()
	config.slots = []

	assert_string_contains(_problems_of(config), "slots")


func test_an_action_may_stand_on_only_one_slot() -> void:
	var config := _valid_config()
	config.slots.append(_slot(&"fire", AbilityBarSlotDef.Ability.BLINK))

	assert_string_contains(_problems_of(config), "fire")


func test_an_ability_may_stand_on_only_one_slot_but_free_slots_may_repeat() -> void:
	var config := _valid_config()
	config.slots.append(_slot(&"ability_2", AbilityBarSlotDef.Ability.NONE))
	assert_eq(config.validate(), [] as Array[String], "zwei freie Plätze")

	config.slots.append(_slot(&"blink", AbilityBarSlotDef.Ability.START_SPELL))
	assert_string_contains(_problems_of(config), "START_SPELL")


func test_a_slot_needs_an_action() -> void:
	var config := _valid_config()
	config.slots.append(_slot(&"", AbilityBarSlotDef.Ability.NONE))

	assert_string_contains(_problems_of(config), "action")


func test_an_ability_needs_a_picture_or_a_placeholder_but_a_free_slot_does_not() -> void:
	var config := _valid_config()
	config.slots.append(_slot(&"blink", AbilityBarSlotDef.Ability.BLINK, " "))

	assert_string_contains(_problems_of(config), "placeholder_text")
	config.slots[2].placeholder_text = "»"
	config.slots.append(_slot(&"ability_3", AbilityBarSlotDef.Ability.NONE, ""))
	assert_eq(config.validate(), [] as Array[String])


func test_the_sizes_must_fit() -> void:
	var config := _valid_config()
	config.slot_size_px = 0
	assert_string_contains(_problems_of(config), "slot_size_px")

	config.slot_size_px = 48
	config.icon_size_px = 49
	assert_string_contains(_problems_of(config), "icon_size_px")

	config.icon_size_px = 48
	assert_eq(config.validate(), [] as Array[String], "Symbol so groß wie der Platz")


func test_the_alpha_of_a_free_slot_lies_between_0_and_1() -> void:
	for invalid_alpha: float in [-0.1, 1.1, NAN]:
		var config := _valid_config()
		config.empty_slot_alpha = invalid_alpha
		assert_string_contains(_problems_of(config), "empty_slot_alpha", str(invalid_alpha))


func test_the_threshold_for_the_remaining_time_is_finite_and_not_negative() -> void:
	for invalid_threshold: float in [-1.0, INF, NAN]:
		var config := _valid_config()
		config.min_remaining_text_ms = invalid_threshold
		assert_string_contains(
			_problems_of(config), "min_remaining_text_ms", str(invalid_threshold)
		)


# PRD Kettenblitz/Pulsschlag 4.2, Etappe 5: Kettenblitz und Pulsschlag haben ein eigenes Bild auf
# dem Platz des Start-Zaubers; ein Eintrag für eine Fähigkeit, die kein Start-Zauber ist, ist
# ungültig.
func test_the_new_start_spells_have_a_picture() -> void:
	var config := load(ABILITY_BAR_CONFIG_PATH) as AbilityBarConfig

	assert_not_null(config.start_spell_icons.get(DungeonAbility.Id.CHAIN_LIGHTNING))
	assert_not_null(config.start_spell_icons.get(DungeonAbility.Id.PULSE))
	var wrong := _valid_config()
	wrong.start_spell_icons = {
		DungeonAbility.Id.FIREWAVE: config.start_spell_icons[DungeonAbility.Id.PULSE]
	}
	assert_string_contains(_problems_of(wrong), "start_spell_icons")


# PRD Zauber, Auslöser, Runenwörter 5.1, Etappe 12: Beide Leisten (Boss-Kampf und Dungeon) haben
# einen Platz für den gebundenen Zauber und ein Bild für jeden der sieben Zauber; im Dungeon ist er
# ausgeblendet, solange es keinen gebundenen Zauber gibt.
func test_both_bars_show_every_start_spell_on_the_bound_slot() -> void:
	for path: String in [ABILITY_BAR_CONFIG_PATH, DUNGEON_BAR_CONFIG_PATH]:
		var config := load(path) as AbilityBarConfig
		var has_bound_slot := false
		for slot in config.slots:
			if slot.ability == AbilityBarSlotDef.Ability.BOUND_SPELL:
				has_bound_slot = true
				assert_eq(slot.action, &"ability_secondary", path)
		assert_true(has_bound_slot, path)
		for spell_id: DungeonAbility.Id in DungeonAbility.START_SPELL_SOURCES:
			assert_not_null(config.get_spell_icon(spell_id), "%s: %s" % [path, spell_id])
	assert_true((load(DUNGEON_BAR_CONFIG_PATH) as AbilityBarConfig).hide_unused_bound_slot)
	assert_false((load(ABILITY_BAR_CONFIG_PATH) as AbilityBarConfig).hide_unused_bound_slot)


func test_the_flash_of_the_bound_slot_must_be_sensible() -> void:
	var config := _valid_config()
	config.bound_flash_ms = 0.0
	assert_string_contains(_problems_of(config), "bound_flash_ms")
	config = _valid_config()
	config.bound_flash_reduced_factor = 1.5
	assert_string_contains(_problems_of(config), "bound_flash_reduced_factor")
