class_name MeleeAttack
extends RefCounted
## Der Nahkampf eines Gegners (`updateMeleeAttack`, `advanceSpriteAnimation` und
## `startStrikeAnimation` in EnemyController.ts in TheIdle, Mechanik M7 in PLAN.md): Kontakt mit
## der Figur startet einen Schlag, der Schaden fällt beim Trefferbild des Clips (oder sofort, ohne
## `sync_damage_to_hit_frame`), danach eine Abklingzeit. Ob Kontakt besteht, entscheidet der
## Aufrufer mit `ContactDamage.is_touching` (Kreis des Gegners gegen Kreis der Figur).
##
## Die Animation gehört zur Entscheidung, weil der Schaden an ihrem Bild hängt: Walk und Schlag
## teilen sich eine Uhr (`animElapsedMs`), ein neuer Schlag beginnt den Clip immer von vorn (nie
## gestapelt), nach dem letzten Bild geht es zurück zu Walk. Es gibt kein Idle: Steht der Gegner,
## zeigt er Walk-Bild 1. Zustand eines Laufs, nie im Spielstand.

## Welcher Clip läuft.
enum Clip {
	WALK,
	ATTACK,
}

var _enemy_def: MeleeEnemyDef
var _clip: Clip = Clip.WALK
var _clip_elapsed_ms: float = 0.0
var _contact_cooldown_remaining_ms: float = 0.0
var _is_strike_damage_pending: bool = false


## `walk_start_ms` ist die Startzeit im Walk-Clip (zufällig gewählt vom Aufrufer, damit die Gegner
## nicht im Gleichschritt laufen, M13).
static func create(enemy_def: MeleeEnemyDef, walk_start_ms: float) -> MeleeAttack:
	var attack := MeleeAttack.new()
	attack._enemy_def = enemy_def
	attack._clip_elapsed_ms = walk_start_ms
	return attack


## Ein Schritt (das gedeckelte Delta in Millisekunden); gibt den Schaden an der Figur zurück. Erst
## läuft die Abklingzeit und die Animation (ein Schaden beim Trefferbild fällt hier), dann startet
## bei Kontakt und abgelaufener Abklingzeit ein neuer Schlag.
func advance(delta_ms: float, is_in_contact: bool) -> float:
	_contact_cooldown_remaining_ms = maxf(0.0, _contact_cooldown_remaining_ms - delta_ms)
	var damage := _advance_animation(delta_ms)
	if not is_in_contact or _contact_cooldown_remaining_ms > 0.0:
		return damage

	_contact_cooldown_remaining_ms = _enemy_def.contact_damage_cooldown_ms
	_clip = Clip.ATTACK
	_clip_elapsed_ms = 0.0
	if _enemy_def.sprite.sync_damage_to_hit_frame:
		_is_strike_damage_pending = true
		return damage
	return damage + _enemy_def.contact_damage


## Läuft gerade ein Schlag?
func is_striking() -> bool:
	return _clip == Clip.ATTACK


## Steht der Gegner still, weil er zuschlägt (`attack.stopMovement`)?
func blocks_movement() -> bool:
	return is_striking() and _enemy_def.sprite.stop_movement_while_attacking


func get_clip() -> Clip:
	return _clip


## Das Bild (0-basiert, Position im Clip), das zu sehen ist. Ohne Bewegung zeigt Walk Bild 1.
func get_frame_index(is_moving: bool) -> int:
	if _clip == Clip.ATTACK:
		return _frame_index_of(_enemy_def.sprite.attack)
	if not is_moving:
		return 0
	return _frame_index_of(_enemy_def.sprite.walk)


func _advance_animation(delta_ms: float) -> float:
	_clip_elapsed_ms += delta_ms
	if _clip != Clip.ATTACK:
		return 0.0

	var damage := 0.0
	var attack_clip := _enemy_def.sprite.attack
	if (
		_is_strike_damage_pending
		and _frame_index_of(attack_clip) >= _enemy_def.sprite.attack_hit_frame - 1
	):
		_is_strike_damage_pending = false
		damage = _enemy_def.contact_damage
	var clip_duration_ms := SpriteSheetMath.get_animation_duration_ms(
		attack_clip.frames.size(), attack_clip.fps
	)
	if _clip_elapsed_ms >= clip_duration_ms:
		_clip = Clip.WALK
		_clip_elapsed_ms = 0.0
	return damage


func _frame_index_of(clip: SpriteClipDef) -> int:
	return SpriteSheetMath.get_frame_index_at_time(
		clip.frames.size(), clip.fps, clip.loop, _clip_elapsed_ms
	)
