extends ArenaCombatTestCase

# Neu (PRD Berufungen und Passivbaum 5.2, Etappe 6): die Schlüsselknoten im Boss-Kampf. Gleichklang
# über `BossArenaConditions.boost_hit`; Zauberecho (zweiter Wurf nach 0,2 s, Abklingzeit 80 %
# länger), Ruhepol (Flächen im Stillstand größer, in Bewegung kleiner) und Geisterhaut mit Aderlass
# (die Barriere zahlt, sonst fällt der Wurf aus) am `PlayerSpellcaster`. Werte aus der echten
# `passive_tree.tres`. PRD Zauber, Auslöser, Runenwörter 4.9 (Etappe 7): Herdenführer über
# `boost_hit`.

const CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const TREE_PATH: String = "res://src/config/meta/passive_tree.tres"
const CHAIN_LIGHTNING_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const BOSS: int = BossCharacter.BOSS_TARGET_ID
const TOLERANCE: float = 0.0001

var _status: StatusEffectConfig
var _tree: PassiveTreeConfig


func before_all() -> void:
	super.before_all()
	_status = load(CONFIG_PATH) as StatusEffectConfig
	_tree = load(TREE_PATH) as PassiveTreeConfig


func _rules(keystone_ids: Array[StringName]) -> CharacterRules:
	var rules: Array[PassiveRuleDef] = []
	for keystone in _tree.keystones:
		if keystone_ids.has(keystone.id):
			rules.append(keystone.bonus.rules[0])
	return CharacterRules.create(rules)


func _caster(
	arena: BossArena, rules: CharacterRules, bonuses: Array[CorruptionBonusDef] = []
) -> PlayerSpellcaster:
	var effects: Array[AbilityUpgradeEffect] = []
	for bonus in bonuses:
		effects.append(CorruptionBonusEffect.create(bonus, Element.Kind.NONE))
	var spell := ChainLightningArenaSpell.create(
		load(CHAIN_LIGHTNING_PATH) as ChainLightningConfig,
		BossFireballBoost.from_effects(effects, null, 0.0, Element.Kind.LIGHTNING)
	)
	var caster := PlayerSpellcaster.create(weapon_of(arena), player_of(arena), spell)
	add_child_autofree(caster)
	caster.refresh_stats(GameState.get_final_stats())
	caster._rules = rules
	return caster


func test_accord_in_the_arena_follows_the_element_of_the_hits() -> void:
	var boss := autofree(FakeMultiTargetBoss.new()) as FakeMultiTargetBoss
	boss.targets = [CombatTarget.create(BOSS, boss.get_hitbox(), CombatTarget.Kind.BOSS)]
	var boost := BossFireballBoost.new()
	boost.element = Element.Kind.FIRE
	var glue := BossArenaConditions.create(_status, boost, 0.0, boss, null)
	var vitals := PlayerVitals.create(100.0, null, _rules([&"gleichklang"]))
	glue.attach_player(vitals)
	glue.advance(16.0, boss.targets)
	var rule := vitals.get_rules().get_element_resonance()

	var first := glue.boost_hit(BOSS, DamageRoll.create(100.0, false)).damage
	var again := glue.boost_hit(BOSS, DamageRoll.create(100.0, false)).damage

	assert_almost_eq(first, 100.0, TOLERANCE)
	assert_almost_eq(again, 100.0 - rule.same_element_resistance_percent, TOLERANCE)


func test_spell_echo_casts_again_after_its_delay_and_lengthens_the_cooldown() -> void:
	var arena := build_arena()
	var aim := player_of(arena).position + Vector2(400.0, 0.0)
	var plain := _caster(arena, CharacterRules.create_empty())
	var echoing := _caster(arena, _rules([&"zauberecho"]))
	var rule := echoing._rules.get_spell_echo()

	echoing.launch_at(aim)
	assert_eq(echoing._pending_strikes.size(), 1)
	echoing._echoes.advance(rule.echo_delay_ms - 1.0)
	assert_eq(echoing._pending_strikes.size(), 1, "noch nicht")
	echoing._echoes.advance(1.0)
	assert_eq(echoing._pending_strikes.size(), 2, "das Echo")

	assert_almost_eq(
		echoing.get_cooldown_duration_ms(),
		plain.get_cooldown_duration_ms() * rule.get_cooldown_factor(),
		TOLERANCE
	)
	echoing.try_cast_at(aim)
	assert_almost_eq(
		echoing.get_cooldown().get_remaining_ms(), echoing.get_cooldown_duration_ms(), TOLERANCE
	)


