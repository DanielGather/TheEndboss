extends GutTest

# Neu (PRD Talentbäume der Zauber 5, Etappe 3): die Kettenblitz-Talente der Ränge 1 bis 3 im
# Dungeon. Je Talent ein Test; die erwarteten Werte kommen aus den Feldern der Effekte und der
# echten Config des Kettenblitzes, nicht aus dem Code des Zaubers.

const CONFIG_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const BASE_DAMAGE: float = 10.0

var _config: ChainLightningConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as ChainLightningConfig


func _stats(
	talents: Array[AbilityUpgradeEffect], crit_chance: float = 0.0
) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_config,
		AbilityCharacterStats.create(BASE_DAMAGE, crit_chance, 2.0, 0.0, 0.0, 10.0),
		[] as Array[AbilityUpgradeEffect],
		null,
		talents
	)


## `count` Gegner in einer Reihe im Abstand `gap`; die Indizes in `shocked` sind geschockt.
func _row(count: int, gap: float, shocked: Array[int] = []) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in count:
		enemies.append(
			TargetCandidate.create(
				"e%d" % index, Vector2(100.0 + index * gap, 0.0), 0.0, shocked.has(index)
			)
		)
	return enemies


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return rng


func _first_damage() -> float:
	return BASE_DAMAGE * _config.base_damage_factor


func _strike(
	talents: Array[AbilityUpgradeEffect], enemies: Array[TargetCandidate]
) -> Array[AbilityHit]:
	var spell := ChainLightningStartSpell.create(_config, 0)
	return spell.strike(_stats(talents), Vector2.ZERO, "e0", enemies, _rng())


func _amounts(hits: Array[AbilityHit]) -> Array[float]:
	var amounts: Array[float] = []
	for hit in hits:
		amounts.append(hit.amount)
	return amounts


## Hochspannung (Rang 1): mehr Schaden für jeden Treffer der Kette.
func test_high_voltage_raises_the_damage_of_every_hit() -> void:
	var high_voltage := DamageBonusEffect.new()
	high_voltage.percent = 10.0

	var hits := _strike([high_voltage] as Array[AbilityUpgradeEffect], _row(2, 50.0))

	var first := _first_damage() * (1.0 + high_voltage.percent / 100.0)
	assert_almost_eq(hits[0].amount, first, 0.0001)
	assert_almost_eq(hits[1].amount, first * _config.jump_damage_percent / 100.0, 0.0001)


## Weitsprung (Rang 1): Ein Gegner knapp hinter dem Sprung-Umkreis der Config wird erreicht.
func test_long_jump_reaches_enemies_beyond_the_jump_radius_of_the_config() -> void:
	var long_jump := ChainJumpRadiusEffect.new()
	long_jump.percent = 25.0
	var gap := _config.jump_radius_px * (1.0 + long_jump.percent / 200.0)
	var enemies := _row(1 + _config.jump_count, gap)

	assert_eq(_strike([] as Array[AbilityUpgradeEffect], enemies).size(), 1)
	assert_eq(
		_strike([long_jump] as Array[AbilityUpgradeEffect], enemies).size(), 1 + _config.jump_count
	)


## Leitfähig (Rang 2): Ein Sprung auf einen geschockten Gegner verliert keinen Schaden, einer auf
## einen ungeschockten wie immer. Ohne das Talent zählt der Schock nicht.
func test_conductive_jumps_onto_shocked_enemies_lose_no_damage() -> void:
	var conductive := ConductiveEffect.new()
	var enemies := _row(4, 50.0, [1, 2] as Array[int])
	var jump_factor := _config.jump_damage_percent / 100.0

	var hits := _strike([conductive] as Array[AbilityUpgradeEffect], enemies)
	var plain := _strike([] as Array[AbilityUpgradeEffect], enemies)

	var shocked_factor := maxf(jump_factor, conductive.shocked_jump_percent / 100.0)
	var first := _first_damage()
	assert_almost_eq(hits[1].amount, first * shocked_factor, 0.0001)
	assert_almost_eq(hits[2].amount, first * shocked_factor * shocked_factor, 0.0001)
	assert_almost_eq(hits[3].amount, hits[2].amount * jump_factor, 0.0001)
	assert_almost_eq(plain[1].amount, first * jump_factor, 0.0001)


