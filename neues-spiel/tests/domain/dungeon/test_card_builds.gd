extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen, Etappe A1): Build mit wirksamen Tags, neue
# Voraussetzungen der Karten, Resonanz, Mehr-Topf, Plätze der Auswahl und Kartennamen je Element.
# Erwartete Werte aus den Regeln des PRDs nachgerechnet (Resonanz 0,25 je Treffer bis × 2,
# Mehr-Topf multipliziert).

const P: int = AbilityTag.Tag.PROJECTILE
const F: int = AbilityTag.Tag.FIRE
const L: int = AbilityTag.Tag.LIGHTNING
const C: int = AbilityTag.Tag.CHAIN
const A: int = AbilityTag.Tag.AREA

var _pool: UpgradePoolConfig = UpgradePoolConfig.new()
var _abilities: DungeonAbilitiesConfig = (
	load("res://src/config/dungeon/dungeon_abilities.tres") as DungeonAbilitiesConfig
)


func _state(
	options: Array[AbilityUpgradeOption],
	start_spell: DungeonAbility.Id = DungeonAbility.Id.FIREBALL,
	converted: Element.Kind = Element.Kind.NONE
) -> RunUpgradeState:
	var state := RunUpgradeState.new()
	state.configure(
		options,
		_abilities.get_ability_tags(),
		start_spell,
		converted,
		_abilities.get_ability_stat_keys()
	)
	return state


func _card(option_id: String, pool: AbilityUpgradeOption.CardPool) -> AbilityUpgradeOption:
	var made := UpgradeRollFixture.option(option_id)
	made.card_pool = pool
	return made


func _drawable(option: AbilityUpgradeOption, state: RunUpgradeState) -> bool:
	return UpgradeRoller.is_drawable(option, state, _pool)


# --- Build ---------------------------------------------------------------------------------------


func test_the_build_has_the_tags_of_the_start_spell() -> void:
	var state := _state([])

	assert_eq(state.build.get_start_tags() & (P | F), P | F)
	assert_eq(state.build.get_start_element(), Element.Kind.FIRE)
	assert_eq(state.build.get_element_count(), 1)


func test_a_change_rune_replaces_the_element_of_the_start_spell() -> void:
	var state := _state([], DungeonAbility.Id.FIREBALL, Element.Kind.LIGHTNING)

	assert_eq(state.build.get_start_tags() & F, 0, "kein Feuer mehr")
	assert_eq(state.build.get_start_tags() & L, L)
	assert_eq(state.build.get_start_element(), Element.Kind.LIGHTNING)


func test_added_tags_count_for_the_ability() -> void:
	var build := RunBuild.create(
		{DungeonAbility.Id.FIREBALL: P | F}, {}, DungeonAbility.Id.FIREBALL
	)

	build.add_tags(DungeonAbility.Id.FIREBALL, A)

	assert_eq(build.get_tags(DungeonAbility.Id.FIREBALL), P | F | A)
	assert_eq(build.get_active_tags(), P | F | A)


func test_a_card_element_counts_as_a_second_element() -> void:
	var build := RunBuild.create(
		{DungeonAbility.Id.FIREBALL: P | F}, {}, DungeonAbility.Id.FIREBALL
	)

	build.add_card_element(Element.Kind.LIGHTNING)

	assert_eq(build.get_element_count(), 2)


func test_the_stat_keys_come_from_the_active_abilities() -> void:
	var build := (
		RunBuild
		. create(
			{},
			{
				DungeonAbility.Id.FIREBALL: AbilityStatKey.Key.PROJECTILE_COUNT,
				DungeonAbility.Id.FIREWAVE: AbilityStatKey.Key.AREA_RADIUS,
			},
			DungeonAbility.Id.FIREBALL
		)
	)

	assert_true(build.has_stat_keys(AbilityStatKey.Key.PROJECTILE_COUNT))
	assert_false(build.has_stat_keys(AbilityStatKey.Key.AREA_RADIUS), "Feuerwelle nicht aktiv")
	assert_true(build.has_stat_keys(0), "0 = keine Voraussetzung")
	build.activate(DungeonAbility.Id.FIREWAVE)
	assert_true(build.has_stat_keys(AbilityStatKey.Key.AREA_RADIUS))


func test_the_real_configs_give_the_fireball_projectiles_and_the_chain_jumps() -> void:
	var keys := _abilities.get_ability_stat_keys()

	assert_true(
		AbilityStatKey.matches_any(
			keys[DungeonAbility.Id.FIREBALL], AbilityStatKey.Key.PROJECTILE_COUNT
		)
	)
	assert_true(
		AbilityStatKey.matches_any(
			keys[DungeonAbility.Id.CHAIN_LIGHTNING], AbilityStatKey.Key.CHAIN_JUMPS
		)
	)
	assert_false(
		AbilityStatKey.matches_any(
			keys[DungeonAbility.Id.CHAIN_LIGHTNING], AbilityStatKey.Key.PROJECTILE_COUNT
		)
	)