func test_standstill_grows_the_areas_and_moving_shrinks_them() -> void:
	var arena := build_arena()
	var aim := player_of(arena).position + Vector2(400.0, 0.0)
	var caster := _caster(arena, _rules([&"ruhepol"]))

	caster._is_standing = true
	caster.launch_at(aim)
	caster._is_standing = false
	caster.launch_at(aim)

	assert_almost_eq(caster._pending_strikes[0].stats.area_scale, 1.5, TOLERANCE)
	assert_almost_eq(caster._pending_strikes[1].stats.area_scale, 0.75, TOLERANCE)


func test_ghost_skin_pays_bloodletting_with_the_barrier_or_the_cast_fails() -> void:
	var arena := build_arena()
	var aim := player_of(arena).position + Vector2(400.0, 0.0)
	var bloodletting := GameState.game_content.runes.corruption.get_bonus(&"bloodletting")
	var rules := _rules([&"geisterhaut"])
	var caster := _caster(arena, rules, [bloodletting] as Array[CorruptionBonusDef])
	var vitals := PlayerVitals.create(500.0, BarrierConfig.new(), rules)
	vitals.set_maximums(500.0, 0.0)
	caster._vitals = vitals
	var cost := 500.0 * (bloodletting as BloodlettingBonusDef).life_cost_percent / 100.0

	caster.launch_at(aim)
	assert_almost_eq(vitals.barrier, 300.0 - cost, TOLERANCE)
	assert_eq(caster._pending_strikes.size(), 1)

	vitals.barrier = cost / 2.0
	caster.launch_at(aim)
	assert_eq(caster._pending_strikes.size(), 1, "zu wenig Barriere: kein zweiter Wurf")
	assert_almost_eq(vitals.barrier, cost / 2.0, TOLERANCE)


func test_the_herd_leader_doubles_the_spirits_and_weakens_artworks_and_other_spells() -> void:
	var boss := autofree(FakeMultiTargetBoss.new()) as FakeMultiTargetBoss
	boss.targets = [CombatTarget.create(BOSS, boss.get_hitbox(), CombatTarget.Kind.BOSS)]
	var roll := DamageRoll.create(100.0, false)
	var spirits := BossArenaConditions.create(_status, BossFireballBoost.new(), 0.0, boss, null)
	spirits._is_companion_spell = true
	spirits.attach_player(PlayerVitals.create(100.0, null, _rules([&"herdenfuehrer"])))
	spirits.advance(16.0, boss.targets)
	var fireball := BossArenaConditions.create(_status, BossFireballBoost.new(), 0.0, boss, null)
	fireball.attach_player(PlayerVitals.create(100.0, null, _rules([&"herdenfuehrer"])))
	fireball.advance(16.0, boss.targets)

	assert_almost_eq(spirits.boost_hit(BOSS, roll).damage, 200.0, TOLERANCE, "Stoß eines Geists")
	assert_almost_eq(spirits.boost_hit(BOSS, roll, true).damage, 30.0, TOLERANCE, "Kunstwerk")
	assert_almost_eq(fireball.boost_hit(BOSS, roll).damage, 30.0, TOLERANCE, "anderer Zauber")


func test_the_arena_knows_from_the_tags_whether_the_spell_is_a_companion() -> void:
	var arena := build_arena()
	var spirits := EmberSpiritsArenaSpell.create(
		load("res://src/config/dungeon/ember_spirits_config.tres") as EmberSpiritsConfig,
		BossFireballBoost.new()
	)
	var spirit_caster := PlayerSpellcaster.create(weapon_of(arena), player_of(arena), spirits)
	add_child_autofree(spirit_caster)
	var chain_caster := _caster(arena, CharacterRules.create_empty())

	assert_true(BossArenaConditions.for_arena(spirit_caster, null, null)._is_companion_spell)
	assert_false(BossArenaConditions.for_arena(chain_caster, null, null)._is_companion_spell)
