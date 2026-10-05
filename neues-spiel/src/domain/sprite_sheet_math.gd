class_name SpriteSheetMath
extends RefCounted
## Die Rechnung hinter den Sprite-Sheets (spriteSheet.utils.ts in TheIdle): welches Rechteck eines
## Sheets zu welcher Bildnummer gehört, welches Bild nach einer Zeit zu sehen ist und wie lange ein
## Clip dauert. Ein Sheet ist eine Zeile gleich großer, quadratischer Bilder nebeneinander;
## Bildnummern sind 1-basiert (so, wie man sie im Sheet zählt). Das Zusammenbauen der
## `SpriteFrames` steht in `SpriteFramesBuilder`.


## Das Rechteck von Bild `frame_number` (1-basiert): Bild n liegt bei x = (n - 1) * frame_size,
## y = 0 (`sliceSheetFrames`).
static func get_frame_rect(frame_number: int, frame_size: int) -> Rect2i:
	return Rect2i((frame_number - 1) * frame_size, 0, frame_size, frame_size)


## Die Rechtecke der Bilder in dieser Reihenfolge (Lücken und Wiederholungen sind erlaubt).
static func get_frame_rects(frame_numbers: Array[int], frame_size: int) -> Array[Rect2i]:
	var frame_rects: Array[Rect2i] = []
	for frame_number in frame_numbers:
		frame_rects.append(get_frame_rect(frame_number, frame_size))
	return frame_rects


## Wie viele ganze Bilder ein Sheet dieser Breite hat. Ein angefangenes Bild am rechten Rand zählt
## nicht.
static func get_frame_count_in_sheet(sheet_width: int, frame_size: int) -> int:
	return floori(sheet_width / float(frame_size))


## Das Bild (0-basiert), das nach `elapsed_ms` zu sehen ist (`frameIndexAtTime`). Eine Schleife
## beginnt von vorn, eine einmalige Animation bleibt auf dem letzten Bild.
static func get_frame_index_at_time(
	frame_count: int, fps: float, loop: bool, elapsed_ms: float
) -> int:
	assert(frame_count > 0, "Eine Animation braucht mindestens ein Bild.")
	var raw_index := floori(elapsed_ms * fps / 1000.0)
	if loop:
		return raw_index % frame_count
	return mini(raw_index, frame_count - 1)


## Wie lange ein Clip dauert, in Millisekunden (`animationDurationMs`): Bilder durch fps.
static func get_animation_duration_ms(frame_count: int, fps: float) -> float:
	return frame_count / fps * 1000.0
