extends GutTest

# Neu (PRD Elemente und Zustände 6.5, Nachbesserung 7b): Die Ansicht eines Gegners setzt das
# Material der Zustände nur neu, wenn sich die Zustände ändern (Leistung, 150 Gegner je Bild). Sie
# muss dabei jede Änderung zeigen: Beginn, Stärke (Kälte), Ende, und ohne Zustand den Farbton.

const SCENE: PackedScene = preload("res://src/features/dungeon/enemies/dungeon_enemies.tscn")
const MELEE_PATH: String = "res://src/config/dungeon/enemies/skeleton_melee.tres"
const CONFIG_PATH: String = "res://src/config/dungeon/dungeon_config.tres"
const RULES_PATH: String = "res://src/config/combat/status_effect_config.tres"
const TOLERANCE: float = 0.0001

var _horde: EnemyHorde
var _views: DungeonEnemies
var _rules: StatusEffectConfig
var _rng: RandomNumberGenerator


func before_each() -> void:
	AudioTestHelper.install_probe([] as Array[SoundEvent.Id])
	_horde = EnemyHorde.new()
	_rules = load(RULES_PATH) as StatusEffectConfig
	_rng = RandomNumberGenerator.new()
	_rng.seed = 5
	_views = SCENE.instantiate() as DungeonEnemies
	_views.setup(load(CONFIG_PATH) as DungeonConfig)
	add_child_autofree(_views)


func after_each() -> void:
	AudioTestHelper.restore()


func _sprite_of(enemy: DungeonEnemy) -> Sprite2D:
	return _views.get_enemy_view(enemy.id).get_sprite()


func _shown_conditions(enemy: DungeonEnemy) -> Vector4:
	return _sprite_of(enemy).get_instance_shader_parameter(
		ConditionLookMaterial.CONDITIONS_PARAMETER
	)


func _apply(enemy: DungeonEnemy, element: Element.Kind, damage: float) -> void:
	var status := StatusParams.for_element(_rules, element, 0.0)
	enemy.conditions.apply(status, damage, &"test", enemy.get_def().hp, false)


func test_the_material_follows_every_change_of_the_conditions() -> void:
	var enemy := _horde.spawn(load(MELEE_PATH) as EnemyDef, Vector2(100.0, 200.0), _rng)
	_views.sync(_horde)
	assert_null(_sprite_of(enemy).material, "ohne Zustand kein Material")

	_apply(enemy, Element.Kind.FIRE, 10.0)
	_views.sync(_horde)
	assert_not_null(_sprite_of(enemy).material)
	assert_eq(_shown_conditions(enemy), Vector4(1.0, 0.0, 0.0, 0.0))
	assert_eq(_sprite_of(enemy).self_modulate, Color.WHITE, "der Shader statt Farbton")

	# Kälte: 20 von 100 (Schaden = Kälte / Aufbau × Leben).
	_apply(enemy, Element.Kind.FROST, 20.0 / _rules.chill_buildup_factor * enemy.get_def().hp)
	_views.sync(_horde)
	assert_almost_eq(_shown_conditions(enemy).y, 0.2, TOLERANCE)
	_views.sync(_horde)
	assert_almost_eq(_shown_conditions(enemy).y, 0.2, TOLERANCE, "gleich bleibt gleich")

	enemy.conditions.advance(_rules.burn_duration_ms + _rules.chill_decay_delay_ms + 60000.0)
	_views.sync(_horde)
	assert_null(_sprite_of(enemy).material, "vorbei: Material weg")
	assert_eq(_sprite_of(enemy).self_modulate, enemy.get_condition_tint())