# --- Voraussetzungen -----------------------------------------------------------------------------


func test_required_all_tags_need_every_tag() -> void:
	var card := UpgradeRollFixture.option("fire_projectile")
	card.required_all_tags = P | F

	assert_true(_drawable(card, _state([card])))
	assert_false(_drawable(card, _state([card], DungeonAbility.Id.FIREBALL, Element.Kind.FROST)))


func test_excluded_tags_block_the_card() -> void:
	var card := UpgradeRollFixture.option("no_fire")
	card.excluded_tags = F

	assert_false(_drawable(card, _state([card])))
	assert_true(_drawable(card, _state([card], DungeonAbility.Id.CHAIN_LIGHTNING)))


func test_required_stat_keys_need_an_active_ability_with_that_key() -> void:
	var card := UpgradeRollFixture.option("more_jumps")
	card.required_stat_keys = AbilityStatKey.Key.CHAIN_JUMPS

	assert_false(_drawable(card, _state([card])))
	assert_true(_drawable(card, _state([card], DungeonAbility.Id.CHAIN_LIGHTNING)))


func test_required_element_count_needs_that_many_elements() -> void:
	var card := UpgradeRollFixture.option("reaction")
	card.required_element_count = 2
	var state := _state([card])

	assert_false(_drawable(card, state))
	state.build.add_card_element(Element.Kind.LIGHTNING)
	assert_true(_drawable(card, state))


func test_chosen_cards_add_their_tags_to_the_ability() -> void:
	var card := UpgradeRollFixture.option("glow_ring")
	card.scope = AbilityUpgradeOption.Scope.START_SPELL
	card.adds_tags = A
	var state := _state([card])

	state.apply(card)

	assert_eq(state.build.get_start_tags() & A, A)


# --- Resonanz ------------------------------------------------------------------------------------


func test_two_chain_picks_weigh_a_chain_card_one_and_a_half_times() -> void:
	var chain_a := UpgradeRollFixture.option("chain_a")
	chain_a.required_tags = C
	var chain_b := UpgradeRollFixture.option("chain_b")
	chain_b.required_tags = C
	var chain_c := UpgradeRollFixture.option("chain_c")
	chain_c.required_tags = C
	var options: Array[AbilityUpgradeOption] = [chain_a, chain_b, chain_c]
	var state := _state(options, DungeonAbility.Id.CHAIN_LIGHTNING)
	state.apply(chain_a)
	state.apply(chain_b)

	var resonance := CardResonance.create(state, options, _pool)

	assert_almost_eq(resonance.get_factor(chain_c), 1.5, 0.0001)


func test_the_resonance_stops_at_the_maximum() -> void:
	var options: Array[AbilityUpgradeOption] = []
	for index in 6:
		var chain_card := UpgradeRollFixture.option("chain_%d" % index)
		chain_card.required_tags = C
		options.append(chain_card)
	var state := _state(options, DungeonAbility.Id.CHAIN_LIGHTNING)
	for index in 5:
		state.apply(options[index])

	var resonance := CardResonance.create(state, options, _pool)

	assert_almost_eq(resonance.get_factor(options[5]), _pool.resonance_max_factor, 0.0001)


func test_a_card_without_shared_tags_has_no_resonance() -> void:
	var chain_card := UpgradeRollFixture.option("chain")
	chain_card.required_tags = C
	var plain := UpgradeRollFixture.option("plain")
	var options: Array[AbilityUpgradeOption] = [chain_card, plain]
	var state := _state(options, DungeonAbility.Id.CHAIN_LIGHTNING)
	state.apply(chain_card)

	assert_eq(CardResonance.create(state, options, _pool).get_factor(plain), 1.0)


# --- Mehr-Topf -----------------------------------------------------------------------------------


func test_more_damage_multiplies_and_increased_damage_adds() -> void:
	var tally := AbilityEffectTally.new()
	tally.add_damage_bonus(10.0)
	tally.add_damage_bonus(20.0)
	tally.add_more_damage(30.0)
	tally.add_more_damage(40.0)

	# (1 + 0,10 + 0,20) × 1,3 × 1,4 = 1,3 × 1,82
	assert_almost_eq(tally.more_damage_factor, 1.82, 0.0001)
	assert_almost_eq(tally.get_damage_factor(), 1.3 * 1.82, 0.0001)


func test_the_more_damage_pot_has_an_upper_limit() -> void:
	var tally := AbilityEffectTally.new()
	var limits := UpgradeLimits.new()
	for index in 10:
		tally.add_more_damage(50.0)

	tally.apply_limits(limits)

	assert_eq(tally.more_damage_factor, limits.max_more_damage_factor)


func test_a_more_damage_effect_fills_the_more_pot() -> void:
	var effect := MoreDamageEffect.new()
	effect.percent = 25.0
	var effects: Array[AbilityUpgradeEffect] = [effect]

	assert_almost_eq(AbilityEffectTally.from_effects(effects).more_damage_factor, 1.25, 0.0001)
	assert_true(effect.validate().is_empty())
