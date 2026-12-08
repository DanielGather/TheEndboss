extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 7, Etappe A3): Die Mechanik-Karten an den echten
# Zaubern. Werte aus der echten Config: Fernsprung und Rückkopplung am Kettenblitz, Mehrfachschuss
# und Prallsplitter an den Geschossen, die Aura-Karten am Flammenmantel, Wirbelsog und Bebenecho an
# der Feuerwelle.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const PLAYER: Vector2 = Vector2(1000.0, 1000.0)

var _abilities: DungeonAbilitiesConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig


func _card_effects(option_ids: Array[String]) -> Array[AbilityUpgradeEffect]:
	var effects: Array[AbilityUpgradeEffect] = []
	for option_id in option_ids:
		effects.append(_abilities.get_upgrade(option_id).effect)
	return effects


func _chain_stats(option_ids: Array[String]) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_abilities.chain_lightning,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		_card_effects(option_ids)
	)


func _row(count: int, gap: float) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in count:
		enemies.append(TargetCandidate.create("e%d" % index, Vector2(100.0 + index * gap, 0.0)))
	return enemies


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


func _frame(effects: Array[AbilityUpgradeEffect]) -> AbilityFrame:
	return AbilityFrame.create(
		AbilityStatsFixture.build_baseline_stats(),
		func(_ability_id: DungeonAbility.Id) -> Array[AbilityUpgradeEffect]: return effects,
		AbilityEffectTally.new(),
		PLAYER,
		Vector2(3000, 2000),
		_rng()
	)


## Die Treffer der Fähigkeit im ersten Bild, in dem sie trifft (höchstens 20 s).
func _first_hits(
	unlocked: UnlockedAbilities, enemies: Array[TargetCandidate], frame: AbilityFrame
) -> Array[AbilityHit]:
	for _step in 1250:
		var hits := unlocked.advance(16.0, enemies, frame)
		if not hits.is_empty():
			return hits
	return [] as Array[AbilityHit]


func _unlocked(ability_id: DungeonAbility.Id) -> UnlockedAbilities:
	var unlocked := UnlockedAbilities.create(_abilities, UpgradeLimits.new())
	unlocked.sync([ability_id] as Array[DungeonAbility.Id])
	return unlocked


func test_far_jump_reaches_an_enemy_out_of_the_plain_jump_range() -> void:
	var gap := _abilities.chain_lightning.jump_radius_px * 1.1
	var plain := ChainLightningStartSpell.create(_abilities.chain_lightning, 0)
	var plain_hits := plain.strike(
		_chain_stats([] as Array[String]), Vector2.ZERO, "e0", _row(3, gap), _rng()
	)
	var far := ChainLightningStartSpell.create(_abilities.chain_lightning, 0)
	var far_hits := far.strike(
		_chain_stats(["far_jump"] as Array[String]), Vector2.ZERO, "e0", _row(3, gap), _rng()
	)

	assert_eq(plain_hits.size(), 1)
	assert_eq(far_hits.size(), 3)


func test_feedback_heals_half_a_percent_per_struck_enemy_and_returns_to_you() -> void:
	var spell := ChainLightningStartSpell.create(_abilities.chain_lightning, 0)
	var hits := spell.strike(
		_chain_stats(["feedback"] as Array[String]), Vector2.ZERO, "e0", _row(3, 60.0), _rng()
	)

	assert_eq(hits.size(), 3)
	assert_almost_eq(spell.take_heal_percent(), 1.5, 0.0001)
	assert_eq(spell.take_heal_percent(), 0.0, "einmal abgeholt")
	var path := spell.get_last_path()
	assert_eq(path[path.size() - 1], Vector2.ZERO, "der letzte Sprung geht zu dir zurück")


func test_extra_shot_adds_a_projectile_to_the_frost_lance_too() -> void:
	var tally := AbilityEffectTally.from_effects(_card_effects(["extra_shot"] as Array[String]))

	assert_eq(AbilityStats.build_projectile_plans(tally).size(), 2)
	assert_true(_abilities.get_upgrade("extra_shot").applies_to(DungeonAbility.Id.FROST_LANCE))


func test_impact_splinters_give_way_to_the_shatter_talent() -> void:
	var card := _abilities.get_upgrade("impact_splinters").effect as ShatterEffect
	var talent := ShatterEffect.new()

	var card_only := AbilityEffectTally.from_effects([card] as Array[AbilityUpgradeEffect])
	var both := AbilityEffectTally.from_effects([talent, card] as Array[AbilityUpgradeEffect])

	assert_eq(card_only.fireball_talents.shatter.count, 3)
	assert_eq(card_only.fireball_talents.shatter.damage_percent, 25.0)
	assert_same(both.fireball_talents.shatter, talent)


