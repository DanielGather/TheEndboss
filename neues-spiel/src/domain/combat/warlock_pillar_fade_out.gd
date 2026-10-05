class_name WarlockPillarFadeOut
extends RefCounted
## Das Ausklingen einer Feuersäule (`PillarFadeOut` in warlock.behavior.ts in TheIdle): Wenn eine
## aktive Säule endet, klingt sie an derselben Stelle einmal aus, rein optisch und ohne Schaden.
## Zustand eines Echtzeit-Laufs; die Szene zeigt es und räumt das Bild auf, wenn es aus der Liste
## der Fähigkeit verschwindet (`id` ordnet beides zu).

## Eindeutige Nummer innerhalb eines Kampfes.
var id: int
## Die Ringmitte der Säule, die geendet hat.
var position: Vector2
## Millisekunden seit dem Ende der Säule.
var elapsed_ms: float = 0.0


static func create(fade_out_id: int, fade_out_position: Vector2) -> WarlockPillarFadeOut:
	var fade_out := WarlockPillarFadeOut.new()
	fade_out.id = fade_out_id
	fade_out.position = fade_out_position
	return fade_out


## Lässt Zeit vergehen (das gedeckelte Delta des Frames in Millisekunden).
func advance(delta_ms: float) -> void:
	elapsed_ms += delta_ms


## Ist das Ausklingen vorbei? Es dauert `duration_ms` (Bilder durch fps des Clips).
func is_finished(duration_ms: float) -> bool:
	return elapsed_ms >= duration_ms
