extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 6, Etappe 9): die Tausch-Runen Blutmagie, Sturmschritt, Kalte
# Präzision, Alles auf Krit und Lebensquell, je Stufe im Dungeon und im Boss-Kampf. Die Runen
# stecken in einem Stab mit dem Pulsschlag (`StaffLoadout`, derselbe Weg wie im Spiel); erwartete
# Werte aus der Runen-Config nachgerechnet. Der Boss-Kampf rechnet wie `PlayerSpellcaster`: die
# Werte aus den Endwerten (`TradeShape.apply_to_combat_stats`), dann der Zauber mit seinem Boost.

const BOSS_ID: int = 0
const TRADE_RUNE_IDS: Array[StringName] = [
	&"blood_magic", &"storm_step", &"cold_precision", &"all_on_crit", &"life_spring"
]
const ATTACK: float = 10.0
const MAX_HP: float = 200.0
const REGEN: float = 4.0
const BASE_SPEED: float = 400.0

var _content: GameContent
var _config: PulseConfig


func before_all() -> void:
	_content = SaveFixture.load_content()
	_config = _content.dungeon.abilities.pulse


func _rune(rune_id: StringName) -> SupportRuneDef:
	return _content.runes.get_support_rune(rune_id)


func _effect(rune_id: StringName, level: int) -> AbilityUpgradeEffect:
	return _rune(rune_id).get_effect(level)


## Der Aufbau des Knochenzepters (3 Plätze, ohne Eigenschaft) mit dieser Fertigkeit und den Runen
## ([Kennung, Stufe] je Platz).
func _loadout(runes: Array, skill_id: StringName = &"pulse") -> StaffLoadout:
	var staff := _content.get_item("deathknight_staff").duplicate() as StaffItemDef
	staff.staff_trait = null
	staff.support_slot_count = 3
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in runes.size():
		supports[slot_index] = SocketedRune.create(
			StringName(runes[slot_index][0]), runes[slot_index][1]
		)
	var outcome := StaffLoadout.build(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(skill_id, supports), _content
	)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as StaffLoadout


## Charakterwerte: Angriffsschaden 10 bei Basiswert 10, 200 Leben, 4 Leben/s, Tempo `speed` bei
## Grundwert 400.
func _character(
	crit_chance: float = 0.0, speed: float = BASE_SPEED, crit_damage: float = 2.0
) -> AbilityCharacterStats:
	var stats := AbilityCharacterStats.create(ATTACK, crit_chance, crit_damage, 0.0, 0.0, ATTACK)
	stats.max_hp = MAX_HP
	stats.hp_regen = REGEN
	stats.move_speed = speed
	stats.move_speed_baseline = BASE_SPEED
	return stats


func _dungeon_stats(runes: Array, character: AbilityCharacterStats = null) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_config,
		character if character != null else _character(),
		[] as Array[AbilityUpgradeEffect],
		_content.dungeon.dungeon_config.upgrade_limits,
		_loadout(runes).effects
	)


## Der Schaden des Pulses an einem Gegner in der Mitte im Dungeon.
func _dungeon_hit(stats: EffectiveAbilityStats, crit_shots_after_blink: int = 0) -> AbilityHit:
	var spell := PulseStartSpell.create(_config, crit_shots_after_blink)
	if crit_shots_after_blink > 0:
		spell.on_blink()
	var targets: Array[TargetCandidate] = [TargetCandidate.create("e0", Vector2.ZERO, 0.0)]
	return spell.strike(stats, Vector2.ZERO, "e0", targets, _rng())[0]


func _boost(runes: Array) -> BossFireballBoost:
	return BossFireballBoost.from_effects(
		_loadout(runes).effects,
		_content.dungeon.dungeon_config.upgrade_limits,
		0.0,
		Element.Kind.FIRE
	)


## Der Wurf des Pulses am Boss in der Mitte im Boss-Kampf (Angriffsschaden 100, 200 Leben).
func _arena_roll(
	runes: Array, crit_chance: float = 0.0, speed: float = BASE_SPEED, is_standing: bool = false
) -> DamageRoll:
	var boost := _boost(runes)
	var stats := boost.trade_shape.apply_to_combat_stats(
		SpellCombatStats.create(100.0, crit_chance, 2.0, 0.0), MAX_HP, REGEN, speed, BASE_SPEED
	)
	stats = boost.trade_shape.apply_standstill(stats, is_standing)
	var spell := PulseArenaSpell.create(_config, boost)
	var targets: Array[CombatTarget] = [
		CombatTarget.create(
			BOSS_ID, CircleHitbox.create(Vector2(10.0, 0.0), 40.0), CombatTarget.Kind.BOSS
		)
	]
	return spell.strike(Vector2.ZERO, Vector2.ZERO, targets, stats, _rng())[0].damage_roll


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	return rng


