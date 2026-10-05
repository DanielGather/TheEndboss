class_name CastTiming
extends RefCounted
## Die Zeitpunkte der Cast-Animation als reine Entscheidung (`resolveState` und
## `releasePendingIfDue` in WizardSprite.ts in TheIdle). Die Szene (`PlayerCharacter`) zählt die
## Zeit seit dem Befehl und fragt hier: Läuft der Cast noch (er hat Vorrang vor Laufen und Stehen)?
## Ist das Release-Bild erreicht (dann erscheint der Feuerball, wenn er mit der Animation
## synchronisiert ist)? Die Rechnung der Bilder steht in `SpriteSheetMath`.


## Läuft der Cast noch? Die Dauer ist Bilder durch fps; genau danach ist er vorbei.
static func is_cast_running(elapsed_ms: float, frame_count: int, fps: float) -> bool:
	return elapsed_ms < SpriteSheetMath.get_animation_duration_ms(frame_count, fps)


## Ist das Release-Bild erreicht? `release_frame` ist die Position in der Bilderliste des Clips
## (1-basiert, 1 = sofort); ein Wert hinter dem letzten Bild zählt als das letzte Bild.
static func is_release_due(
	elapsed_ms: float, frame_count: int, fps: float, release_frame: int
) -> bool:
	var release_index := mini(release_frame, frame_count) - 1
	var current_index := SpriteSheetMath.get_frame_index_at_time(
		frame_count, fps, false, elapsed_ms
	)
	return current_index >= release_index
