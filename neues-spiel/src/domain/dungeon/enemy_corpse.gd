class_name EnemyCorpse
extends RefCounted
## Die Leiche eines gestorbenen Gegners (`Corpse`, `spawnCorpse` und `updateCorpses` in
## EnemyController.ts in TheIdle, Mechanik M12 in PLAN.md): Logisch ist der Gegner schon weg (kein
## Ziel, keine Kollision); die Leiche spielt nur den Death-Clip einmal, bleibt `corpse_linger_ms`
## liegen und blendet über `corpse_fade_out_ms` aus. Wie viele es höchstens gibt, entscheidet
## `EnemyHorde`. Zustand eines Laufs, nie im Spielstand.

## Eindeutige Nummer im Lauf (die Szene ordnet Leiche und Bild damit zu).
var id: int
## Wo der Gegner starb (Mitte seiner Hitbox).
var position: Vector2
## Die Blickrichtung bleibt die des Gegners.
var facing: PlayerMovement.Facing
## Die Sprites des Gegners (Death-Clip, Liegezeit, Ausblenden).
var sprite: EnemySpriteDef

var _elapsed_ms: float = 0.0


static func create(corpse_id: int, enemy: DungeonEnemy) -> EnemyCorpse:
	var corpse := EnemyCorpse.new()
	corpse.id = corpse_id
	corpse.position = enemy.position
	corpse.facing = enemy.facing
	corpse.sprite = enemy.get_def().get_sprite()
	return corpse


## Lässt Zeit vergehen (das gedeckelte Delta in Millisekunden).
func advance(delta_ms: float) -> void:
	_elapsed_ms += delta_ms


## Das Bild des Death-Clips (0-basiert); es bleibt auf dem letzten.
func get_frame_index() -> int:
	return SpriteSheetMath.get_frame_index_at_time(
		sprite.death.frames.size(), sprite.death.fps, false, _elapsed_ms
	)


## Die Deckkraft: 1 bis zum Ende der Liegezeit, danach linear bis 0.
func get_alpha() -> float:
	var fade_start_ms := _get_fade_start_ms()
	if _elapsed_ms < fade_start_ms:
		return 1.0
	return 1.0 - (_elapsed_ms - fade_start_ms) / sprite.corpse_fade_out_ms


## Ist das Ausblenden vorbei (dann verschwindet die Leiche)?
func is_finished() -> bool:
	return _elapsed_ms >= _get_fade_start_ms() + sprite.corpse_fade_out_ms


func _get_fade_start_ms() -> float:
	var death_ms := SpriteSheetMath.get_animation_duration_ms(
		sprite.death.frames.size(), sprite.death.fps
	)
	return death_ms + sprite.corpse_linger_ms