func test_the_trade_runes_fit_every_spell_and_life_spring_only_areas() -> void:
	for rune_id in TRADE_RUNE_IDS:
		var fits_fireball := _loadout([[rune_id, 1]], &"fireball").get_active_runes().size() == 1
		var fits_chain := (
			_loadout([[rune_id, 1]], &"chain_lightning").get_active_runes().size() == 1
		)
		assert_eq(_loadout([[rune_id, 1]]).get_active_runes().size(), 1, rune_id)
		assert_eq(fits_fireball, rune_id != &"life_spring", rune_id)
		assert_eq(fits_chain, rune_id != &"life_spring", rune_id)
	# PRD 6: Feuerball 15, Kettenblitz 11, Pulsschlag 14 passende Unterstützungs-Runen; seit PRD
	# Zauber, Auslöser, Runenwörter 4.6 (Etappe 4) passen Sog und Zeitzünder zum Feuerball (17), seit
	# Etappe 11 Widerhall, Todesfunke und Überladung zu jedem Zauber (+3).
	var abilities := _content.dungeon.abilities
	var expected: Dictionary[int, int] = {
		abilities.fireball.traits.tags: 20,
		abilities.chain_lightning.traits.tags: 14,
		abilities.pulse.traits.tags: 17,
	}
	for tags in expected:
		var fitting := _content.runes.support_runes.filter(
			func(rune: SupportRuneDef) -> bool: return rune.fits_tags(tags)
		)
		assert_eq(fitting.size(), expected[tags], "Tags %d" % tags)


func test_blood_magic_turns_life_into_damage_and_costs_attack_damage() -> void:
	var plain := _dungeon_hit(_dungeon_stats([])).amount
	var plain_arena := _arena_roll([]).damage
	for level: int in [1, 2, 3]:
		var effect := _effect(&"blood_magic", level) as LifeScalingDamageEffect
		assert_eq(effect.life_percent, [2.0, 3.0, 4.0][level - 1])
		assert_eq(effect.attack_price_percent, 40.0)
		var attack := ATTACK * 0.6 + MAX_HP * effect.life_percent / 100.0
		var hit := _dungeon_hit(_dungeon_stats([[&"blood_magic", level]])).amount
		assert_almost_eq(hit, plain * attack / ATTACK, 0.0001, "Dungeon Stufe %d" % level)
		var arena_attack := 100.0 * 0.6 + MAX_HP * effect.life_percent / 100.0
		var arena_hit := _arena_roll([[&"blood_magic", level]]).damage
		assert_almost_eq(arena_hit, plain_arena * arena_attack / 100.0, 0.0001, "Arena %d" % level)


func test_blood_magic_reads_the_life_of_the_final_stats_in_the_dungeon() -> void:
	var final_stats := FinalStats.new()
	final_stats.attack_damage.total = ATTACK
	final_stats.max_hp.total = 500.0
	final_stats.move_speed.total = 400.0
	var character := AbilityCharacterStats.from_final_stats(final_stats, _content.character_config)
	var plain := _dungeon_stats([], character).damage_per_hit

	var stats := _dungeon_stats([[&"blood_magic", 3]], character)

	assert_almost_eq(stats.damage_per_hit, plain * (6.0 + 500.0 * 0.04) / ATTACK, 0.0001)
	assert_eq(character.move_speed_baseline, _content.character_config.move_speed.default_value)


func test_storm_step_grows_with_speed_above_the_baseline_and_costs_standing() -> void:
	var plain := _dungeon_hit(_dungeon_stats([])).amount
	var plain_arena := _arena_roll([]).damage
	for level: int in [1, 2, 3]:
		var effect := _effect(&"storm_step", level) as SpeedScalingDamageEffect
		assert_eq(effect.damage_percent_per_step, [1.0, 1.5, 2.0][level - 1])
		var runes := [[&"storm_step", level]]
		var factor := 1.0 + 5.0 * effect.damage_percent_per_step / 100.0
		var fast := _dungeon_hit(_dungeon_stats(runes, _character(0.0, BASE_SPEED + 50.0)))
		assert_almost_eq(fast.amount, plain * factor, 0.0001, "Dungeon Stufe %d" % level)
		var slow := _dungeon_hit(_dungeon_stats(runes, _character(0.0, BASE_SPEED - 50.0)))
		assert_almost_eq(slow.amount, plain, 0.0001, "unter dem Grundwert kein Abzug")
		var arena := _arena_roll(runes, 0.0, BASE_SPEED + 50.0)
		assert_almost_eq(arena.damage, plain_arena * factor, 0.0001, "Arena Stufe %d" % level)
		var standing := _arena_roll(runes, 0.0, BASE_SPEED, true)
		assert_almost_eq(standing.damage, plain_arena * 0.8, 0.0001, "Arena im Stand")
		var trade := _dungeon_stats(runes).trade_shape
		assert_eq(trade.get_standstill_factor(true), 0.8)
		assert_eq(trade.get_standstill_factor(false), 1.0)
	assert_eq(_dungeon_stats([]).trade_shape.get_standstill_factor(true), 1.0, "ohne Rune")


