class_name SpitAttack
extends RefCounted
## Das Spucken eines Spuckers (Seuchen-Ghul, Wunsch von Daniel vom 29.11.2026; Aufbau wie
## `RangedAttack`): Er beginnt mit der vollen Abklingzeit. Ist sie abgelaufen, läuft kein Spucken
## und ist die Figur höchstens `spit_range_px` vom Maul entfernt, beginnt eines: Abklingzeit neu,
## Clip von vorn. Beim Spuckbild (`release_frame`) fliegt der Klumpen aus dem Maul zu der Stelle,
## an der die Figur in diesem Moment steht. Walk und Spucken teilen sich eine Uhr; nach dem letzten
## Bild geht es zurück zu Walk. Zustand eines Laufs, nie im Spielstand.

## Welcher Clip läuft.
enum Clip {
	WALK,
	CAST,
}

var _enemy_def: SpitterEnemyDef
var _clip: Clip = Clip.WALK
var _clip_elapsed_ms: float = 0.0
var _cooldown_remaining_ms: float = 0.0
var _is_glob_pending: bool = false


## `walk_start_ms` ist die Startzeit im Walk-Clip (zufällig gewählt vom Aufrufer).
static func create(enemy_def: SpitterEnemyDef, walk_start_ms: float) -> SpitAttack:
	var attack := SpitAttack.new()
	attack._enemy_def = enemy_def
	attack._clip_elapsed_ms = walk_start_ms
	attack._cooldown_remaining_ms = enemy_def.attack_cooldown_ms
	return attack


## Ein Schritt (das gedeckelte Delta in Millisekunden). `mouth` ist das Maul jetzt
## (`EnemyBody.get_mouth`), `player_position` die Mitte der Figur. Gibt den neuen Klumpen zurück,
## oder `null`.
func advance(delta_ms: float, mouth: Vector2, player_position: Vector2) -> SlimeGlob:
	var glob := _advance_animation(delta_ms, mouth, player_position)
	_cooldown_remaining_ms = maxf(0.0, _cooldown_remaining_ms - delta_ms)
	if _cooldown_remaining_ms > 0.0 or _clip == Clip.CAST:
		return glob
	if mouth.distance_to(player_position) > _enemy_def.spit_range_px:
		return glob

	_cooldown_remaining_ms = _enemy_def.attack_cooldown_ms
	_clip = Clip.CAST
	_clip_elapsed_ms = 0.0
	_is_glob_pending = true
	return glob


## Läuft gerade ein Spucken?
func is_casting() -> bool:
	return _clip == Clip.CAST


## Steht er still, weil er spuckt?
func blocks_movement() -> bool:
	return is_casting() and _enemy_def.sprite.stop_movement_while_casting


## Das Bild (0-basiert, Position im Clip), das zu sehen ist. Ohne Bewegung zeigt Walk Bild 1.
func get_frame_index(is_moving: bool) -> int:
	if _clip == Clip.CAST:
		return _frame_index_of(_enemy_def.sprite.cast)
	if not is_moving:
		return 0
	return _frame_index_of(_enemy_def.sprite.walk)


func _advance_animation(delta_ms: float, mouth: Vector2, player_position: Vector2) -> SlimeGlob:
	_clip_elapsed_ms += delta_ms
	if _clip != Clip.CAST:
		return null

	var glob: SlimeGlob = null
	var cast_clip := _enemy_def.sprite.cast
	if _is_glob_pending and _frame_index_of(cast_clip) >= _enemy_def.sprite.release_frame - 1:
		_is_glob_pending = false
		glob = SlimeGlob.launch(mouth, player_position, _enemy_def)
	var clip_duration_ms := SpriteSheetMath.get_animation_duration_ms(
		cast_clip.frames.size(), cast_clip.fps
	)
	if _clip_elapsed_ms >= clip_duration_ms:
		_clip = Clip.WALK
		_clip_elapsed_ms = 0.0
	return glob


func _frame_index_of(clip: SpriteClipDef) -> int:
	return SpriteSheetMath.get_frame_index_at_time(
		clip.frames.size(), clip.fps, clip.loop, _clip_elapsed_ms
	)
