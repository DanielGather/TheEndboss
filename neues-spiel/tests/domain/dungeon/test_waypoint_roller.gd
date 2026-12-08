extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 10.1 und 10.2, Etappe A7): Welche Wegmarke fällig ist
# (auch nach einem Sprung über ihr Level) und was sie anbietet: nur freigeschaltete Optionen ihrer
# Art, die zum Build passen und noch nicht gewählt sind, dazu Vielseitigkeit, wenn es weniger als
# drei sind. Ein gewählter Pfad nimmt Karten ohne seine Tags und ohne Element aus dem Pool und
# verdoppelt die Resonanz seiner Tags. Mit dem echten Inhalt.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const POOL_PATH: String = "res://src/config/dungeon/upgrade_pool_config.tres"
const WAYPOINTS_PATH: String = "res://src/config/dungeon/waypoint_config.tres"

var _abilities: DungeonAbilitiesConfig
var _pool: UpgradePoolConfig
var _config: WaypointConfig
var _rng: RandomNumberGenerator


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig
	_pool = load(POOL_PATH) as UpgradePoolConfig
	_config = load(WAYPOINTS_PATH) as WaypointConfig


func before_each() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = 11


func _state(start_spell: DungeonAbility.Id = DungeonAbility.Id.FIREBALL) -> RunUpgradeState:
	var state := RunUpgradeState.new()
	state.configure(
		_abilities.upgrades,
		_abilities.get_ability_tags(),
		start_spell,
		Element.Kind.NONE,
		_abilities.get_ability_stat_keys()
	)
	state.player_level = 20
	state.waypoints.path_resonance_factor = _config.path_resonance_factor
	return state


func _all_unlocked() -> WaypointContext:
	return WaypointContext.with_all_unlocked(_config.get_all_options())


func _ids(options: Array[WaypointOption]) -> Array[String]:
	var ids: Array[String] = []
	for option in options:
		ids.append(option.id)
	return ids


func test_the_first_unoffered_stage_up_to_the_level_is_due() -> void:
	var state := _state()

	assert_null(WaypointRoller.find_due_stage(_config, state, 9))
	assert_eq(WaypointRoller.find_due_stage(_config, state, 10).level, 10)
	assert_eq(WaypointRoller.find_due_stage(_config, state, 23).level, 10, "nach einem Sprung")
	state.waypoints.mark_offered(10)
	assert_eq(WaypointRoller.find_due_stage(_config, state, 23).level, 20)
	state.waypoints.mark_offered(20)
	assert_null(WaypointRoller.find_due_stage(_config, state, 23))


func test_a_fireball_run_gets_the_storm_archer_and_versatility_fills() -> void:
	var stage := _config.get_stage(10)

	var choices := WaypointRoller.roll(stage, _config, _state(), _all_unlocked(), _rng)

	assert_true(_ids(choices).has("path_storm_archer"))
	assert_eq(choices.back().id, "waypoint_versatility", "füllt den freien Platz")
	assert_lte(choices.size(), _config.choice_count)


func test_a_chain_lightning_run_does_not_get_the_projectile_path() -> void:
	var state := _state(DungeonAbility.Id.CHAIN_LIGHTNING)

	var choices := WaypointRoller.roll(_config.get_stage(10), _config, state, _all_unlocked(), _rng)

	assert_false(_ids(choices).has("path_storm_archer"))


func test_locked_and_already_chosen_options_are_not_offered() -> void:
	var state := _state()
	var locked := WaypointRoller.roll(
		_config.get_stage(10), _config, state, WaypointContext.new(), _rng
	)
	assert_eq(_ids(locked), ["waypoint_versatility"] as Array[String])

	state.waypoints.choose(_config.options[0], state.build)
	var after := WaypointRoller.roll(_config.get_stage(10), _config, state, _all_unlocked(), _rng)
	assert_false(_ids(after).has(_config.options[0].id))


func test_waypoint_effects_count_like_cards_but_not_as_chosen_cards() -> void:
	var state := _state()

	state.waypoints.choose(_config.filler, state.build)

	assert_true(state.get_chosen_effects().has(_config.filler.effect))
	assert_eq(state.get_chosen_ids(), [] as Array[String])
	assert_eq(state.get_legendary_pick_count(), 0)


func test_avatar_works_on_additional_abilities_only() -> void:
	var state := _state()
	var avatar: WaypointOption = null
	for option in _config.options:
		if option.id == "keystone_avatar":
			avatar = option
	state.waypoints.choose(avatar, state.build)

	var all_tags := AbilityStats.ALL_TAGS
	var on_start := state.waypoints.get_effects_for(DungeonAbility.Id.FIREBALL, all_tags)
	var on_cloak := state.waypoints.get_effects_for(DungeonAbility.Id.FLAME_CLOAK, all_tags)
	assert_eq(on_start.size(), 0)
	assert_eq(on_cloak, [avatar.effect] as Array[AbilityUpgradeEffect])


func test_a_path_drops_cards_without_its_tags_or_an_element() -> void:
	var state := _state()
	state.apply(_abilities.get_upgrade("flame_cloak"))
	var drawable_before: Array[String] = []
	for option in _abilities.upgrades:
		if UpgradeRoller.is_drawable(option, state, _pool):
			drawable_before.append(option.id)
	assert_true(drawable_before.has("thick_air"), "Aura-Karte mit Mantel")

	state.waypoints.choose(_config.options[0], state.build)

	assert_false(UpgradeRoller.is_drawable(_abilities.get_upgrade("thick_air"), state, _pool))
	for option_id: String in ["long_burn", "projectile_force"]:
		assert_true(
			UpgradeRoller.is_drawable(_abilities.get_upgrade(option_id), state, _pool), option_id
		)
	for option_id in drawable_before:
		var option := _abilities.get_upgrade(option_id)
		if (option.required_tags | option.required_all_tags) == 0:
			assert_true(UpgradeRoller.is_drawable(option, state, _pool), "allgemein: " + option_id)


func test_a_path_doubles_the_resonance_of_its_tags() -> void:
	var state := _state()
	state.apply(_abilities.get_upgrade("projectile_force"))
	var card := _abilities.get_upgrade("precise_projectiles")
	var before := CardResonance.create(state, _abilities.upgrades, _pool).get_factor(card)

	state.waypoints.choose(_config.options[0], state.build)

	var after := CardResonance.create(state, _abilities.upgrades, _pool).get_factor(card)
	assert_almost_eq(before, 1.0 + _pool.resonance_per_match, 0.0001)
	assert_almost_eq(
		after, minf(_pool.resonance_max_factor, 1.0 + 2.0 * _pool.resonance_per_match), 0.0001
	)


func test_a_path_works_only_on_abilities_with_its_tags() -> void:
	var state := _state()
	var archer: WaypointOption = null
	for option in _config.options:
		if option.id == "path_storm_archer":
			archer = option
	state.waypoints.choose(archer, state.build)

	var projectile := AbilityTag.Tag.PROJECTILE | AbilityTag.Tag.FIRE
	var area := AbilityTag.Tag.AREA | AbilityTag.Tag.FIRE
	var on_ball := state.waypoints.get_effects_for(DungeonAbility.Id.FIREBALL, projectile)
	var on_wave := state.waypoints.get_effects_for(DungeonAbility.Id.FIREWAVE, area)

	assert_has(on_ball, archer.effect)
	assert_does_not_have(on_wave, archer.effect, "die Welle hat keine Geschosse")
