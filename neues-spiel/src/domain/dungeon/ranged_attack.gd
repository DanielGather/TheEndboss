class_name RangedAttack
extends RefCounted
## Der Fernkampf eines Schützen (`updateRangedAttack`, `startShotAnimation`,
## `advanceArcherAnimation` und `spawnArrow` in EnemyController.ts in TheIdle, Mechanik M8 in
## PLAN.md): Er beginnt mit der vollen Abklingzeit (eine Schonfrist nach dem Spawn, damit frisch
## erschienene Schützen nicht im selben Moment schießen). Ist sie abgelaufen und läuft keine
## Schuss-Animation, beginnt ein Schuss: Abklingzeit neu, Clip von vorn, der Pfeil kommt beim
## Freigabebild (oder sofort, ohne `sync_arrow_to_release_frame`). Gezielt wird auf die Figur beim
## Abschuss oder beim Beginn des Schusses (`aim_at`), immer von der Mündung aus.
##
## Wie beim Nahkampf gehört die Animation zur Entscheidung (der Pfeil hängt an ihrem Bild): Walk
## und Schuss teilen sich eine Uhr, nach dem letzten Bild geht es zurück zu Walk, ohne Idle. Zustand
## eines Laufs, nie im Spielstand.

## Welcher Clip läuft.
enum Clip {
	WALK,
	ATTACK,
}

var _enemy_def: RangedEnemyDef
var _clip: Clip = Clip.WALK
var _clip_elapsed_ms: float = 0.0
var _cooldown_remaining_ms: float = 0.0
var _is_arrow_pending: bool = false
## Die beim Beginn des Schusses festgelegte Richtung (nur mit `aim_at` = `START`).
var _start_aim_direction: Vector2 = Vector2.ZERO


## `walk_start_ms` ist die Startzeit im Walk-Clip (zufällig gewählt vom Aufrufer, M13).
static func create(enemy_def: RangedEnemyDef, walk_start_ms: float) -> RangedAttack:
	var attack := RangedAttack.new()
	attack._enemy_def = enemy_def
	attack._clip_elapsed_ms = walk_start_ms
	attack._cooldown_remaining_ms = enemy_def.attack_cooldown_ms
	return attack


## Ein Schritt (das gedeckelte Delta in Millisekunden). `muzzle` ist die Mündung jetzt
## (`EnemyBody.get_muzzle`), `player_position` die Mitte der Figur. Gibt den neuen Pfeil zurück,
## oder `null`, wenn in diesem Schritt keiner entsteht.
func advance(delta_ms: float, muzzle: Vector2, player_position: Vector2) -> EnemyArrow:
	var arrow := _advance_animation(delta_ms, muzzle, player_position)
	_cooldown_remaining_ms = maxf(0.0, _cooldown_remaining_ms - delta_ms)
	if _cooldown_remaining_ms > 0.0 or _clip == Clip.ATTACK:
		return arrow

	_cooldown_remaining_ms = _enemy_def.attack_cooldown_ms
	_clip = Clip.ATTACK
	_clip_elapsed_ms = 0.0
	if _enemy_def.sprite.aim_at == RangedSpriteDef.AimTime.START:
		_start_aim_direction = EnemySteering.direction_to(muzzle, player_position)
	if _enemy_def.sprite.sync_arrow_to_release_frame:
		_is_arrow_pending = true
		return arrow
	return _launch(muzzle, player_position)


## Läuft gerade ein Schuss?
func is_shooting() -> bool:
	return _clip == Clip.ATTACK


## Steht der Schütze still, weil er schießt (`attack.stopMovement`)?
func blocks_movement() -> bool:
	return is_shooting() and _enemy_def.sprite.stop_movement_while_attacking


func get_clip() -> Clip:
	return _clip


## Das Bild (0-basiert, Position im Clip), das zu sehen ist. Ohne Bewegung zeigt Walk Bild 1.
func get_frame_index(is_moving: bool) -> int:
	if _clip == Clip.ATTACK:
		return _frame_index_of(_enemy_def.sprite.attack)
	if not is_moving:
		return 0
	return _frame_index_of(_enemy_def.sprite.walk)


func _advance_animation(delta_ms: float, muzzle: Vector2, player_position: Vector2) -> EnemyArrow:
	_clip_elapsed_ms += delta_ms
	if _clip != Clip.ATTACK:
		return null

	# Das Freigabebild liegt im Clip (`RangedSpriteDef.validate`) und wird vor dem Ende geprüft: Am
	# Ende des Clips wartet nie mehr ein Pfeil (die Referenz setzt ihn dort trotzdem zurück).
	var arrow: EnemyArrow = null
	var attack_clip := _enemy_def.sprite.attack
	if _is_arrow_pending and _frame_index_of(attack_clip) >= _enemy_def.sprite.release_frame - 1:
		_is_arrow_pending = false
		arrow = _launch(muzzle, player_position)
	var clip_duration_ms := SpriteSheetMath.get_animation_duration_ms(
		attack_clip.frames.size(), attack_clip.fps
	)
	if _clip_elapsed_ms >= clip_duration_ms:
		_clip = Clip.WALK
		_clip_elapsed_ms = 0.0
	return arrow


func _launch(muzzle: Vector2, player_position: Vector2) -> EnemyArrow:
	var direction := EnemySteering.direction_to(muzzle, player_position)
	if _enemy_def.sprite.aim_at == RangedSpriteDef.AimTime.START:
		direction = _start_aim_direction
	var sprite := _enemy_def.sprite
	var arrow := EnemyArrow.launch(
		muzzle,
		direction,
		_enemy_def.arrow_speed_px,
		_enemy_def.arrow_damage,
		sprite.arrow_hitbox_radius_px * sprite.arrow_scale
	)
	arrow.sprite = sprite
	return arrow


func _frame_index_of(clip: SpriteClipDef) -> int:
	return SpriteSheetMath.get_frame_index_at_time(
		clip.frames.size(), clip.fps, clip.loop, _clip_elapsed_ms
	)
