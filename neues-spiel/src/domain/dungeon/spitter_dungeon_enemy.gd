class_name SpitterDungeonEnemy
extends DungeonEnemy
## Ein Spucker im Lauf (Seuchen-Ghul, Wunsch von Daniel vom 29.11.2026): hält Abstand zur Figur wie
## der Schütze, steht während des Spuckens und spuckt Schleimklumpen aus dem Maul (`SpitAttack`).
## Klumpen und Pfützen verwaltet die Horde (`SlimeField`).

var _enemy_def: SpitterEnemyDef
var _attack: SpitAttack


## `walk_start_ms`: Startzeit im Walk-Clip.
static func create(
	enemy_id: int, enemy_def: SpitterEnemyDef, spawn_position: Vector2, walk_start_ms: float
) -> SpitterDungeonEnemy:
	var enemy := SpitterDungeonEnemy.new()
	enemy._init_common(enemy_id, spawn_position, enemy_def)
	enemy._enemy_def = enemy_def
	enemy._attack = SpitAttack.create(enemy_def, walk_start_ms)
	return enemy


func get_def() -> EnemyDef:
	return _enemy_def


func get_spit_attack() -> SpitAttack:
	return _attack


## Das Maul jetzt (mit der Blickrichtung gespiegelt).
func get_mouth() -> Vector2:
	return EnemyBody.get_mouth(position, facing, _enemy_def.sprite)


func attack(delta_ms: float, player_hitbox: CircleHitbox) -> EnemyAttackResult:
	var result := EnemyAttackResult.create(0.0, CombatMechanic.Kind.SLIME_GLOB)
	result.glob = _attack.advance(delta_ms, get_mouth(), player_hitbox.center)
	return result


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
