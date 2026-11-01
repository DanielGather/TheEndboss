extends GutTest

# Neu: die Ansicht je Archetyp (`skeleton_archer.tscn`, `ghostfire.tscn`) mit den echten Configs und
# Sheets, und dass jeder Gegner des Spiels eine Szene hat.

const SCENE: PackedScene = preload("res://src/features/dungeon/enemies/dungeon_enemies.tscn")
const RANGED_PATH: String = "res://src/config/dungeon/enemies/goblin_ranged.tres"
const MAGE_PATH: String = "res://src/config/dungeon/enemies/cultist_mage.tres"
const CONFIG_PATH: String = "res://src/config/dungeon/dungeon_config.tres"
const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"

var _horde: EnemyHorde
var _views: DungeonEnemies
var _config: DungeonConfig
var _rng: RandomNumberGenerator


func before_each() -> void:
	_horde = EnemyHorde.new()
	_config = load(CONFIG_PATH) as DungeonConfig
	_rng = RandomNumberGenerator.new()
	_rng.seed = 2
	_views = SCENE.instantiate() as DungeonEnemies
	_views.setup(_config)
	add_child_autofree(_views)


func _player(position: Vector2 = Vector2(1500.0, 800.0)) -> CircleHitbox:
	return CircleHitbox.create(position, 18.0)


func test_every_enemy_of_the_game_has_a_view_scene_of_its_archetype() -> void:
	var content := load(CONTENT_PATH) as DungeonContent
	var scenes := _views.view_scenes

	for enemy_def in content.enemies:
		assert_true(scenes.has(enemy_def.id), enemy_def.id)
		var view := scenes[enemy_def.id].instantiate() as EnemyView
		assert_not_null(view, enemy_def.id)
		view.free()


func test_the_archer_walks_with_its_walk_sheet() -> void:
	var enemy := _horde.spawn(load(RANGED_PATH) as EnemyDef, Vector2(600.0, 800.0), _rng)
	_views.sync(_horde)

	var view := _views.get_enemy_view(enemy.id)
	var sprite_def := enemy.get_def().get_sprite() as RangedSpriteDef

	assert_true(view is RangedEnemyView)
	assert_same(view.get_sprite().texture, sprite_def.walk.sheet)
	assert_eq(view.get_sprite().offset, Vector2(-50.0, -58.0))


func test_a_shooting_archer_shows_the_attack_sheet_at_its_frame() -> void:
	var enemy := _horde.spawn(load(RANGED_PATH) as EnemyDef, Vector2(600.0, 800.0), _rng)
	enemy.has_entered_world = true
	_horde.update(3000.0, _player(), _config, _rng)
	_horde.update(500.0, _player(), _config, _rng)
	_views.sync(_horde)
	var sprite_def := enemy.get_def().get_sprite() as RangedSpriteDef

	var sprite := _views.get_enemy_view(enemy.id).get_sprite()

	assert_same(sprite.texture, sprite_def.attack.sheet)
	assert_eq(sprite.region_rect.position.x, 600.0, "500 ms bei 12 fps: Bild 7")


## Ein Magier bei (600, 800), schon in der Welt; die Figur steht 700 rechts (er bleibt stehen).
func _spawn_mage() -> MageDungeonEnemy:
	var enemy := _horde.spawn(load(MAGE_PATH) as EnemyDef, Vector2(600.0, 800.0), _rng)
	enemy.has_entered_world = true
	return enemy as MageDungeonEnemy


func test_the_floating_mage_shows_its_flying_sheet_and_no_beam() -> void:
	var enemy := _spawn_mage()
	_views.sync(_horde)
	var view := _views.get_enemy_view(enemy.id) as MageEnemyView
	var sprite_def := enemy.get_def().get_sprite() as MageSpriteDef

	assert_same(view.get_sprite().texture, sprite_def.walk.sheet)
	assert_false(view.get_beam().visible)


func test_in_the_telegraph_the_mage_winds_up_and_the_beam_line_shows_faintly_without_arc() -> void:
	var enemy := _spawn_mage()
	_horde.update(1500.0, _player(Vector2(1300.0, 800.0)), _config, _rng)
	_views.sync(_horde)
	var view := _views.get_enemy_view(enemy.id) as MageEnemyView
	var sprite_def := enemy.get_def().get_sprite() as MageSpriteDef
	var beam := view.get_beam()

	assert_eq(view.get_sprite().region_rect.position.x, 200.0, "Cast-Bild 3 (Vorwarnung)")
	assert_true(beam.visible)
	assert_almost_eq(beam.modulate.a, 0.6, 0.001)
	assert_false(beam.get_arc().visible)
	assert_eq(beam.get_body().region_rect, Rect2(14.0, 41.0, 86.0, 3.0), "Strahl-Bild 1")
	assert_eq(beam.global_position, enemy.get_laser().get_beam_origin())
	assert_same(beam.get_body().texture, sprite_def.beam_texture)


func test_the_active_beam_is_stretched_to_the_damage_zone_with_its_arc() -> void:
	# Länge 1200 minus Körper-Versatz 6: 1194 auf 86 Pixel; Breite 12 auf 3 Pixel (FIT_HITBOX).
	var enemy := _spawn_mage()
	_horde.update(1500.0, _player(Vector2(1300.0, 800.0)), _config, _rng)
	_horde.update(500.0, _player(Vector2(1300.0, 800.0)), _config, _rng)
	_views.sync(_horde)
	var beam := (_views.get_enemy_view(enemy.id) as MageEnemyView).get_beam()

	assert_almost_eq(beam.modulate.a, 1.0, 0.001)
	assert_true(beam.get_arc().visible)
	assert_eq(beam.get_arc().region_rect, Rect2(100.0, 32.0, 14.0, 22.0), "Strahl-Bild 2")
	assert_eq(beam.get_body().position, Vector2(6.0, 0.0))
	assert_almost_eq(beam.get_body().scale.x, 1194.0 / 86.0, 0.0001)
	assert_almost_eq(beam.get_body().scale.y, 4.0, 0.0001)
	assert_almost_eq(beam.rotation, 0.0, 0.0001, "nach rechts")


func test_after_the_beam_it_fades_with_its_end_frame_and_disappears() -> void:
	var enemy := _spawn_mage()
	for duration_ms: float in [1500.0, 500.0, 2500.0]:
		_horde.update(duration_ms, _player(Vector2(1300.0, 800.0)), _config, _rng)
	_views.sync(_horde)
	var beam := (_views.get_enemy_view(enemy.id) as MageEnemyView).get_beam()
	assert_eq(beam.get_body().region_rect.position.x, 214.0, "Strahl-Bild 3")
	assert_false(beam.get_arc().visible)

	_horde.update(150.0, _player(Vector2(1300.0, 800.0)), _config, _rng)
	_views.sync(_horde)

	assert_false(beam.visible)
