extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5): Das Zersplittern der Frostlanze ist eine
# Scherbenwolke bis zum Umkreis mit Licht. Nach `slow_start_ms` (50) läuft der Effekt
# `slow_duration_ms` (220) echt lang mit `slow_factor` (0,25), danach normal; „Animationen
# reduzieren“ lässt die Zeitlupe weg. Höchstens `max_shatters` (6) gleichzeitig. Im Dungeon zeigt
# `DungeonEnemies` es, wenn ein eingefrorener Gegner zersplittert (`EnemyChill.shatter`), statt des
# gewöhnlichen Auftauens. Werte aus der echten Config.

const CONFIG_PATH: String = "res://src/config/dungeon/frost_lance_config.tres"
const ENEMIES_SCENE_PATH: String = "res://src/features/dungeon/enemies/dungeon_enemies.tscn"
const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"

var _config: FrostLanceConfig
var _look: FrostLanceLook


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_config = load(CONFIG_PATH) as FrostLanceConfig
	_look = _config.look


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	AudioTestHelper.restore()


func _fx() -> FrostShatterFx:
	var fx := FrostShatterFx.create(_look)
	add_child_autofree(fx)
	return fx


func test_a_shatter_runs_slowed_for_a_moment_then_ends() -> void:
	var fx := _fx()
	assert_true(fx.play(Vector2(100, 100), _config.shatter_radius_px))
	assert_true(fx.is_lit())

	fx.advance(_look.slow_start_ms / 1000.0)
	fx.advance(0.1)

	var expected := (_look.slow_start_ms + 100.0 * _look.slow_factor) / _look.shatter_duration_ms
	assert_almost_eq(fx.get_progress(0), expected, 0.0001, "in der Zeitlupe")
	fx.advance(_look.shatter_duration_ms / 1000.0)
	fx.advance(_look.slow_duration_ms / 1000.0)
	assert_eq(fx.get_active_count(), 0)
	assert_false(fx.is_lit())


func test_reduced_motion_drops_the_slow_motion() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))
	var fx := _fx()
	fx.play(Vector2.ZERO, _config.shatter_radius_px)

	fx.advance(_look.slow_start_ms / 1000.0)
	fx.advance(0.1)

	assert_almost_eq(
		fx.get_progress(0), (_look.slow_start_ms + 100.0) / _look.shatter_duration_ms, 0.0001
	)


func test_no_more_shatters_than_allowed_run_at_once() -> void:
	var fx := _fx()
	for index in _look.max_shatters:
		assert_true(fx.play(Vector2(index * 10.0, 0.0), 100.0))

	assert_false(fx.play(Vector2.ZERO, 100.0))
	assert_eq(fx.get_active_count(), _look.max_shatters)


func test_a_shatter_sounds() -> void:
	AudioTestHelper.install_probe([SoundEvent.Id.FROST_LANCE_SHATTER] as Array[SoundEvent.Id])

	_fx().play(Vector2.ZERO, 100.0)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.FROST_LANCE_SHATTER), 1)


func test_in_the_dungeon_a_shattered_enemy_shows_the_shatter() -> void:
	var content := load(CONTENT_PATH) as DungeonContent
	var views := (load(ENEMIES_SCENE_PATH) as PackedScene).instantiate() as DungeonEnemies
	views.setup(content.dungeon_config)
	add_child_autofree(views)
	var horde := EnemyHorde.new()
	var enemy := horde.spawn(content.enemies[0], Vector2(200, 200), RandomNumberGenerator.new())
	var freeze := StatusParams.for_element(content.status_effects, Element.Kind.FROST, 0.0)
	enemy.conditions.apply(freeze, enemy.get_def().hp, &"test", enemy.get_def().hp, false)
	assert_true(enemy.conditions.chill.is_frozen())
	views.sync(horde)
	assert_eq(views.get_shatter_fx().get_active_count(), 0)

	enemy.conditions.chill.shatter()
	views.sync(horde)

	assert_eq(views.get_shatter_fx().get_active_count(), 1)


func test_a_frozen_enemy_the_lance_shatters_and_kills_at_once_still_shows_the_shatter() -> void:
	var content := load(CONTENT_PATH) as DungeonContent
	var views := (load(ENEMIES_SCENE_PATH) as PackedScene).instantiate() as DungeonEnemies
	views.setup(content.dungeon_config)
	add_child_autofree(views)
	var horde := EnemyHorde.new()
	var enemy := horde.spawn(content.enemies[0], Vector2(200, 200), RandomNumberGenerator.new())
	var freeze := StatusParams.for_element(content.status_effects, Element.Kind.FROST, 0.0)
	enemy.conditions.apply(freeze, enemy.get_def().hp, &"test", enemy.get_def().hp, false)
	views.sync(horde)

	enemy.conditions.chill.shatter()
	views.sync(EnemyHorde.new())

	assert_eq(views.get_shatter_fx().get_active_count(), 1, "statt des gewöhnlichen Eisblocks")
	assert_eq(views.get_highlights().get_active_count(Element.Kind.FROST), 0)
