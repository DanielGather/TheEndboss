extends ArenaCombatTestCase

# Neu (PRD Elemente und Zustände 6.5, Etappe 7a): Höhepunkte im Boss-Kampf aus dem Pool
# (`ElementHighlightPool` in der Ebene der Zahlen): Ein Krit auf den geschockten Boss holt einen
# Blitzeinschlag, ein Treffer auf den spröden Boss schlägt Eissplitter heraus, und wenn „spröde“
# endet, springt das Eis vom Boss ab.

const CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const NUMBER_SCENE: PackedScene = preload("res://src/features/boss_arena/damage_number.tscn")
const ELEMENT_CONFIG_PATH: String = "res://src/config/combat/element_config.tres"
const BOSS: int = BossCharacter.BOSS_TARGET_ID

var _rules: StatusEffectConfig
var _layer: Node2D


func before_all() -> void:
	super.before_all()
	_rules = load(CONFIG_PATH) as StatusEffectConfig


func before_each() -> void:
	super.before_each()
	_layer = add_child_autofree(Node2D.new()) as Node2D


func _glue(element: Element.Kind) -> BossArenaConditions:
	var boost := BossFireballBoost.new()
	boost.element = element
	var boss := autofree(FakeMultiTargetBoss.new()) as FakeMultiTargetBoss
	boss.targets = [CombatTarget.create(BOSS, boss.get_hitbox(), CombatTarget.Kind.BOSS)]
	return BossArenaConditions.create(
		_rules, boost, 0.0, boss, null, load(ELEMENT_CONFIG_PATH) as ElementConfig
	)


func _hit(glue: BossArenaConditions, roll: DamageRoll) -> void:
	var dealt := glue.boost_hit(BOSS, roll)
	glue.show_number(NUMBER_SCENE, _layer, Vector2(10.0, 20.0), dealt, BOSS, false)


func _active(glue: BossArenaConditions, kind: Element.Kind) -> int:
	var pool := glue.get_highlights()
	return pool.get_active_count(kind) if pool != null else 0


func test_a_crit_on_the_shocked_boss_calls_a_lightning_strike() -> void:
	var glue := _glue(Element.Kind.LIGHTNING)
	glue.register_hit(BOSS, DamageRoll.create(10.0, false), false)

	_hit(glue, DamageRoll.create(20.0, false))
	assert_eq(_active(glue, Element.Kind.LIGHTNING), 0, "ohne Krit nichts")
	_hit(glue, DamageRoll.create(20.0, true))

	assert_eq(_active(glue, Element.Kind.LIGHTNING), 1)
	assert_true(glue.get_highlights().get_parent() == _layer)


func test_a_hit_on_the_brittle_boss_knocks_out_shards() -> void:
	var glue := _glue(Element.Kind.FROST)
	glue.register_hit(BOSS, DamageRoll.create(1.0e9, false), false)
	assert_true(glue.get_conditions().get_target(BOSS).frost.is_brittle())

	_hit(glue, DamageRoll.create(20.0, false))

	assert_eq(_active(glue, Element.Kind.FROST), 1)