func test_the_second_layer_hits_beyond_the_cloak_and_thick_air_slows() -> void:
	var stats := FlameCloakStats.compute(
		_abilities.flame_cloak, AbilityStatsFixture.build_baseline_stats(), []
	)
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("in", PLAYER + Vector2(stats.radius_px * 0.5, 0.0)),
		TargetCandidate.create("ring", PLAYER + Vector2(stats.radius_px * 1.3, 0.0)),
	]
	var effects := _card_effects(["second_layer", "thick_air"] as Array[String])

	var hits := _first_hits(_unlocked(DungeonAbility.Id.FLAME_CLOAK), enemies, _frame(effects))

	var ids: Array[String] = []
	for hit in hits:
		ids.append(hit.target_id)
		assert_eq(hit.slow_percent, 15.0, hit.target_id)
	assert_eq(ids, ["in", "ring"] as Array[String])
	assert_almost_eq(hits[1].amount, hits[0].amount * 0.5, 0.0001)


func test_the_whirl_pull_drags_firewave_hits_to_you_and_the_echo_follows() -> void:
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("a", PLAYER + Vector2(80.0, 0.0), 10.0)
	]
	var unlocked := _unlocked(DungeonAbility.Id.FIREWAVE)
	var frame := _frame(_card_effects(["whirl_pull", "quake_echo"] as Array[String]))

	var hits := _first_hits(unlocked, enemies, frame)

	assert_eq(hits.size(), 1)
	assert_eq(hits[0].push, Vector2(-30.0, 0.0))
	var echoes: Array[AbilityHit] = []
	for _step in 32:
		for hit in unlocked.advance(16.0, enemies, frame):
			if hit.is_card_reaction:
				echoes.append(hit)
	assert_eq(echoes.size(), 1)
	assert_almost_eq(echoes[0].amount, hits[0].amount * 0.3, 0.0001)
	assert_eq(echoes[0].element, Element.Kind.FIRE)


func test_pierce_shot_adds_one_pierce_per_pick_up_to_three() -> void:
	var plain := AbilityEffectTally.from_effects([] as Array[AbilityUpgradeEffect])
	var three := AbilityEffectTally.from_effects(
		_card_effects(["pierce_shot", "pierce_shot", "pierce_shot"] as Array[String])
	)

	assert_eq(three.pierce_hit_limit - plain.pierce_hit_limit, 3)
	assert_eq(_abilities.get_upgrade("pierce_shot").max_picks_per_run, 3, "höchstens 3 Wahlen")


func test_the_projectile_cards_reach_the_flight_course() -> void:
	var tally := AbilityEffectTally.from_effects(
		_card_effects(["bounce_shot", "keen_sense"] as Array[String])
	)

	assert_eq(tally.projectile_course.bounces, 1)
	assert_eq(tally.projectile_course.seek_turn_deg_per_s, 45.0)


func test_relay_lets_the_chain_lightning_jump_once_more() -> void:
	var count := _abilities.chain_lightning.jump_count + 3
	var plain := ChainLightningStartSpell.create(_abilities.chain_lightning, 0)
	var plain_hits := plain.strike(
		_chain_stats([] as Array[String]), Vector2.ZERO, "e0", _row(count, 60.0), _rng()
	)
	var relay := ChainLightningStartSpell.create(_abilities.chain_lightning, 0)
	var relay_hits := relay.strike(
		_chain_stats(["relay"] as Array[String]), Vector2.ZERO, "e0", _row(count, 60.0), _rng()
	)

	assert_eq(relay_hits.size(), plain_hits.size() + 1)


func test_forking_splits_the_first_jump() -> void:
	var stats := _chain_stats(["forking"] as Array[String])

	assert_eq(stats.chain_shape.fork_count, 1)


func test_chain_force_makes_every_jump_stronger_without_a_price() -> void:
	var spell := ChainLightningStartSpell.create(_abilities.chain_lightning, 0)
	var hits := spell.strike(
		_chain_stats(["chain_force"] as Array[String]), Vector2.ZERO, "e0", _row(3, 60.0), _rng()
	)

	assert_eq(hits.size(), 3)
	assert_true(hits[1].amount > hits[0].amount, "der zweite Sprung trifft härter")
	assert_eq(
		_chain_stats(["chain_force"] as Array[String]).chain_shape.first_hit_price_percent, 0.0
	)
