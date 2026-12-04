extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.3, Etappe 3): die Glutgeister im Boss-Kampf. Sie greifen
# Boss und Diener im Umkreis von selbst an (sitzt die Figur im Käfig, die Käfigwand); mit `fire`
# gehalten stürzen sie sich auf das Ziel am Mauszeiger, gleich wie weit, mit Zuschlag. Ein
# Angriffstakt ist ein Wurf, jeder Stoß ein Treffer. Werte aus der echten Config.

const CONFIG_PATH: String = "res://src/config/dungeon/ember_spirits_config.tres"
const FRAME_MS: float = 100.0
const BODY: Vector2 = Vector2(500, 500)
const ATTACK: float = 100.0

var _config: EmberSpiritsConfig
var _catalog: RuneCatalog
var _spell: EmberSpiritsArenaSpell
var _rng: RandomNumberGenerator


func before_all() -> void:
	_config = load(CONFIG_PATH) as EmberSpiritsConfig
	_catalog = load("res://src/config/runes/rune_catalog.tres") as RuneCatalog


func before_each() -> void:
	_spell = _create()
	_rng = RandomNumberGenerator.new()
	_rng.seed = 3


func _create(effects: Array[AbilityUpgradeEffect] = []) -> EmberSpiritsArenaSpell:
	var boost := BossFireballBoost.from_effects(effects, null, 0.0, Element.Kind.FIRE)
	return EmberSpiritsArenaSpell.create(_config, boost)


func _stats(reduction: float = 0.0) -> SpellCombatStats:
	return SpellCombatStats.create(ATTACK, 0.0, 2.0, reduction)


func _target(id: int, center: Vector2, kind: CombatTarget.Kind) -> CombatTarget:
	return CombatTarget.create(id, CircleHitbox.create(center, 40.0), kind)


func _lead(
	frames: int,
	targets: Array[CombatTarget],
	aim: Vector2 = Vector2.ZERO,
	is_commanded: bool = false,
	reduction: float = 0.0
) -> Array[SpellImpact]:
	var impacts: Array[SpellImpact] = []
	for frame in frames:
		impacts.append_array(
			_spell.lead(FRAME_MS, BODY, aim, is_commanded, targets, _stats(reduction), _rng)
		)
	return impacts


func test_they_attack_boss_and_adds_nearby_on_their_own() -> void:
	var targets: Array[CombatTarget] = [
		_target(1, BODY + Vector2(400, 0), CombatTarget.Kind.BOSS),
		_target(2, BODY + Vector2(200, 0), CombatTarget.Kind.ADD),
		_target(3, BODY + Vector2(100, 0), CombatTarget.Kind.SEAL),
	]

	var impacts := _lead(1, targets)

	assert_eq(impacts.size(), 2, "zwei Geister, sofort")
	assert_eq(impacts[0].target_index, 1, "das Add zuerst, es ist näher")
	assert_eq(impacts[1].target_index, 0, "dann der Boss")
	assert_almost_eq(impacts[0].damage_roll.damage, ATTACK * _config.base_damage_factor, 0.0001)
	assert_almost_eq(impacts[1].damage_roll.damage, ATTACK * _config.base_damage_factor, 0.0001)
	assert_false(impacts[0].is_repeat, "der erste Stoß je Takt zählt für Boss-Mechaniken")
	assert_true(impacts[1].is_repeat, "die übrigen sind Effekt-Treffer (Spiegelschild)")
	assert_eq(_spell.take_started_casts(), 1)
	assert_eq(_spell.strike(BODY, BODY, targets, _stats(), _rng).size(), 0, "du zauberst nicht")


func test_a_boss_beyond_their_range_is_left_alone() -> void:
	var far := _config.arena_range_px + 200.0
	var targets: Array[CombatTarget] = [_target(1, BODY + Vector2(far, 0), CombatTarget.Kind.BOSS)]

	assert_eq(_lead(20, targets).size(), 0)
	assert_eq(_spell.take_started_casts(), 0)


func test_the_cooldown_reduction_speeds_up_the_attacks() -> void:
	var targets: Array[CombatTarget] = [_target(1, BODY + Vector2(200, 0), CombatTarget.Kind.BOSS)]

	var slow := _lead(30, targets).size()
	_spell = _create()
	var fast := _lead(30, targets, Vector2.ZERO, false, 0.5).size()

	assert_eq(slow, 6, "Takte bei 0, 1,2 und 2,4 s")
	assert_eq(fast, 10, "Takte alle 0,6 s")


