extends GutTest

# Neu: die Ansichten der Gegner, Pfeile und Leichen (`DungeonEnemies`, `EnemyView`,
# `EnemyArrowView`, `EnemyCorpseView`) gegen die Horde der Domain. Echte Configs und Sheets des
# Skeletts (`skeleton_melee.tres`: Anker (50, 57), Skalierung 3, Hitbox 8 mit Versatz (0, -7)).

const SCENE: PackedScene = preload("res://src/features/dungeon/enemies/dungeon_enemies.tscn")
const MELEE_PATH: String = "res://src/config/dungeon/enemies/skeleton_melee.tres"
const RANGED_PATH: String = "res://src/config/dungeon/enemies/goblin_ranged.tres"
const GHOUL_PATH: String = "res://src/config/dungeon/enemies/ghoul.tres"
const CONFIG_PATH: String = "res://src/config/dungeon/dungeon_config.tres"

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


func _spawn_melee(position: Vector2) -> DungeonEnemy:
	return _horde.spawn(load(MELEE_PATH) as EnemyDef, position, _rng)


## Ein Nahkämpfer, dessen Bild geglättet gezeichnet wird (`EnemySpriteDef.smooth_filter`): der Ghul
## als Kopie mit eingeschaltetem Filter. Im Spiel nutzt das zurzeit keine Figur.
func _smooth_ghoul_def() -> MeleeEnemyDef:
	var smooth_def := (load(GHOUL_PATH) as MeleeEnemyDef).duplicate() as MeleeEnemyDef
	smooth_def.sprite = smooth_def.sprite.duplicate() as MeleeSpriteDef
	smooth_def.sprite.smooth_filter = true
	return smooth_def


func test_every_enemy_gets_a_view_of_its_scene() -> void:
	var enemy := _spawn_melee(Vector2(100.0, 200.0))
	_views.sync(_horde)

	var view := _views.get_enemy_view(enemy.id)

	assert_eq(_views.get_enemy_view_count(), 1)
	assert_true(view is MeleeEnemyView)
	assert_same(view.enemy, enemy)


func test_the_view_sits_on_the_hitbox_and_the_image_hangs_from_its_anchor_at_the_foot() -> void:
	var enemy := _spawn_melee(Vector2(100.0, 200.0))
	_views.sync(_horde)
	var view := _views.get_enemy_view(enemy.id)

	assert_eq(view.position, Vector2(100.0, 200.0))
	assert_eq(view.get_sprite().position, Vector2(0.0, 21.0), "Fuß: Versatz 7 mal 3 tiefer")
	assert_eq(view.get_sprite().offset, Vector2(-50.0, -57.0))
	assert_eq(view.get_sprite().scale, Vector2(3.0, 3.0))


func test_the_image_is_mirrored_around_the_anchor_when_looking_left() -> void:
	var enemy := _spawn_melee(Vector2(100.0, 200.0))
	enemy.facing = PlayerMovement.Facing.LEFT
	_views.sync(_horde)

	assert_eq(_views.get_enemy_view(enemy.id).get_sprite().scale, Vector2(-3.0, 3.0))


func test_the_depth_is_the_height_of_the_foot() -> void:
	var enemy := _spawn_melee(Vector2(100.0, 200.4))
	_views.sync(_horde)

	assert_eq(_views.get_enemy_view(enemy.id).z_index, 221)


func test_the_view_shows_the_walk_frame_the_domain_chooses() -> void:
	var enemy := _spawn_melee(Vector2(100.0, 200.0))
	enemy.is_moving = true
	_views.sync(_horde)
	var sprite_def := enemy.get_def().get_sprite()
	var expected_number := sprite_def.walk.frames[enemy.get_frame_index()]

	var sprite := _views.get_enemy_view(enemy.id).get_sprite()

	assert_same(sprite.texture, sprite_def.walk.sheet)
	assert_eq(sprite.region_rect, Rect2((expected_number - 1) * 100.0, 0.0, 100.0, 100.0))


func test_a_striking_skeleton_shows_the_attack_sheet() -> void:
	var enemy := _spawn_melee(Vector2(1500.0, 800.0))
	_horde.update(16.0, _player(), _config, _rng)
	_horde.update(250.0, _player(), _config, _rng)
	_views.sync(_horde)
	var sprite_def := enemy.get_def().get_sprite() as MeleeSpriteDef

	var sprite := _views.get_enemy_view(enemy.id).get_sprite()

	assert_same(sprite.texture, sprite_def.attack.sheet)
	assert_eq(sprite.region_rect.position.x, 300.0, "250 ms bei 12 fps: Bild 4")


func test_a_dead_enemy_loses_its_view_and_leaves_a_corpse() -> void:
	var enemy := _spawn_melee(Vector2(100.0, 200.0))
	_views.sync(_horde)
	_horde.apply_damage(enemy.id, 1000.0)
	_horde.update(16.0, _player(), _config, _rng)

	_views.sync(_horde)

	assert_eq(_views.get_enemy_view_count(), 0)
	assert_eq(_views.get_corpse_view_count(), 1)


func test_the_corpse_shows_its_death_frame_and_fades() -> void:
	# Tod 4 Bilder mit 10 fps (400 ms), liegen 600, ausblenden 300: bei 1150 ms halb.
	var enemy := _spawn_melee(Vector2(100.0, 200.0))
	_horde.apply_damage(enemy.id, 1000.0)
	_horde.update(0.0, _player(), _config, _rng)
	_horde.update(1150.0, _player(), _config, _rng)
	_views.sync(_horde)

	var corpse_view := _views.get_node("%Corpses").get_child(0) as EnemyCorpseView

	assert_eq(corpse_view.region_rect.position.x, 300.0, "letztes Bild")
	assert_almost_eq(corpse_view.modulate.a, 0.5, 0.001)
	assert_eq(corpse_view.position, Vector2(100.0, 221.0))


