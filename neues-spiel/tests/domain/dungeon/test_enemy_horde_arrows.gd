extends GutTest

# Neu (die Referenz hat keine Tests zu EnemyController.ts): die Pfeile im Schritt aller Gegner
# (`spawnArrow`, `updateArrows`); der übrige Ablauf steht in `test_enemy_horde.gd`.

var _config: DungeonConfig
var _rng: RandomNumberGenerator


func before_each() -> void:
	_config = DungeonConfigFixture.build_config()
	_rng = RandomNumberGenerator.new()
	_rng.seed = 5


func _player(position: Vector2 = Vector2(1500.0, 800.0)) -> CircleHitbox:
	return CircleHitbox.create(position, 18.0)


func test_an_arrow_flies_and_hits_the_player() -> void:
	var horde := EnemyHorde.new()
	var archer := horde.spawn(EnemyFixture.build_ranged(), Vector2(1000.0, 800.0), _rng)
	archer.has_entered_world = true
	horde.update(3000.0, _player(), _config, _rng)
	horde.update(600.0, _player(), _config, _rng)
	assert_eq(horde.get_arrows().size(), 1)
	var arrow := horde.get_arrows()[0]
	assert_gt(arrow.id, 0)

	var damage := 0.0
	for frame in 200:
		damage += horde.update(16.0, _player(), _config, _rng).damage_to_player
		if horde.get_arrows().is_empty():
			break

	assert_eq(damage, 6.0)
	assert_eq(horde.get_arrows().size(), 0)


func test_an_arrow_that_leaves_the_world_disappears() -> void:
	var horde := EnemyHorde.new()
	var archer := horde.spawn(EnemyFixture.build_ranged(), Vector2(1000.0, 800.0), _rng)
	archer.has_entered_world = true
	horde.update(3000.0, _player(), _config, _rng)
	horde.update(600.0, _player(), _config, _rng)
	assert_eq(horde.get_arrows().size(), 1)

	var far_away := _player(Vector2(100000.0, 800.0))
	horde.update(10000.0, far_away, _config, _rng)

	assert_eq(horde.get_arrows().size(), 0)


func test_an_arrow_is_kept_up_to_the_margin_from_the_config() -> void:
	var horde := EnemyHorde.new()
	var arrow := EnemyArrow.launch(Vector2(-50.0, 800.0), Vector2.LEFT, 0.0, 6.0, 12.0)
	horde.add_arrow(arrow)
	horde.update(16.0, _player(), _config, _rng)
	assert_eq(horde.get_arrows().size(), 1, "Rand 60")

	_config.arrow_exit_margin_px = 40.0
	horde.update(16.0, _player(), _config, _rng)
	assert_eq(horde.get_arrows().size(), 0)
