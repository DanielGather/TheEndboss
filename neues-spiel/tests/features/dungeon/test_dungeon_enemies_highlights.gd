extends GutTest

# Neu (PRD Elemente und Zustände 6.5, Etappe 7a): Die Ansichten der Gegner spielen die Höhepunkte
# der Zustände aus dem Pool (`ElementHighlightPool`): Ein eingefrorener Gegner zerspringt beim
# Auftauen oder beim Tod, ein Krit auf einen geschockten Gegner holt einen Blitzeinschlag, ein
# übergesprungener Brand (Lauffeuer) zeigt eine Flammenzunge. Dazu je Zustand ein Auflege-Ton, nur
# beim Beginn.

const SCENE: PackedScene = preload("res://src/features/dungeon/enemies/dungeon_enemies.tscn")
const MELEE_PATH: String = "res://src/config/dungeon/enemies/skeleton_melee.tres"
const CONFIG_PATH: String = "res://src/config/dungeon/dungeon_config.tres"
const RULES_PATH: String = "res://src/config/combat/status_effect_config.tres"

var _horde: EnemyHorde
var _views: DungeonEnemies
var _rules: StatusEffectConfig
var _rng: RandomNumberGenerator


func before_each() -> void:
	(
		AudioTestHelper
		. install_probe(
			(
				[
					SoundEvent.Id.CONDITION_BURN,
					SoundEvent.Id.ENEMY_FROZEN,
					SoundEvent.Id.FREEZE_SHATTER,
					SoundEvent.Id.SHOCK_STRIKE,
					SoundEvent.Id.BURN_SPREAD,
				]
				as Array[SoundEvent.Id]
			)
		)
	)
	_horde = EnemyHorde.new()
	_rules = load(RULES_PATH) as StatusEffectConfig
	_rng = RandomNumberGenerator.new()
	_rng.seed = 3
	_views = SCENE.instantiate() as DungeonEnemies
	_views.setup(load(CONFIG_PATH) as DungeonConfig)
	add_child_autofree(_views)


func after_each() -> void:
	AudioTestHelper.restore()


func _spawn(position: Vector2) -> DungeonEnemy:
	return _horde.spawn(load(MELEE_PATH) as EnemyDef, position, _rng)


func _apply(enemy: DungeonEnemy, element: Element.Kind, damage: float) -> void:
	var status := StatusParams.for_element(_rules, element, 0.0)
	enemy.conditions.apply(status, damage, &"test", enemy.get_def().hp, false)


func _highlights(kind: Element.Kind) -> int:
	return _views.get_highlights().get_active_count(kind)


func test_a_thawing_enemy_shatters() -> void:
	var enemy := _spawn(Vector2(100.0, 200.0))
	_apply(enemy, Element.Kind.FROST, enemy.get_def().hp)
	_views.sync(_horde)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.ENEMY_FROZEN), 1)
	assert_eq(_highlights(Element.Kind.FROST), 0)

	enemy.conditions.chill.advance(_rules.freeze_duration_ms + 1.0)
	_views.sync(_horde)

	assert_eq(_highlights(Element.Kind.FROST), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.FREEZE_SHATTER), 1)


func test_a_frozen_enemy_that_vanishes_shatters() -> void:
	var enemy := _spawn(Vector2(100.0, 200.0))
	_apply(enemy, Element.Kind.FROST, enemy.get_def().hp)
	_views.sync(_horde)

	_views.sync(EnemyHorde.new())

	assert_eq(_highlights(Element.Kind.FROST), 1)


func test_a_crit_on_a_shocked_enemy_calls_a_lightning_strike() -> void:
	var enemy := _spawn(Vector2(100.0, 200.0))
	_apply(enemy, Element.Kind.LIGHTNING, 1.0)
	_views.sync(_horde)

	enemy.conditions.shock.crits_taken += 1
	_views.sync(_horde)

	assert_eq(_highlights(Element.Kind.LIGHTNING), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.SHOCK_STRIKE), 1)


func test_a_caught_burn_shows_a_flame_tongue() -> void:
	var dead := _spawn(Vector2(100.0, 200.0))
	var neighbour := _spawn(Vector2(140.0, 200.0))
	_apply(dead, Element.Kind.FIRE, 10.0)
	_views.sync(_horde)

	neighbour.conditions.burn.catch_from(dead.conditions.burn, 1.0, dead.position)
	_views.sync(_horde)

	assert_eq(_highlights(Element.Kind.FIRE), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.BURN_SPREAD), 1)


func test_the_burn_sound_plays_when_it_starts_not_on_every_hit() -> void:
	var enemy := _spawn(Vector2(100.0, 200.0))
	_apply(enemy, Element.Kind.FIRE, 10.0)
	_views.sync(_horde)
	_apply(enemy, Element.Kind.FIRE, 10.0)
	_views.sync(_horde)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.CONDITION_BURN), 1)


func test_the_frozen_look_grows_in() -> void:
	var enemy := _spawn(Vector2(100.0, 200.0))
	_apply(enemy, Element.Kind.FROST, enemy.get_def().hp)

	_views.sync(_horde)

	assert_gt(_views.get_enemy_view(enemy.id).freeze_grow_ms, 0.0)
