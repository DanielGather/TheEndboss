extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 9.3 und 9.5, Etappe A6): Glutring und Gewitterkrone, die
# Verschmelzungen des Start-Zaubers. Ab Zauberrang 10 kommen sie neben der Vollendung (entweder-
# oder), ohne Entwicklung allein, und später nach, sobald die Zusatz-Fähigkeit Stufe 5 hat.
# Ablehnen nimmt beide (Daniel, 08.12.2026). Welle und Mantel wirken danach weiter, belegen aber
# keinen Platz. Ihre Würfe haben die volle Gestalt der Talente. Mit dem echten Inhalt.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const POOL_PATH: String = "res://src/config/dungeon/upgrade_pool_config.tres"
const CHAIN_CONFIG_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const FIREBALL_FORMS: Array[String] = ["sunfire", "shatter", "ember_seed"]
const CHAIN_FORMS: Array[String] = ["wandering_spark", "thunderbolt", "thunder_wall"]

var _abilities: DungeonAbilitiesConfig
var _pool: UpgradePoolConfig
var _chain_config: ChainLightningConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig
	_pool = load(POOL_PATH) as UpgradePoolConfig
	_chain_config = load(CHAIN_CONFIG_PATH) as ChainLightningConfig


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


func _pick(state: RunUpgradeState, option_id: String, times: int = 1) -> void:
	for _index in times:
		state.apply(_abilities.get_upgrade(option_id))


func _roll(state: RunUpgradeState, seed_value: int = 1) -> Array[String]:
	return UpgradeRollFixture.ids_of(
		UpgradeRoller.roll(state, _abilities.upgrades, _pool, UpgradeRollFixture.seeded(seed_value))
	)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


## Ein Feuerball-Lauf mit Welle auf Stufe 5 und Rang 10.
func _ready_fireball_run(evolution_id: String = "") -> RunUpgradeState:
	var state := _state()
	state.evolutions.extra_spell_rank = 5
	if evolution_id.is_empty():
		UpgradeRoller.decline_offer(state, _abilities.upgrades, _pool, UpgradeRollFixture.seeded(1))
	else:
		_pick(state, evolution_id)
	_pick(state, "fire_wave", 5)
	state.evolutions.extra_spell_rank = 10
	return state


# --- Angebot ------------------------------------------------------------------------------------


func test_rank_ten_offers_completion_and_fusion_side_by_side() -> void:
	var state := _ready_fireball_run("fireball_salvo")

	var offer := UpgradeRoller.roll(state, _abilities.upgrades, _pool, UpgradeRollFixture.seeded(1))

	assert_eq(
		UpgradeRollFixture.ids_of(offer),
		["fireball_drum_fire", "fireball_ember_ring"] as Array[String]
	)
	assert_true(UpgradeRoller.is_decision_offer(offer))
	for card in offer:
		assert_false(UpgradeRoller.can_banish(card, state, _pool), card.id)


func test_without_an_evolution_only_the_fusion_comes() -> void:
	var state := _ready_fireball_run()

	assert_eq(_roll(state), ["fireball_ember_ring"] as Array[String])


func test_the_fusion_comes_later_once_the_wave_reaches_stage_five() -> void:
	var state := _state()
	state.evolutions.extra_spell_rank = 10
	_pick(state, "fireball_fire_ring")
	_pick(state, "fire_wave", 4)
	assert_eq(_roll(state), ["fireball_solar_system"] as Array[String], "Welle erst Stufe 4")

	_pick(state, "fire_wave")

	assert_eq(_roll(state), ["fireball_solar_system", "fireball_ember_ring"] as Array[String])


func test_declining_the_rank_ten_offer_takes_completion_and_fusion() -> void:
	var state := _ready_fireball_run("fireball_salvo")

	UpgradeRoller.decline_offer(state, _abilities.upgrades, _pool, UpgradeRollFixture.seeded(2))

	assert_true(state.evolutions.is_completion_decided())
	for seed_value in 20:
		var cards := _roll(state, seed_value)
		assert_false(cards.has("fireball_ember_ring"), "Seed %d" % seed_value)
		assert_false(cards.has("fireball_drum_fire"), "Seed %d" % seed_value)


