extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 8.2 und 8.3, Etappe A6): Wandelkarten und Plasma.
# Glühender Draht nur für einen Feuer-Start-Zauber, Brennender Sturm nur für einen Blitz-Start-
# Zauber, höchstens eine je Lauf. Danach hat der Build zwei Elemente: Plasma kommt, Reinheit
# nicht; das Element des Start-Zaubers bleibt. Die Treffer des Start-Zaubers rechnen 40 % gegen
# die Resistenz des zweiten Elements und legen dessen Zustand mit 40 % Stärke dazu. Mit dem echten
# Inhalt.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const POOL_PATH: String = "res://src/config/dungeon/upgrade_pool_config.tres"
const STATUS_PATH: String = "res://src/config/combat/status_effect_config.tres"

var _abilities: DungeonAbilitiesConfig
var _pool: UpgradePoolConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig
	_pool = load(POOL_PATH) as UpgradePoolConfig


func _state(start_spell: DungeonAbility.Id = DungeonAbility.Id.FIREBALL) -> RunUpgradeState:
	var state := RunUpgradeState.new()
	state.configure(
		_abilities.upgrades,
		_abilities.get_ability_tags(),
		start_spell,
		Element.Kind.NONE,
		_abilities.get_ability_stat_keys()
	)
	state.player_level = 30
	return state


func _drawable(option_id: String, state: RunUpgradeState) -> bool:
	return UpgradeRoller.is_drawable(_abilities.get_upgrade(option_id), state, _pool)


func test_each_shift_card_comes_only_for_its_start_element() -> void:
	var fireball := _state()
	var chain := _state(DungeonAbility.Id.CHAIN_LIGHTNING)

	assert_true(_drawable("glowing_wire", fireball))
	assert_false(_drawable("burning_storm", fireball))
	assert_true(_drawable("burning_storm", chain))
	assert_false(_drawable("glowing_wire", chain))


func test_a_shift_card_brings_a_second_element_and_keeps_the_start_element() -> void:
	for case: Array in [
		[DungeonAbility.Id.FIREBALL, "glowing_wire", Element.Kind.FIRE],
		[DungeonAbility.Id.CHAIN_LIGHTNING, "burning_storm", Element.Kind.LIGHTNING],
	]:
		var state := _state(case[0])
		assert_false(_drawable("plasma", state), "ein Element: kein Plasma")
		assert_true(_drawable("purity", state))

		state.apply(_abilities.get_upgrade(case[1]))

		assert_eq(state.build.get_element_count(), 2, case[1])
		assert_eq(state.build.get_start_element(), case[2], case[1])
		assert_eq(state.build.get_form_element(), case[2], case[1])
		assert_true(_drawable("plasma", state), case[1])
		assert_false(_drawable("purity", state), case[1])
		assert_false(_drawable(case[1], state), "höchstens eine Wandelkarte")


func test_the_second_element_counts_for_cards_of_the_start_spell() -> void:
	var state := _state()

	state.apply(_abilities.get_upgrade("glowing_wire"))

	var tags := state.build.get_start_tags()
	assert_true(AbilityTag.matches_any(tags, Element.get_tag(Element.Kind.LIGHTNING)))
	assert_true(AbilityTag.matches_any(tags, Element.get_tag(Element.Kind.FIRE)))


func _shift_effects(start_source: StringName) -> CardElementEffects:
	var tally := AbilityEffectTally.new()
	_abilities.get_upgrade("glowing_wire").effect.accumulate_into(tally)
	var effects := CardElementEffects.create(null)
	effects.configure(tally.card_element_rules, start_source)
	return effects


func _fire_hit(source: StringName) -> AbilityHit:
	var hit := AbilityHit.create("e1", 100.0)
	hit.element = Element.Kind.FIRE
	hit.source_ability_id = source
	return hit


func test_start_spell_hits_count_forty_percent_against_the_second_resistance() -> void:
	var effects := _shift_effects(AbilityHit.SOURCE_FIREBALL)
	var resistances := ElementResistances.create(0.0, 0.0, 50.0)

	var factor := effects.get_element_factor(_fire_hit(AbilityHit.SOURCE_FIREBALL), resistances)

	assert_almost_eq(factor, 0.6 * 1.0 + 0.4 * 0.5, 0.0001)
	var other_source := effects.get_element_factor(_fire_hit(&"firewave"), resistances)
	assert_almost_eq(other_source, 1.0, 0.0001, "nur der Start-Zauber")


func test_start_spell_hits_also_shock_with_forty_percent_strength() -> void:
	var effects := _shift_effects(AbilityHit.SOURCE_FIREBALL)
	var statuses := load(STATUS_PATH) as StatusEffectConfig
	var full := StatusParams.for_element(statuses, Element.Kind.LIGHTNING, 0.0)

	var second := effects.get_second_status(_fire_hit(AbilityHit.SOURCE_FIREBALL), statuses, 0.0)

	assert_eq(second.element, Element.Kind.LIGHTNING)
	assert_almost_eq(
		second.shock_crit_damage_bonus_percent, full.shock_crit_damage_bonus_percent * 0.4, 0.001
	)
	assert_null(effects.get_second_status(_fire_hit(&"firewave"), statuses, 0.0))
	assert_null(_shift_effects(&"").get_second_status(_fire_hit(&""), statuses, 0.0))


func test_plasma_is_a_legendary_reaction_of_fire_and_lightning() -> void:
	var plasma := _abilities.get_upgrade("plasma")
	var tally := AbilityEffectTally.new()

	plasma.effect.accumulate_into(tally)

	assert_eq(plasma.rarity, UpgradeRarity.Rarity.LEGENDARY)
	assert_eq(plasma.required_element_count, 2)
	assert_eq(tally.card_element_rules.plasma_radius_px, 40.0)
	assert_false(tally.card_element_rules.is_empty())
