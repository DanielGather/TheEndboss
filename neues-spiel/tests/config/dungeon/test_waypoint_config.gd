extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 10, Etappe A7): Die Wegmarken-Config prüft sich selbst
# (Regel 8) und hat die Startwerte des PRD: Wegmarken auf Level 10, 20, 30, 40, 50 (Pfade,
# Schlüsselsteine, dreimal Pakte), drei Optionen, Vielseitigkeit als Füll-Option.

const PATH: String = "res://src/config/dungeon/waypoint_config.tres"

var _config: WaypointConfig


func before_all() -> void:
	_config = load(PATH) as WaypointConfig


func test_the_config_is_valid() -> void:
	assert_eq(_config.validate(), [] as Array[String])


func test_the_real_dungeon_content_has_the_waypoints() -> void:
	var content := load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent
	assert_eq(content.waypoints, _config)


func test_the_stages_follow_the_prd() -> void:
	var levels: Array[int] = []
	var kinds: Array[WaypointOption.Kind] = []
	for stage in _config.stages:
		levels.append(stage.level)
		kinds.append(stage.kind)
	assert_eq(levels, [10, 20, 30, 40, 50] as Array[int])
	assert_eq(
		kinds,
		(
			[
				WaypointOption.Kind.PATH,
				WaypointOption.Kind.KEYSTONE,
				WaypointOption.Kind.PACT,
				WaypointOption.Kind.PACT,
				WaypointOption.Kind.PACT,
			]
			as Array[WaypointOption.Kind]
		)
	)
	assert_eq(_config.choice_count, 3)
	assert_eq(_config.get_stage(20).kind, WaypointOption.Kind.KEYSTONE)
	assert_null(_config.get_stage(15))


func test_every_option_is_a_waypoint_and_none_is_in_the_card_pool() -> void:
	var abilities := (
		load("res://src/config/dungeon/dungeon_abilities.tres") as DungeonAbilitiesConfig
	)
	for option in _config.get_all_options():
		assert_eq(option.rarity, UpgradeRarity.Rarity.WAYPOINT, option.id)
		assert_null(abilities.get_upgrade(option.id), "nicht im Kartenpool: %s" % option.id)


func test_versatility_fills_with_ten_percent_damage_and_five_percent_cooldown() -> void:
	var tally := AbilityEffectTally.new()

	_config.filler.effect.accumulate_into(tally)

	assert_eq(_config.filler.waypoint_kind, WaypointOption.Kind.FILLER)
	assert_almost_eq(tally.get_damage_factor(0.0), 1.1, 0.0001)
	assert_almost_eq(tally.cooldown_multiplier, 0.95, 0.0001)


func test_a_broken_config_names_its_problems() -> void:
	var broken := _config.duplicate() as WaypointConfig
	broken.stages = [_config.stages[1], _config.stages[0]] as Array[WaypointStageDef]
	broken.filler = null
	broken.slow_motion_scale = 0.0

	var problems := broken.validate()

	assert_true(problems.any(func(text: String) -> bool: return text.contains("steigen")))
	assert_true(problems.has("filler fehlt."))
	assert_true(problems.any(func(text: String) -> bool: return text.contains("slow_motion")))
