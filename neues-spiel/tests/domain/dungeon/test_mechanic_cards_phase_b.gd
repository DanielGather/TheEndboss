extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 5.2 und 7, Etappe B2): die Mechanik-Karten für Kanal,
# Begleiter und Falle und die gezielten Karten, die in Phase A fehlten. Werte aus der echten Config.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const FRAME_MS: float = 16.0

var _abilities: DungeonAbilitiesConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig


func _effect(option_id: String) -> AbilityUpgradeEffect:
	return _abilities.get_upgrade(option_id).effect


func _stats(def: AbilityDef, option_ids: Array[String]) -> EffectiveAbilityStats:
	var effects: Array[AbilityUpgradeEffect] = []
	for option_id in option_ids:
		effects.append(_effect(option_id))
	return AbilityStats.compute(
		def,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		AbilityStats.filter_by_tags(effects, def.traits.tags)
	)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	return rng


func _enemy(enemy_id: String, at: Vector2) -> TargetCandidate:
	var enemy := TargetCandidate.create(enemy_id, at, 10.0)
	enemy.hp = 100.0
	return enemy


func _main_amounts(hits: Array[AbilityHit], target_id: String) -> Array[float]:
	var amounts: Array[float] = []
	for hit in hits:
		if hit.target_id == target_id and not hit.is_minor_tick:
			amounts.append(hit.amount)
	return amounts


func test_heat_buildup_grows_on_the_same_target_up_to_its_limit() -> void:
	var card := _effect("heat_buildup") as CardMechanicEffect
	var stats := _stats(_abilities.ember_beam, ["heat_buildup"] as Array[String])
	var plain := _stats(_abilities.ember_beam, [] as Array[String])
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	var with_card := EmberBeamStartSpell.create(_abilities.ember_beam, 0)
	var without := EmberBeamStartSpell.create(_abilities.ember_beam, 0)
	var ratios: Array[float] = []
	for _frame in ceili(card.delay_ms * 12.0 / FRAME_MS):
		var hit_with := with_card.channel(FRAME_MS, Vector2.ZERO, enemies, stats, _rng())
		var hit_without := without.channel(FRAME_MS, Vector2.ZERO, enemies, plain, _rng())
		if not hit_with.is_empty() and not hit_without.is_empty():
			ratios.append(hit_with[0].amount / hit_without[0].amount)

	assert_almost_eq(ratios[0], 1.0, 0.001, "am Anfang kein Stau")
	assert_almost_eq(ratios[ratios.size() - 1], 1.0 + card.share_percent / 100.0, 0.001)


func test_a_wide_beam_hits_enemies_on_its_line() -> void:
	var card := _effect("wide_beam") as CardMechanicEffect
	var stats := _stats(_abilities.ember_beam, ["wide_beam", "wide_beam"] as Array[String])
	assert_almost_eq(stats.beam_talents.graze_width_px, card.amount * 2.0, 0.001)
	assert_almost_eq(stats.beam_talents.graze_damage_percent, card.share_percent, 0.001)
	var spell := EmberBeamStartSpell.create(_abilities.ember_beam, 0)
	var enemies: Array[TargetCandidate] = [
		_enemy("target", Vector2(200, 0)), _enemy("between", Vector2(100, 5))
	]
	var hits: Array[AbilityHit] = []
	for _frame in 120:
		hits.append_array(spell.channel(FRAME_MS, Vector2.ZERO, enemies, stats, _rng()))

	var on_line := hits.filter(func(hit: AbilityHit) -> bool: return hit.target_id == "between")
	assert_false(on_line.is_empty())


func test_the_beam_splits_for_a_while_when_its_target_dies() -> void:
	var card := _effect("beam_split") as CardMechanicEffect
	var stats := _stats(_abilities.ember_beam, ["beam_split"] as Array[String])
	var spell := EmberBeamStartSpell.create(_abilities.ember_beam, 0)
	var first := _enemy("first", Vector2(100, 0))
	var second := _enemy("second", Vector2(150, 0))
	var third := _enemy("third", Vector2(150, 40))
	var all: Array[TargetCandidate] = [first, second, third]
	for _frame in 30:
		spell.channel(FRAME_MS, Vector2.ZERO, all, stats, _rng())
	var after: Array[TargetCandidate] = [second, third]
	var hits: Array[AbilityHit] = []
	for _frame in ceili(card.delay_ms / FRAME_MS) - 2:
		hits.append_array(spell.channel(FRAME_MS, Vector2.ZERO, after, stats, _rng()))
	var on_third := hits.filter(func(hit: AbilityHit) -> bool: return hit.target_id == "third")
	assert_false(on_third.is_empty(), "der Strahl teilt sich")
	hits.clear()
	for _frame in 60:
		hits.append_array(spell.channel(FRAME_MS, Vector2.ZERO, after, stats, _rng()))

	on_third = hits.filter(func(hit: AbilityHit) -> bool: return hit.target_id == "third")
	assert_true(on_third.is_empty(), "nach der Zeit nicht mehr")


func test_reinforcement_adds_spirits_beyond_the_maximum() -> void:
	var config := _abilities.ember_spirits
	var spell := EmberSpiritsStartSpell.create(config, 0)
	var plain := spell.get_spirit_count(_stats(config, [] as Array[String]))

	var count := spell.get_spirit_count(_stats(config, ["reinforcement"] as Array[String]))

	assert_eq(count, plain + 1)


