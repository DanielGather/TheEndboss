extends ArenaCombatTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 4.1, Etappe 1): die Frostlanze im Boss-Kampf. Ihre Treffer
# füllen die Frostleiste doppelt so schnell. Trifft die Lanze direkt einen spröden Boss, zerspringt
# Eis: 60 % des Treffers zusätzlich als Frostschaden am Boss und an Adds im Umkreis 120 (sie kommen
# wie Brand-Takte zurück, mit dem Faktor von Spröde); „spröde“ endet dadurch nicht. Effekt-Treffer
# (Explosion, Zwilling) zersplittern nicht. Werte aus den echten Configs.

const STATUS_PATH: String = "res://src/config/combat/status_effect_config.tres"
const LANCE_PATH: String = "res://src/config/dungeon/frost_lance_config.tres"
const NUMBER_SCENE: PackedScene = preload("res://src/features/boss_arena/damage_number.tscn")
const BOSS: int = BossCharacter.BOSS_TARGET_ID
const ADD: int = 7
const FAR_ADD: int = 8
const TOLERANCE: float = 0.0001

var _rules: StatusEffectConfig
var _lance: FrostLanceConfig


func before_all() -> void:
	super.before_all()
	_rules = load(STATUS_PATH) as StatusEffectConfig
	_lance = load(LANCE_PATH) as FrostLanceConfig


func _lance_boost() -> BossFireballBoost:
	var boost := BossFireballBoost.new()
	boost.element = Element.Kind.FROST
	FrostLanceArenaSpell.apply_lance(boost, _lance)
	return boost


func _fake_boss() -> FakeMultiTargetBoss:
	var boss := autofree(FakeMultiTargetBoss.new()) as FakeMultiTargetBoss
	var center := boss.get_hitbox().center
	boss.targets = [
		CombatTarget.create(BOSS, boss.get_hitbox(), CombatTarget.Kind.BOSS),
		CombatTarget.create(
			ADD,
			CircleHitbox.create(center + Vector2(boss.get_hitbox().radius + 60.0, 0.0), 20.0),
			CombatTarget.Kind.ADD
		),
		CombatTarget.create(
			FAR_ADD, CircleHitbox.create(center + Vector2(0.0, 900.0), 20.0), CombatTarget.Kind.ADD
		),
	]
	return boss


## Ein Treffer des Zaubers wie in der Arena: Wurf, Zustand, und als direkter Treffer gemeldet.
func _direct_hit(glue: BossArenaConditions, target_id: int, damage: float) -> void:
	var roll := DamageRoll.create(damage, false)
	glue.boost_hit(target_id, roll)
	glue.register_hit(target_id, roll, false)
	glue.note_direct_hit(Vector2.ZERO, roll, target_id)


func _make_brittle(glue: BossArenaConditions, boss: FakeMultiTargetBoss) -> void:
	glue.register_hit(BOSS, DamageRoll.create(boss.get_max_hp(), false), false)
	assert_true(glue.get_conditions().get_target(BOSS).frost.is_brittle())


func test_the_lance_fills_the_frost_bar_twice_as_fast() -> void:
	var boss := _fake_boss()
	var glue := BossArenaConditions.create(_rules, _lance_boost(), 0.0, boss, null)

	_direct_hit(glue, BOSS, 1.0)

	var expected := 1.0 / boss.get_max_hp() * _rules.boss_buildup_factor * _lance.chill_factor
	assert_lt(expected, BossFrostGauge.MAX_FROST, "noch nicht spröde")
	assert_almost_eq(glue.get_conditions().get_target(BOSS).frost.frost, expected, TOLERANCE)


func test_a_direct_hit_on_the_brittle_boss_shatters_ice_on_boss_and_near_adds() -> void:
	var boss := _fake_boss()
	var glue := BossArenaConditions.create(_rules, _lance_boost(), 0.0, boss, null)
	_make_brittle(glue, boss)

	_direct_hit(glue, BOSS, 100.0)
	var ticks := glue.advance(16.0, boss.targets)

	var shard := 100.0 * _lance.shatter_damage_percent / 100.0
	var brittle := 1.0 + _rules.brittle_damage_taken_percent / 100.0
	var by_target: Dictionary[int, float] = {}
	for tick in ticks:
		by_target[tick.target_id] = by_target.get(tick.target_id, 0.0) + tick.damage
	assert_almost_eq(by_target.get(BOSS, 0.0), shard * brittle, TOLERANCE)
	assert_almost_eq(by_target.get(ADD, 0.0), shard, TOLERANCE)
	assert_false(by_target.has(FAR_ADD), "außerhalb des Umkreises")
	assert_true(glue.get_conditions().get_target(BOSS).frost.is_brittle(), "spröde bleibt")


# Etappe 5: Das Zersplittern ist in der Ebene der Zahlen zu sehen (`FrostShatterFx`), um die Mitte
# des Bosses.
func test_the_shatter_is_shown_in_the_number_layer() -> void:
	var boss := _fake_boss()
	var glue := BossArenaConditions.create(_rules, _lance_boost(), 0.0, boss, null)
	var layer := add_child_autofree(Node2D.new()) as Node2D
	_make_brittle(glue, boss)

	_direct_hit(glue, BOSS, 100.0)
	glue.show_number(
		NUMBER_SCENE, layer, Vector2.ZERO, DamageRoll.create(100.0, false), BOSS, false
	)
	glue.advance(16.0, boss.targets)

	var shatter_fx := layer.get_node_or_null("FrostShatterFx") as FrostShatterFx
	assert_not_null(shatter_fx)
	assert_eq(shatter_fx.get_active_count(), 1)


func test_no_shatter_on_a_boss_that_is_not_brittle() -> void:
	var boss := _fake_boss()
	var glue := BossArenaConditions.create(_rules, _lance_boost(), 0.0, boss, null)

	_direct_hit(glue, BOSS, 100.0)

	assert_eq(glue.advance(16.0, boss.targets).size(), 0)


func test_the_hit_that_makes_the_boss_brittle_does_not_shatter() -> void:
	var boss := _fake_boss()
	var glue := BossArenaConditions.create(_rules, _lance_boost(), 0.0, boss, null)

	_direct_hit(glue, BOSS, boss.get_max_hp())

	assert_true(glue.get_conditions().get_target(BOSS).frost.is_brittle())
	assert_eq(glue.advance(16.0, boss.targets).size(), 0)


func test_an_effect_hit_on_the_brittle_boss_does_not_shatter() -> void:
	var boss := _fake_boss()
	var glue := BossArenaConditions.create(_rules, _lance_boost(), 0.0, boss, null)
	_make_brittle(glue, boss)
	var roll := DamageRoll.create(100.0, false)

	glue.boost_hit(BOSS, roll)
	glue.register_hit(BOSS, roll, false)

	assert_eq(glue.advance(16.0, boss.targets).size(), 0)


func test_without_the_lance_nothing_shatters_and_frost_fills_normally() -> void:
	var boss := _fake_boss()
	var boost := BossFireballBoost.new()
	boost.element = Element.Kind.FROST
	var glue := BossArenaConditions.create(_rules, boost, 0.0, boss, null)

	_direct_hit(glue, BOSS, 1.0)
	var expected := 1.0 / boss.get_max_hp() * _rules.boss_buildup_factor
	assert_almost_eq(glue.get_conditions().get_target(BOSS).frost.frost, expected, TOLERANCE)
	_make_brittle(glue, boss)
	_direct_hit(glue, BOSS, 100.0)
	assert_eq(glue.advance(16.0, boss.targets).size(), 0)
