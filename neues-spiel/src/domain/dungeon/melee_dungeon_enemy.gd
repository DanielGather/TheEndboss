class_name MeleeDungeonEnemy
extends DungeonEnemy
## Ein Nahkämpfer im Lauf: läuft gerade auf die Figur zu (M1), steht während des Schlags, schlägt
## bei Kontakt zu (`MeleeAttack`, M7).

var _enemy_def: MeleeEnemyDef
var _attack: MeleeAttack


## `walk_start_ms`: Startzeit im Walk-Clip (zufällig, M13).
static func create(
	enemy_id: int, enemy_def: MeleeEnemyDef, spawn_position: Vector2, walk_start_ms: float
) -> MeleeDungeonEnemy:
	var enemy := MeleeDungeonEnemy.new()
	enemy._init_common(enemy_id, spawn_position, enemy_def)
	enemy._enemy_def = enemy_def
	enemy._attack = MeleeAttack.create(enemy_def, walk_start_ms)
	return enemy


func get_def() -> EnemyDef:
	return _enemy_def


func get_melee_attack() -> MeleeAttack:
	return _attack


## Kontakt = die Kreise berühren sich (`ContactDamage.is_touching`).
func attack(delta_ms: float, player_hitbox: CircleHitbox) -> EnemyAttackResult:
	var is_in_contact := ContactDamage.is_touching(get_hitbox(), player_hitbox)
	return EnemyAttackResult.create(
		_attack.advance(delta_ms, is_in_contact), CombatMechanic.Kind.ENEMY_MELEE
	)


func get_frame_index() -> int:
	return _attack.get_frame_index(is_moving)


func _step(delta_ms: float, player_position: Vector2, _hysteresis: float) -> Vector2:
	if _attack.blocks_movement():
		return position
	return EnemySteering.chase(
		position, player_position, _enemy_def.move_speed_px, delta_ms / 1000.0
	)