func test_cold_precision_hits_harder_and_never_crits_even_after_a_blink() -> void:
	var plain := _dungeon_hit(_dungeon_stats([])).amount
	var plain_arena := _arena_roll([]).damage
	for level: int in [1, 2, 3]:
		var bonus := (_effect(&"cold_precision", level) as NoCritEffect).damage_bonus_percent
		assert_eq(bonus, [20.0, 30.0, 40.0][level - 1])
		var runes := [[&"cold_precision", level]]
		var stats := _dungeon_stats(runes, _character(1.0))
		assert_eq(stats.crit_chance, 0.0)
		var hit := _dungeon_hit(stats, 2)
		assert_false(hit.is_crit, "auch nicht nach einem Blink (Stufe %d)" % level)
		assert_almost_eq(hit.amount, plain * (1.0 + bonus / 100.0), 0.0001)
		var arena := _arena_roll(runes, 1.0)
		assert_false(arena.is_crit)
		assert_almost_eq(arena.damage, plain_arena * (1.0 + bonus / 100.0), 0.0001)
		var forced := _boost(runes).apply_to_stats(
			SpellCombatStats.create(100.0, 0.0, 2.0, 0.0), true
		)
		assert_eq(forced.crit_chance, 0.0, "Blinkfeuer im Boss-Kampf")
	var blink_hit := _dungeon_hit(_dungeon_stats([]), 2)
	assert_true(blink_hit.is_crit, "ohne die Rune macht der Blink kritisch")


func test_all_on_crit_grows_crits_and_costs_hits_without_crit() -> void:
	var plain := _dungeon_hit(_dungeon_stats([])).amount
	var plain_arena := _arena_roll([]).damage
	for level: int in [1, 2, 3]:
		var effect := _effect(&"all_on_crit", level) as CritOnlyEffect
		assert_eq(effect.crit_damage_bonus_percent, [40.0, 60.0, 80.0][level - 1])
		assert_eq(effect.non_crit_price_percent, 30.0)
		var runes := [[&"all_on_crit", level]]
		var crit_factor := 2.0 + effect.crit_damage_bonus_percent / 100.0
		var normal := _dungeon_hit(_dungeon_stats(runes))
		assert_false(normal.is_crit)
		assert_almost_eq(normal.amount, plain * 0.7, 0.0001, "ohne Krit Stufe %d" % level)
		var crit := _dungeon_hit(_dungeon_stats(runes, _character(1.0)))
		assert_true(crit.is_crit)
		assert_almost_eq(crit.amount, plain * crit_factor, 0.0001, "Krit Stufe %d" % level)
		assert_almost_eq(_arena_roll(runes).damage, plain_arena * 0.7, 0.0001)
		var arena_crit := _arena_roll(runes, 1.0)
		assert_true(arena_crit.is_crit)
		assert_almost_eq(arena_crit.damage, plain_arena * crit_factor, 0.0001)


func test_of_the_two_crit_runes_the_front_one_works() -> void:
	var plain := _dungeon_hit(_dungeon_stats([])).amount
	var cold_first := _dungeon_stats([[&"cold_precision", 3], [&"all_on_crit", 3]], _character(1.0))
	var crit_first := _dungeon_stats([[&"all_on_crit", 3], [&"cold_precision", 3]], _character(1.0))

	assert_eq(cold_first.trade_shape.crit_rule, TradeShape.CritRule.NO_CRIT)
	var cold_hit := _dungeon_hit(cold_first)
	assert_false(cold_hit.is_crit)
	assert_almost_eq(cold_hit.amount, plain * 1.4, 0.0001, "nur Kalte Präzision")
	assert_eq(crit_first.trade_shape.crit_rule, TradeShape.CritRule.CRIT_ONLY)
	var crit_hit := _dungeon_hit(crit_first)
	assert_true(crit_hit.is_crit)
	assert_almost_eq(crit_hit.amount, plain * 2.8, 0.0001, "nur Alles auf Krit, ohne +40 %")
	var arena := _arena_roll([[&"all_on_crit", 1], [&"cold_precision", 1]], 1.0)
	assert_true(arena.is_crit, "auch im Boss-Kampf wirkt die vordere")