## Erdung (Rang 2): Der erste Einschlag macht mehr, jeder Sprung verliert mehr; die Sprünge wachsen
## wie bisher vom Schaden vor dem Zuschlag des ersten Einschlags.
func test_grounding_strengthens_the_first_strike_and_weakens_every_jump() -> void:
	var grounding := GroundingEffect.new()

	var hits := _strike([grounding] as Array[AbilityUpgradeEffect], _row(4, 50.0))

	var first := _first_damage()
	var jump_factor := (
		_config.jump_damage_percent / 100.0 * (1.0 - grounding.jump_loss_percent / 100.0)
	)
	assert_almost_eq(
		hits[0].amount, first * (1.0 + grounding.first_hit_bonus_percent / 100.0), 0.0001
	)
	for index in range(1, hits.size()):
		assert_almost_eq(hits[index].amount, first * pow(jump_factor, index), 0.0001)


## Erdung und die Rune Überspannung (Etappe 0, Zeile mit „(*)“ hier selbst geprüft): Beide Faktoren
## multiplizieren sich, am ersten Einschlag und an jedem Sprung.
func test_grounding_and_overvoltage_multiply() -> void:
	var grounding := GroundingEffect.new()
	var overvoltage := JumpGrowthEffect.new()

	var hits := _strike([overvoltage, grounding] as Array[AbilityUpgradeEffect], _row(3, 50.0))

	var first := _first_damage()
	var first_factor := (
		(1.0 - overvoltage.first_hit_price_percent / 100.0)
		* (1.0 + grounding.first_hit_bonus_percent / 100.0)
	)
	var jump_factor := (
		(1.0 + overvoltage.growth_percent / 100.0) * (1.0 - grounding.jump_loss_percent / 100.0)
	)
	assert_almost_eq(hits[0].amount, first * first_factor, 0.0001)
	assert_almost_eq(hits[2].amount, first * jump_factor * jump_factor, 0.0001)


## Statik (Rang 2): Je volle Stufe gelaufener Strecke mehr Schaden für den nächsten Wurf, höchstens
## bis zur Obergrenze; der Wurf verbraucht die Ladung.
func test_static_charges_the_next_cast_while_walking() -> void:
	var charge := StaticChargeEffect.new()
	var spell := ChainLightningStartSpell.create(_config, 0)
	var stats := _stats([charge] as Array[AbilityUpgradeEffect])
	spell.note_figure_position(Vector2.ZERO)
	spell.note_figure_position(Vector2(charge.step_px * 2.5, 0.0))

	var charged := spell.strike(stats, Vector2.ZERO, "e0", _row(2, 50.0), _rng())
	var spent := spell.strike(stats, Vector2.ZERO, "e0", _row(2, 50.0), _rng())
	spell.note_figure_position(Vector2(charge.step_px * 100.0, 0.0))
	var full := spell.strike(stats, Vector2.ZERO, "e0", _row(2, 50.0), _rng())

	var first := _first_damage()
	assert_almost_eq(
		charged[0].amount, first * (1.0 + 2.0 * charge.percent_per_step / 100.0), 0.0001
	)
	assert_almost_eq(
		charged[1].amount, charged[0].amount * _config.jump_damage_percent / 100.0, 0.0001
	)
	assert_almost_eq(spent[0].amount, first, 0.0001, "die Ladung ist verbraucht")
	assert_almost_eq(full[0].amount, first * (1.0 + charge.max_percent / 100.0), 0.0001)


## Rückschlag (Rang 3): Am Ende der Kette springt der Blitz zum ersten Ziel zurück und trifft es
## mit seinem Anteil des ersten Einschlags. Ohne Sprung gibt es keinen Rückschlag.
func test_backlash_returns_to_the_first_target_at_the_end_of_the_chain() -> void:
	var backlash := ReturnStrikeEffect.new()
	var talents: Array[AbilityUpgradeEffect] = [ConductiveEffect.new(), backlash]
	var spell := ChainLightningStartSpell.create(_config, 0)
	var enemies := _row(1 + _config.jump_count, 50.0)

	var hits := spell.strike(_stats(talents), Vector2.ZERO, "e0", enemies, _rng())

	assert_eq(hits.size(), 2 + _config.jump_count)
	assert_eq(hits[-1].target_id, "e0")
	assert_almost_eq(
		hits[-1].amount, _first_damage() * backlash.return_damage_percent / 100.0, 0.0001
	)
	assert_eq(spell.get_last_path()[-1], enemies[0].position, "der Blitz kehrt sichtbar zurück")
	assert_eq(_strike(talents, _row(1, 50.0)).size(), 1)