func test_declining_a_fusion_alone_takes_it_for_the_run() -> void:
	var state := _ready_fireball_run()

	UpgradeRoller.decline_offer(state, _abilities.upgrades, _pool, UpgradeRollFixture.seeded(2))

	for seed_value in 20:
		assert_false(_roll(state, seed_value).has("fireball_ember_ring"), "Seed %d" % seed_value)


func test_taking_the_completion_takes_the_fusion() -> void:
	var state := _ready_fireball_run("fireball_salvo")

	_pick(state, "fireball_drum_fire")

	for seed_value in 20:
		assert_false(_roll(state, seed_value).has("fireball_ember_ring"), "Seed %d" % seed_value)


func test_the_fusion_is_never_drawn_as_a_normal_card() -> void:
	var state := _ready_fireball_run()

	for option_id: String in ["fireball_ember_ring", "chain_thunder_crown"]:
		var option := _abilities.get_upgrade(option_id)
		assert_false(UpgradeRoller.is_drawable(option, state, _pool), option_id)


func test_the_fusion_replaces_the_wave_slot_but_the_wave_keeps_working() -> void:
	var state := _ready_fireball_run()
	assert_true(state.is_ability_active(DungeonAbility.Id.FIREWAVE))

	_pick(state, "fireball_ember_ring")

	assert_false(state.is_ability_active(DungeonAbility.Id.FIREWAVE), "der Platz ist frei")
	var unlocks_wave := state.get_chosen_effects().any(
		func(effect: AbilityUpgradeEffect) -> bool:
			return effect.unlocks(DungeonAbility.Id.FIREWAVE)
	)
	assert_true(unlocks_wave, "die Welle wirkt weiter")
	assert_true(state.evolutions.is_completion_decided())
	assert_eq(state.evolutions.get_chosen(), "", "keine Entwicklung")


func test_a_wave_transformation_warns_that_the_fusion_is_lost() -> void:
	var state := _state()
	state.evolutions.extra_spell_rank = 4
	_pick(state, "fire_wave", 5)
	var transformation := _abilities.get_upgrade("firewave_echo")

	var lost := UpgradeRoller.find_fusions_lost_by(transformation, state, _abilities.upgrades)

	assert_true(lost.has("Glutring"))
	_pick(state, "firewave_echo")
	state.evolutions.extra_spell_rank = 10
	assert_false(_roll(state).has("fireball_ember_ring"), "gewandelt: keine Verschmelzung")


func test_a_chain_lightning_run_gets_the_thunder_crown_with_its_cloak() -> void:
	var state := _state(DungeonAbility.Id.CHAIN_LIGHTNING)
	state.evolutions.extra_spell_rank = 10
	_pick(state, "flame_cloak", 5)

	assert_eq(_roll(state), ["chain_thunder_crown"] as Array[String])

	var fireball := _ready_fireball_run()
	_pick(fireball, "flame_cloak", 5)
	assert_false(_roll(fireball).has("chain_thunder_crown"), "nur mit Kettenblitz")


func test_the_level_up_card_says_fusion() -> void:
	var ui := load("res://src/config/dungeon/dungeon_ui_config.tres") as DungeonUiConfig
	var option := _abilities.get_upgrade("fireball_ember_ring")

	assert_true(option.is_spell_fusion())
	assert_false(option.is_completion())
	assert_eq(ui.get_rarity_text(UpgradeRarity.Rarity.FUSION), "VERSCHMELZUNG")


# --- Würfe mit Gestalt ---------------------------------------------------------------------------


func _fusion(option_id: String) -> SpellFusionEffect:
	return _abilities.get_upgrade(option_id).effect as SpellFusionEffect


