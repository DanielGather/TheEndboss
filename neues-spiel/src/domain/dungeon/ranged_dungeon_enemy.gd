class_name RangedDungeonEnemy
extends DungeonEnemy
## Ein Schütze im Lauf: hält Abstand zur Figur (M2), steht während des Schusses und schießt Pfeile
## aus der Mündung (`RangedAttack`, M8).

var _enemy_def: RangedEnemyDef
var _attack: RangedAttack


## `walk_start_ms`: Startzeit im Walk-Clip (zufällig, M13).
static func create(
	enemy_id: int, enemy_def: RangedEnemyDef, spawn_position: Vector2, walk_start_ms: float
) -> RangedDungeonEnemy:
	var enemy := RangedDungeonEnemy.new()
	enemy._init_common(enemy_id, spawn_position, enemy_def)
	enemy._enemy_def = enemy_def
	enemy._attack = RangedAttack.create(enemy_def, walk_start_ms)
	return enemy


func get_def() -> EnemyDef:
	return _enemy_def


func get_ranged_attack() -> RangedAttack:
	return _attack


## Die Mündung jetzt (mit der Blickrichtung gespiegelt).
func get_muzzle() -> Vector2:
	return EnemyBody.get_muzzle(position, facing, _enemy_def.sprite)


func attack(delta_ms: float, player_hitbox: CircleHitbox) -> EnemyAttackResult:
	var arrow := _attack.advance(delta_ms, get_muzzle(), player_hitbox.center)
	return EnemyAttackResult.create(0.0, CombatMechanic.Kind.ENEMY_ARROW, arrow)


func get_frame_index() -> int:
	return _attack.get_frame_index(is_moving)


func _step(delta_ms: float, player_position: Vector2, hysteresis: float) -> Vector2:
	if _attack.blocks_movement():
		return position
	return EnemySteering.keep_distance(
		position,
		player_position,
		_enemy_def.move_speed_px,
		delta_ms / 1000.0,
		_enemy_def.preferred_range_px,
		hysteresis,
		has_entered_world
	)