## Nachzucken (Rang 3): Jeder Treffer zuckt nach der Zeit des Talents noch einmal mit seinem
## Anteil nach, als Takt (kein Zustand, kein Auslöser), dem Kettenblitz zugeordnet; ein toter Gegner
## zuckt nicht, ein Zucken zuckt nicht weiter.
func test_twitch_hits_again_after_its_delay() -> void:
	var twitch := TwitchEffect.new()
	var spell := ChainLightningStartSpell.create(_config, 0)
	var enemies := _row(3, 50.0)
	var hits := spell.strike(
		_stats([twitch] as Array[AbilityUpgradeEffect]), Vector2.ZERO, "e0", enemies, _rng()
	)
	var survivors: Array[TargetCandidate] = [enemies[0], enemies[1]]

	var early := spell.advance_ground(twitch.delay_ms - 1.0, survivors)
	var due := spell.advance_ground(1.0, survivors)
	var later := spell.advance_ground(twitch.delay_ms * 2.0, survivors)

	assert_true(early.is_empty())
	assert_eq(due.size(), 2, "e2 ist tot")
	for index in due.size():
		assert_eq(due[index].target_id, hits[index].target_id)
		assert_almost_eq(
			due[index].amount, hits[index].amount * twitch.damage_percent / 100.0, 0.0001
		)
		assert_true(due[index].is_burn, "ein Takt: kein Zustand, kein Auslöser")
		assert_true(due[index].is_minor_tick, "zählt für Kunstwerke nicht als Treffer")
		assert_false(due[index].is_crit)
		assert_eq(due[index].element, Element.Kind.LIGHTNING)
		assert_eq(due[index].source_ability_id, AbilityHit.SOURCE_CHAIN_LIGHTNING)
	assert_true(later.is_empty())


## Entladung (Rang 3): Mit voller Ladung der Statik trifft der erste Einschlag sicher kritisch,
## die Sprünge würfeln weiter selbst. Mit halber Ladung nicht, mit Kalter Präzision nie.
func test_discharge_makes_the_first_strike_critical_at_full_charge() -> void:
	var charge := StaticChargeEffect.new()
	var full_walk := charge.step_px * charge.max_percent / charge.percent_per_step
	var talents: Array[AbilityUpgradeEffect] = [charge, DischargeEffect.new()]
	var stats := _stats(talents)

	var full := _strike_after_walk(stats, full_walk)
	var half := _strike_after_walk(stats, full_walk / 2.0)
	var cold := _strike_after_walk(
		_stats([NoCritEffect.new(), charge, DischargeEffect.new()] as Array[AbilityUpgradeEffect]),
		full_walk
	)

	assert_true(full[0].is_crit)
	assert_almost_eq(
		full[0].amount,
		_first_damage() * (1.0 + charge.max_percent / 100.0) * stats.crit_damage,
		0.0001
	)
	assert_false(full[1].is_crit)
	assert_false(half[0].is_crit)
	assert_false(cold[0].is_crit)


func _strike_after_walk(stats: EffectiveAbilityStats, walk_px: float) -> Array[AbilityHit]:
	var spell := ChainLightningStartSpell.create(_config, 0)
	spell.note_figure_position(Vector2.ZERO)
	spell.note_figure_position(Vector2(walk_px, 0.0))
	return spell.strike(stats, Vector2.ZERO, "e0", _row(3, 50.0), _rng())


## Die Talente gehen mit jeder Abwandlung der Werte mit (Spiegelbild, Ruhepol, Zauberecho).
func test_the_talents_survive_every_adaptation_of_the_stats() -> void:
	var stats := _stats([GroundingEffect.new()] as Array[AbilityUpgradeEffect])

	assert_same(stats.with_damage_factor(0.5).chain_talents, stats.chain_talents)
	assert_gt(stats.chain_talents.first_hit_bonus_percent, 0.0)


## Die Ziele der Horde sagen, ob ein Gegner geschockt ist (für Leitfähig).
func test_the_targets_of_the_horde_know_who_is_shocked() -> void:
	var horde := EnemyHorde.new()
	var rng := _rng()
	var calm := horde.spawn(EnemyFixture.build_melee(), Vector2.ZERO, rng)
	var shocked := horde.spawn(EnemyFixture.build_melee(), Vector2(50.0, 0.0), rng)
	shocked.conditions.shock.remaining_ms = 500.0

	var targets := horde.get_targets()

	assert_eq(targets[0].id, str(calm.id))
	assert_false(targets[0].is_shocked)
	assert_true(targets[1].is_shocked)