func _fireball_form(form: String) -> AbilityUpgradeEffect:
	match form:
		"sunfire":
			return SunfireEffect.new()
		"shatter":
			return ShatterEffect.new()
	var seed_effect := EmberSeedEffect.new()
	seed_effect.puddle = FirePuddleParams.new()
	seed_effect.puddle.duration_ms = 2000.0
	seed_effect.puddle.radius_px = 50.0
	seed_effect.puddle.damage_percent = 20.0
	seed_effect.puddle.tick_ms = 500.0
	seed_effect.puddle.max_puddles = 2
	return seed_effect


func _chain_form(form: String) -> AbilityUpgradeEffect:
	match form:
		"wandering_spark":
			return WanderingSparkEffect.new()
		"thunderbolt":
			return ThunderboltEffect.new()
	return ThunderWallEffect.new()


func test_the_ember_ring_throws_eight_fireballs_round_with_every_form() -> void:
	for form in FIREBALL_FORMS:
		var stats := AbilityStats.compute(
			AbilityStatsFixture.build_fireball(),
			AbilityStatsFixture.build_baseline_stats(),
			[_fusion("fireball_ember_ring")] as Array[AbilityUpgradeEffect],
			null,
			[_fireball_form(form)] as Array[AbilityUpgradeEffect]
		)
		var ring := stats.spell_fusion
		var pulse := AreaPulse.create(Vector2(10.0, 20.0), 200.0, [] as Array[AbilityHit])

		var flights := SpellFusionThrows.wave_flights(stats, [pulse] as Array[AreaPulse], _rng())

		assert_eq(ring.count, 8)
		assert_eq(flights.size(), ring.count * stats.projectiles.size(), form)
		var directions: Array[int] = []
		for flight in flights:
			assert_eq(flight.talents, stats.talents, form)
			assert_true(flight.is_carrier, form)
			assert_almost_eq(flight.damage_roll.damage, stats.damage_per_hit * 0.6, 0.001, form)
			var angle := roundi(rad_to_deg(flight.velocity.angle()))
			if not directions.has(angle):
				directions.append(angle)
		assert_gte(directions.size(), ring.count, "rundum: %s" % form)


func test_without_the_ember_ring_waves_throw_nothing() -> void:
	var stats := AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[] as Array[AbilityUpgradeEffect]
	)
	var pulse := AreaPulse.create(Vector2.ZERO, 200.0, [] as Array[AbilityHit])

	assert_eq(SpellFusionThrows.wave_flights(stats, [pulse] as Array[AreaPulse], _rng()).size(), 0)


func test_the_thunder_crown_strikes_once_per_cloak_tick_with_every_form() -> void:
	for form in CHAIN_FORMS:
		var stats := AbilityStats.compute(
			_chain_config,
			AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
			[_fusion("chain_thunder_crown")] as Array[AbilityUpgradeEffect],
			null,
			[_chain_form(form)] as Array[AbilityUpgradeEffect]
		)
		var enemies: Array[TargetCandidate] = []
		for index in 5:
			enemies.append(
				TargetCandidate.create("e%d" % index, Vector2(100.0 + index * 50.0, 0.0))
			)

		var strikes := SpellFusionThrows.cloak_strikes(
			stats, Vector2.ZERO, ["e0", "e2"] as Array[String]
		)

		assert_eq(strikes.size(), 2, form)
		assert_eq(strikes[1].target_id, "e2", form)
		assert_almost_eq(strikes[0].damage_factor, 0.5, 0.001, form)
		var own := ChainLightningStartSpell.create(_chain_config, 0).strike(
			stats, Vector2.ZERO, "e0", enemies, _rng()
		)
		var crown_spell := ChainLightningStartSpell.create(_chain_config, 0)
		crown_spell.is_carrier_strike = true
		var crown := crown_spell.strike(
			stats.with_damage_factor(strikes[0].damage_factor), Vector2.ZERO, "e0", enemies, _rng()
		)
		assert_eq(crown.size(), own.size(), form)
		assert_almost_eq(crown[0].amount, own[0].amount * 0.5, 0.001, form)
