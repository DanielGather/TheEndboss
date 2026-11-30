class_name MageDungeonEnemy
extends DungeonEnemy
## Ein Magier im Lauf: hält Abstand zur Figur (M2) und feuert den Laser (`MageLaser`, M10). Während
## Vorwarnung und Strahl steht er ganz still (keine Bewegung, kein Halten, keine neue Blickrichtung:
## `updateMovement` kehrt in der Referenz vorher zurück) und ist beim Auseinanderschieben fest.

var _enemy_def: MageEnemyDef
var _laser: MageLaser


## `walk_start_ms`: Startzeit im Schwebe-Clip (zufällig, M13).
static func create(
	enemy_id: int, enemy_def: MageEnemyDef, spawn_position: Vector2, walk_start_ms: float
) -> MageDungeonEnemy:
	var enemy := MageDungeonEnemy.new()
	enemy._init_common(enemy_id, spawn_position, enemy_def)
	enemy._enemy_def = enemy_def
	enemy._laser = MageLaser.create(enemy_def, walk_start_ms)
	return enemy


func get_def() -> EnemyDef:
	return _enemy_def


func get_laser() -> MageLaser:
	return _laser


func is_fixed() -> bool:
	return _laser.is_channeling()


func move(
	delta_ms: float,
	player_position: Vector2,
	world_size: Vector2,
	hysteresis: float,
	keep_inside: bool = true
) -> void:
	if _laser.is_channeling():
		return
	super.move(delta_ms, player_position, world_size, hysteresis, keep_inside)


## Der Laser; beginnt dabei ein Cast, dreht sich der Magier zur Strahlseite (`beginLaserVisual`).
func attack(delta_ms: float, player_hitbox: CircleHitbox) -> EnemyAttackResult:
	var damage := _laser.advance(delta_ms, position, player_hitbox)
	if _laser.get_cast_stage() != MageLaser.CastStage.NONE:
		facing = _resolve_facing(player_hitbox.center.x - position.x)
	var result := EnemyAttackResult.create(damage, CombatMechanic.Kind.ENEMY_LASER)
	if damage > 0.0:
		result.debuff = _enemy_def.on_hit_debuff
	return result


func get_frame_index() -> int:
	return _laser.get_frame_index()


func _resolve_facing(player_dx: float) -> PlayerMovement.Facing:
	return _laser.resolve_facing(facing, player_dx, _enemy_def.sprite.facing_deadzone_px)


func _step(delta_ms: float, player_position: Vector2, hysteresis: float) -> Vector2:
	return EnemySteering.keep_distance(
		position,
		player_position,
		_enemy_def.move_speed_px,
		delta_ms / 1000.0,
		_enemy_def.preferred_range_px,
		hysteresis,
		has_entered_world
	)