func test_life_spring_turns_regeneration_into_damage_and_halves_its_healing() -> void:
	var plain := _dungeon_hit(_dungeon_stats([])).amount
	var plain_arena := _arena_roll([]).damage
	for level: int in [1, 2, 3]:
		var effect := _effect(&"life_spring", level) as RegenScalingDamageEffect
		assert_eq(effect.regen_percent, [100.0, 150.0, 200.0][level - 1])
		var runes := [[&"life_spring", level]]
		var bonus := REGEN * effect.regen_percent / 100.0
		var hit := _dungeon_hit(_dungeon_stats(runes)).amount
		assert_almost_eq(hit, plain * (ATTACK + bonus) / ATTACK, 0.0001, "Dungeon %d" % level)
		var arena := _arena_roll(runes).damage
		assert_almost_eq(arena, plain_arena * (100.0 + bonus) / 100.0, 0.0001, "Arena %d" % level)
		assert_eq(_dungeon_stats(runes).trade_shape.regen_heal_factor, 0.5)
		assert_eq(_boost(runes).trade_shape.regen_heal_factor, 0.5)
	# Mit dem Feuerball steckt sie nicht aktiv im Stab: kein Preis.
	var fireball := _loadout([[&"life_spring", 3]], &"fireball")
	var tally := AbilityEffectTally.from_effects(fireball.effects)
	assert_eq(tally.trade_shape.regen_heal_factor, 1.0)


func test_a_tick_of_the_ground_takes_only_its_share_of_the_hit() -> void:
	# Blutmagie zählt je Treffer; ein Takt des liegenden Bodens (Verweilen) bekommt nur seinen Anteil
	# am Treffer, keinen festen Betrag dazu.
	var ratios: Array[float] = []
	for runes: Array in [[[&"lingering", 1]], [[&"lingering", 1], [&"blood_magic", 3]]]:
		var stats := _dungeon_stats(runes)
		var spell := PulseStartSpell.create(_config, 0)
		var targets: Array[TargetCandidate] = [TargetCandidate.create("e0", Vector2.ZERO, 0.0)]
		var hit := spell.strike(stats, Vector2.ZERO, "e0", targets, _rng())[0]
		var ticks: Array[AbilityHit] = []
		for step in 20:
			ticks.append_array(spell.advance_ground(100.0, targets))
		assert_false(ticks.is_empty())
		assert_true(ticks[0].is_burn)
		ratios.append(ticks[0].amount / hit.amount)
	assert_almost_eq(ratios[1], ratios[0], 0.0001)


func test_the_strength_texts_name_the_values() -> void:
	var texts := UpgradeStrengthTexts.new()
	assert_eq(texts.validate(), [] as Array[String])
	assert_eq(
		_effect(&"blood_magic", 3).describe_strength(texts),
		"+4 % Leben als Schaden, −40 % Angriffsschaden"
	)
	assert_eq(
		_effect(&"storm_step", 2).describe_strength(texts),
		"+1,5 % je 10 Tempo über Basis, im Stand −20 %"
	)
	assert_eq(_effect(&"cold_precision", 1).describe_strength(texts), "+20 % Schaden, keine Krits")
	assert_eq(
		_effect(&"all_on_crit", 2).describe_strength(texts),
		"+60 % Krit-Schaden, ohne Krit −30 % Schaden"
	)
	assert_eq(
		_effect(&"life_spring", 1).describe_strength(texts),
		"+100 % Regeneration als Schaden, heilt nur 50 %"
	)


func test_the_effects_check_themselves() -> void:
	var broken_blood := LifeScalingDamageEffect.new()
	broken_blood.attack_price_percent = 100.0
	assert_eq(broken_blood.validate().size(), 1)
	var broken_storm := SpeedScalingDamageEffect.new()
	broken_storm.speed_step = 0.0
	assert_eq(broken_storm.validate().size(), 1)
	var broken_crit := CritOnlyEffect.new()
	broken_crit.crit_damage_bonus_percent = 0.0
	assert_eq(broken_crit.validate().size(), 1)
	assert_eq(NoCritEffect.new().validate(), [] as Array[String])
	assert_eq(RegenScalingDamageEffect.new().get_needed_tags(), AbilityTag.Tag.AREA)
	for rune_id in TRADE_RUNE_IDS:
		assert_eq(
			_rune(rune_id).power_dps_factor_by_level.slice(0, 3), [1.0, 1.0, 1.0] as Array[float]
		)