func test_element_heir_strengthens_the_status_of_companions_only() -> void:
	var plain := _stats(_abilities.ember_spirits, [] as Array[String])
	var heir := _stats(_abilities.ember_spirits, ["element_heir"] as Array[String])
	var fireball := _stats(_abilities.fireball, ["element_heir"] as Array[String])

	assert_gt(heir.status_power_bonus, plain.status_power_bonus)
	assert_eq(
		fireball.status_power_bonus,
		_stats(_abilities.fireball, [] as Array[String]).status_power_bonus
	)


func test_ember_fall_lets_spirits_explode_without_living_shorter() -> void:
	var config := _abilities.ember_spirits
	var stats := _stats(config, ["ember_fall"] as Array[String])
	var card := _effect("ember_fall") as CardMechanicEffect

	assert_true(stats.companion_shape.has_burnout())
	assert_eq(stats.companion_shape.get_lifetime_ms(config.lifetime_ms), config.lifetime_ms)
	var bursts := stats.companion_shape.get_burnout_bursts()
	assert_almost_eq(bursts[0].x, card.share_percent / 100.0, 0.001)
	assert_almost_eq(bursts[0].y, card.amount, 0.001)


func test_trap_supply_lets_one_more_mine_lie() -> void:
	var config := _abilities.rune_mine
	var stats := _stats(config, ["trap_supply"] as Array[String])
	var spell := RuneMineStartSpell.create(config, 0)
	var none: Array[TargetCandidate] = []
	for index in config.max_mines + 3:
		spell.strike(stats, Vector2(index * 1000.0, 0.0), "", none, _rng())

	assert_eq(spell.get_mines().size(), config.max_mines + 1)


func test_the_spark_gap_chains_traps_and_reaches_further_with_the_rune() -> void:
	var card := _effect("spark_gap") as CardMechanicEffect
	var config := _abilities.rune_mine
	var plain := _stats(config, ["spark_gap"] as Array[String])
	var rune := ChainFuseEffect.new()
	rune.radius_px = 60.0
	rune.bonus_percent = 20.0
	var effects: Array[AbilityUpgradeEffect] = [_effect("spark_gap"), rune]
	var with_rune := AbilityStats.compute(
		config, AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0), effects
	)

	assert_almost_eq(plain.trap_shape.chain_radius_px, card.amount, 0.001)
	assert_almost_eq(with_rune.trap_shape.chain_radius_px, card.amount * card.radius_factor, 0.001)
	assert_almost_eq(with_rune.trap_shape.chain_bonus_percent, rune.bonus_percent, 0.001)


func test_narrowing_takes_a_spirit_and_a_trap_but_never_the_last() -> void:
	var spirits := _abilities.ember_spirits
	var spell := EmberSpiritsStartSpell.create(spirits, 0)
	var plain := spell.get_spirit_count(_stats(spirits, [] as Array[String]))
	assert_eq(
		spell.get_spirit_count(_stats(spirits, ["narrowing"] as Array[String])), maxi(1, plain - 1)
	)
	var mines := _abilities.rune_mine
	var stats := _stats(mines, ["narrowing"] as Array[String])
	var mine_spell := RuneMineStartSpell.create(mines, 0)
	var none: Array[TargetCandidate] = []
	for index in mines.max_mines + 3:
		mine_spell.strike(stats, Vector2(index * 1000.0, 0.0), "", none, _rng())
	assert_eq(mine_spell.get_mines().size(), maxi(1, mines.max_mines - 1))


func test_glow_focus_and_clockwork_only_touch_their_kinds() -> void:
	var beam := _abilities.ember_beam
	var fireball := _abilities.fireball
	var focus := _effect("glow_focus") as CritDamageBonusEffect
	var clockwork := _effect("clockwork") as CooldownReductionEffect
	var cards: Array[String] = ["glow_focus", "clockwork"]

	var plain_beam := _stats(beam, [] as Array[String])
	var beam_stats := _stats(beam, cards)
	assert_almost_eq(beam_stats.crit_damage, plain_beam.crit_damage + focus.percent / 100.0, 0.0001)
	assert_almost_eq(
		beam_stats.cooldown_ms, plain_beam.cooldown_ms * (1.0 - clockwork.percent / 100.0), 0.01
	)
	var plain_ball := _stats(fireball, [] as Array[String])
	var ball_stats := _stats(fireball, cards)
	assert_eq(ball_stats.crit_damage, plain_ball.crit_damage)
	assert_eq(ball_stats.cooldown_ms, plain_ball.cooldown_ms)


func test_endurance_lengthens_every_status() -> void:
	var card := _effect("endurance") as CardElementEffect
	var tally := AbilityEffectTally.new()
	card.accumulate_into(tally)
	var effects := CardElementEffects.create(EnemyHorde.new())
	effects.configure(tally.card_element_rules)
	for element: Element.Kind in [Element.Kind.FIRE, Element.Kind.LIGHTNING, Element.Kind.FROST]:
		var status := StatusParams.new()
		status.element = element
		status.duration_ms = 1000.0

		effects.boost_status(status)

		assert_almost_eq(status.duration_ms, 1000.0 * (1.0 + card.amount / 100.0), 0.001)
		assert_almost_eq(status.duration_factor, 1.0 + card.amount / 100.0, 0.001)
