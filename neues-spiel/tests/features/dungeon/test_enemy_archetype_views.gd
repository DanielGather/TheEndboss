extends GutTest

# Neu: die Ansicht je Archetyp (`skeleton_archer.tscn`, `ghostfire.tscn`) mit den echten Configs und
# Sheets, und dass jeder Gegner des Spiels eine Szene hat.

const SCENE: PackedScene = preload("res://src/features/dungeon/enemies/dungeon_enemies.tscn")
const RANGED_PATH: String = "res://src/config/dungeon/enemies/goblin_ranged.tres"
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
