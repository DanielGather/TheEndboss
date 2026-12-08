extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 9.2 bis 9.4, Etappe A4): Zauberrang aus Zauberkarten,
# bei Rang 5 genau die drei Entwicklungen des Start-Zaubers, bei Rang 10 die Vollendung der
# gewählten. Ablehnen ist endgültig; Neu würfeln und Verbannen gehen beim Angebot nicht. Mit dem
# echten Inhalt und der echten Pool-Config.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const POOL_PATH: String = "res://src/config/dungeon/upgrade_pool_config.tres"
const FIREBALL_EVOLUTIONS: Array[String] = [
	"fireball_fire_ring", "fireball_salvo", "fireball_sky_fire"
]
const CHAIN_EVOLUTIONS: Array[String] = [
	"chain_ball_lightning", "chain_steady_discharge", "chain_conductor"
]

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
	return state


func _roll(state: RunUpgradeState, seed_value: int = 1) -> Array[String]:
	return UpgradeRollFixture.ids_of(
		UpgradeRoller.roll(state, _abilities.upgrades, _pool, UpgradeRollFixture.seeded(seed_value))
	)


func _has_evolution(cards: Array[String]) -> bool:
	for card_id in cards:
		if _abilities.get_upgrade(card_id).is_evolution():
			return true
	return false


func test_the_pool_config_names_rank_five_and_ten() -> void:
	assert_eq([_pool.evolution_spell_rank, _pool.completion_spell_rank], [5, 10])


func test_spell_cards_and_big_caliber_raise_the_spell_rank_other_cards_do_not() -> void:
	var state := _state()

	state.apply(_abilities.get_upgrade("fireball_twin_shot"))
	state.apply(_abilities.get_upgrade("fireball_twin_shot"))
	state.apply(_abilities.get_upgrade("fireball_heat_core"))
	state.apply(_abilities.get_upgrade("pierce_shot"))
	assert_eq(state.evolutions.get_spell_rank(), 3)

	state.apply(_abilities.get_upgrade("fireball_base_damage_boost"))
	state.evolutions.extra_spell_rank = 2
	assert_eq(state.evolutions.get_spell_rank(), 6)


func test_a_master_card_stage_raises_the_spell_rank_too() -> void:
	var state := _state()

	state.apply(_abilities.get_upgrade("fireball_korona"))

	assert_eq(state.evolutions.get_spell_rank(), 1)


func test_below_rank_five_no_evolution_comes() -> void:
	var state := _state()
	state.evolutions.extra_spell_rank = 4

	for seed_value in 20:
		assert_false(_has_evolution(_roll(state, seed_value)), "Seed %d" % seed_value)


func test_rank_five_from_spell_cards_offers_exactly_the_three_fireball_evolutions() -> void:
	var state := _state()
	for option_id: String in ["fireball_twin_shot", "fireball_heat_core", "fireball_swift_fire"]:
		state.apply(_abilities.get_upgrade(option_id))
	state.apply(_abilities.get_upgrade("fireball_swift_fire"))
	state.apply(_abilities.get_upgrade("fireball_swift_fire"))

	assert_eq(_roll(state), FIREBALL_EVOLUTIONS)


func test_a_chain_lightning_run_gets_the_chain_evolutions() -> void:
	var state := _state(DungeonAbility.Id.CHAIN_LIGHTNING)
	state.evolutions.extra_spell_rank = 5

	assert_eq(_roll(state), CHAIN_EVOLUTIONS)


func test_the_offer_cannot_be_rerolled_or_banished() -> void:
	var state := _state()
	state.evolutions.extra_spell_rank = 5
	var offer := UpgradeRoller.roll(state, _abilities.upgrades, _pool, UpgradeRollFixture.seeded(1))

	assert_true(UpgradeRoller.is_decision_offer(offer))
	var rerolled := UpgradeRoller.reroll(
		state, _abilities.upgrades, _pool, UpgradeRollFixture.seeded(2)
	)
	assert_eq(rerolled, [] as Array[AbilityUpgradeOption])
	for card in offer:
		assert_false(UpgradeRoller.can_banish(card, state, _pool), card.id)


func test_declining_is_final_and_draws_normal_cards() -> void:
	var state := _state()
	state.evolutions.extra_spell_rank = 5

	var cards := UpgradeRollFixture.ids_of(
		UpgradeRoller.decline_offer(state, _abilities.upgrades, _pool, UpgradeRollFixture.seeded(3))
	)

	assert_false(cards.is_empty())
	assert_false(_has_evolution(cards))
	state.evolutions.extra_spell_rank = 12
	for seed_value in 20:
		assert_false(_has_evolution(_roll(state, seed_value)), "Seed %d" % seed_value)


func test_rank_ten_offers_the_completion_of_the_chosen_evolution() -> void:
	var state := _state()
	state.evolutions.extra_spell_rank = 5
	state.apply(_abilities.get_upgrade("fireball_salvo"))
	assert_false(_has_evolution(_roll(state)))

	state.evolutions.extra_spell_rank = 10

	assert_eq(_roll(state), ["fireball_drum_fire"] as Array[String])
	state.apply(_abilities.get_upgrade("fireball_drum_fire"))
	assert_true(state.evolutions.is_completion_decided())
	assert_false(_has_evolution(_roll(state)))


func test_declining_the_completion_is_final_too() -> void:
	var state := _state(DungeonAbility.Id.CHAIN_LIGHTNING)
	state.evolutions.extra_spell_rank = 10
	state.apply(_abilities.get_upgrade("chain_conductor"))

	assert_eq(_roll(state), ["chain_cascade"] as Array[String])
	UpgradeRoller.decline_offer(state, _abilities.upgrades, _pool, UpgradeRollFixture.seeded(4))

	for seed_value in 20:
		assert_false(_has_evolution(_roll(state, seed_value)), "Seed %d" % seed_value)


func test_every_completion_completes_an_evolution_of_its_own_spell() -> void:
	var completions: Dictionary[String, String] = {
		"fireball_solar_system": "fireball_fire_ring",
		"fireball_drum_fire": "fireball_salvo",
		"fireball_fire_rain": "fireball_sky_fire",
		"chain_plasma_balls": "chain_ball_lightning",
		"chain_thunderstorm": "chain_steady_discharge",
		"chain_cascade": "chain_conductor",
	}
	for completion_id in completions:
		var completion := _abilities.get_upgrade(completion_id)
		var evolution := _abilities.get_upgrade(completions[completion_id])
		assert_eq(completion.completes_evolution_id, evolution.id, completion_id)
		assert_eq(completion.scope, evolution.scope, completion_id)
		var effect := completion.effect as SpellEvolutionEffect
		assert_true(effect.is_completion, completion_id)
		assert_eq(effect.carrier, (evolution.effect as SpellEvolutionEffect).carrier, completion_id)