func test_a_command_sends_all_spirits_to_the_target_at_the_mouse_with_a_bonus() -> void:
	var seal_center := BODY + Vector2(1200, 0)
	var targets: Array[CombatTarget] = [
		_target(1, BODY + Vector2(200, 0), CombatTarget.Kind.BOSS),
		_target(2, seal_center, CombatTarget.Kind.SEAL),
	]

	var impacts := _lead(1, targets, seal_center + Vector2(60, 0), true)

	assert_eq(impacts.size(), 2)
	var bonus := 1.0 + _config.command_damage_bonus_percent / 100.0
	for impact in impacts:
		assert_eq(impact.target_index, 1, "das Siegel am Mauszeiger, gleich wie weit")
		assert_almost_eq(
			impact.damage_roll.damage, ATTACK * _config.base_damage_factor * bonus, 0.0001
		)


func test_a_command_beside_any_target_holds_the_spirits_back() -> void:
	var targets: Array[CombatTarget] = [_target(1, BODY + Vector2(200, 0), CombatTarget.Kind.BOSS)]

	assert_eq(_lead(10, targets, BODY + Vector2(0, 900), true).size(), 0, "sie halten inne")
	assert_eq(_lead(1, targets).size(), 2, "losgelassen: sofort wieder")


func test_caged_they_attack_the_cage_wall() -> void:
	var targets: Array[CombatTarget] = [
		_target(1, BODY + Vector2(200, 0), CombatTarget.Kind.BOSS),
		CombatTarget.create(2, CircleHitbox.create(BODY, 120.0), CombatTarget.Kind.CAGE),
	]

	var impacts := _lead(1, targets, BODY + Vector2(200, 0), true)

	assert_eq(impacts.size(), 2)
	for impact in impacts:
		assert_eq(impact.target_index, 1, "die Käfigwand, auch gegen den Befehl")


func test_burnout_explosions_are_effect_hits() -> void:
	var burnout := _catalog.get_support_rune(&"burnout")
	var effects: Array[AbilityUpgradeEffect] = [burnout.get_effect(1)]
	_spell = _create(effects)
	var targets: Array[CombatTarget] = [_target(1, BODY + Vector2(200, 0), CombatTarget.Kind.BOSS)]

	var impacts := _lead(30, targets)

	var burst_damage := ATTACK * _config.base_damage_factor * 1.5
	var explosions: Array[SpellImpact] = []
	for impact in impacts:
		if is_equal_approx(impact.damage_roll.damage, burst_damage):
			explosions.append(impact)
	assert_eq(explosions.size(), 1, "Geist 1 erlischt nach 3 s")
	assert_true(explosions[0].is_repeat, "ein Effekt-Treffer")


func test_the_price_of_the_pack_weakens_each_spirit() -> void:
	var pack := _catalog.get_support_rune(&"pack")
	var effects: Array[AbilityUpgradeEffect] = [
		pack.get_effect(1), DamagePriceEffect.create(pack.get_damage_cost_percent(1))
	]
	_spell = _create(effects)
	var targets: Array[CombatTarget] = [_target(1, BODY + Vector2(200, 0), CombatTarget.Kind.BOSS)]

	var impacts := _lead(1, targets)

	assert_eq(impacts.size(), 3)
	for impact in impacts:
		assert_almost_eq(
			impact.damage_roll.damage, ATTACK * _config.base_damage_factor * 0.85, 0.0001
		)


func test_the_pack_adds_spirits() -> void:
	var pack := _catalog.get_support_rune(&"pack")
	var effects: Array[AbilityUpgradeEffect] = [pack.get_effect(3)]
	_spell = _create(effects)

	assert_eq(_spell.get_spirit_count(), 4)


func test_the_soul_harvest_counts_only_the_first_strike_of_an_attack() -> void:
	var pack := _catalog.get_support_rune(&"pack")
	var effects: Array[AbilityUpgradeEffect] = [pack.get_effect(3)]
	var boost := BossFireballBoost.from_effects(effects, null, 0.0, Element.Kind.FIRE)
	var harvest := StaffTraitSoulHarvest.new()
	harvest.duration_s = 100.0
	harvest.max_stacks = 50
	boost.soul_harvest = harvest
	_spell = EmberSpiritsArenaSpell.create(_config, boost)
	var targets: Array[CombatTarget] = [_target(1, BODY + Vector2(200, 0), CombatTarget.Kind.BOSS)]

	var first := _lead(1, targets)
	var takt_frames := int(_config.base_cooldown_ms / FRAME_MS)
	var second := _lead(takt_frames, targets)

	assert_eq(first.size(), 4, "vier Geister mit Rudel Stufe 3")
	assert_eq(second.size(), 4, "der nächste Angriffstakt")
	var one_stack := 1.0 + harvest.damage_percent_per_stack / 100.0
	assert_almost_eq(
		second[0].damage_roll.damage,
		ATTACK * _config.base_damage_factor * one_stack,
		0.0001,
		"ein Stapel je Angriffstakt, nicht je Stoß"
	)