func test_a_faded_corpse_is_removed() -> void:
	var enemy := _spawn_melee(Vector2(100.0, 200.0))
	_horde.apply_damage(enemy.id, 1000.0)
	_horde.update(0.0, _player(), _config, _rng)
	_views.sync(_horde)
	_horde.update(1300.0, _player(), _config, _rng)

	_views.sync(_horde)

	assert_eq(_views.get_corpse_view_count(), 0)


func test_a_smooth_figure_is_drawn_smoothed_and_pixel_art_keeps_sharp_pixels() -> void:
	var smooth := _horde.spawn(_smooth_ghoul_def(), Vector2(100.0, 200.0), _rng)
	var ghoul := _horde.spawn(load(GHOUL_PATH) as EnemyDef, Vector2(250.0, 200.0), _rng)
	var skeleton := _spawn_melee(Vector2(400.0, 200.0))
	_views.sync(_horde)

	var smooth_view := _views.get_enemy_view(smooth.id)
	assert_true(smooth_view is MeleeEnemyView)
	assert_eq(smooth_view.get_sprite().texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR)
	for pixel_enemy: DungeonEnemy in [ghoul, skeleton]:
		assert_eq(
			_views.get_enemy_view(pixel_enemy.id).get_sprite().texture_filter,
			CanvasItem.TEXTURE_FILTER_PARENT_NODE,
			"Pixel-Art erbt Nearest aus dem Projekt (%s)" % pixel_enemy.get_def().id
		)


func test_the_dead_ghoul_shows_its_single_frame_and_fades_at_once() -> void:
	# Tod 1 Bild mit 10 fps (100 ms), liegen 0, ausblenden 300: bei 250 ms halb.
	var ghoul := _horde.spawn(load(GHOUL_PATH) as EnemyDef, Vector2(100.0, 200.0), _rng)
	_horde.apply_damage(ghoul.id, 1000.0)
	_horde.update(0.0, _player(), _config, _rng)
	_horde.update(250.0, _player(), _config, _rng)
	_views.sync(_horde)

	var corpse_view := _views.get_node("%Corpses").get_child(0) as EnemyCorpseView

	assert_eq(corpse_view.region_rect, Rect2(0.0, 0.0, 150.0, 150.0), "Bild 1 des Walk-Sheets")
	assert_almost_eq(corpse_view.modulate.a, 0.5, 0.001)
	assert_eq(corpse_view.texture_filter, CanvasItem.TEXTURE_FILTER_PARENT_NODE, "Pixel-Art")


func test_the_corpse_of_a_smooth_figure_is_drawn_smoothed() -> void:
	var smooth := _horde.spawn(_smooth_ghoul_def(), Vector2(100.0, 200.0), _rng)
	_horde.apply_damage(smooth.id, 1000.0)
	_horde.update(0.0, _player(), _config, _rng)
	_horde.update(250.0, _player(), _config, _rng)
	_views.sync(_horde)

	var corpse_view := _views.get_node("%Corpses").get_child(0) as EnemyCorpseView

	assert_eq(corpse_view.texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR)


func test_an_arrow_gets_a_view_turned_into_its_flight_direction() -> void:
	var arrow := EnemyArrow.launch(Vector2(300.0, 400.0), Vector2.DOWN, 280.0, 6.0, 12.0)
	arrow.sprite = (load(RANGED_PATH) as RangedEnemyDef).sprite
	_horde.add_arrow(arrow)
	_views.sync(_horde)

	var arrow_view := _views.get_node("%Arrows").get_child(0) as EnemyArrowView

	assert_eq(arrow_view.position, Vector2(300.0, 400.0))
	assert_almost_eq(arrow_view.rotation, PI / 2.0, 0.0001)
	assert_eq(arrow_view.get_sprite().region_rect, Rect2(41.0, 47.0, 20.0, 7.0))
	assert_eq(arrow_view.get_sprite().scale, Vector2(3.0, 3.0))


func test_the_arrow_view_follows_and_disappears_with_its_arrow() -> void:
	var arrow := EnemyArrow.launch(Vector2(300.0, 400.0), Vector2.RIGHT, 100.0, 6.0, 12.0)
	arrow.sprite = (load(RANGED_PATH) as RangedEnemyDef).sprite
	_horde.add_arrow(arrow)
	_views.sync(_horde)
	_horde.update(500.0, _player(Vector2(1500.0, 1500.0)), _config, _rng)
	_views.sync(_horde)
	assert_eq((_views.get_node("%Arrows").get_child(0) as Node2D).position, Vector2(350.0, 400.0))

	_horde.update(1000.0, _player(Vector2(450.0, 400.0)), _config, _rng)
	_views.sync(_horde)

	assert_eq(_views.get_arrow_view_count(), 0, "getroffen")


func test_the_debug_marks_follow_the_switch_also_for_new_views() -> void:
	var first := _spawn_melee(Vector2(100.0, 200.0))
	_views.sync(_horde)
	_views.set_debug_visible(true)
	var second := _spawn_melee(Vector2(400.0, 200.0))
	_views.sync(_horde)

	assert_true(_views.get_enemy_view(first.id).is_debug_visible())
	assert_true(_views.get_enemy_view(second.id).is_debug_visible())
	_views.set_debug_visible(false)
	assert_false(_views.get_enemy_view(first.id).is_debug_visible())
