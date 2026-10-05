class_name SpriteClipDef
extends Resource
## Ein Clip einer Figur: welches Sheet, welche Bilder davon in welcher Reihenfolge, wie schnell
## und ob in einer Schleife (`WizardClipDef` in wizard.config.ts in TheIdle). Die Bildgröße steht
## nicht hier, sondern bei der Figur (alle Clips einer Figur haben dieselbe).

@export_group("Clip")
## Das Sheet: eine Zeile gleich großer, quadratischer Bilder nebeneinander (die Figur schaut nach
## rechts).
@export var sheet: Texture2D
## Bildnummern des Clips in Abspielreihenfolge, 1-basiert (so, wie man sie im Sheet zählt). Lücken
## und Wiederholungen sind erlaubt: So spielt `cast` nur die Schussphase (Bilder 5 bis 9).
@export var frames: Array[int] = []
## Abspielgeschwindigkeit in Bildern pro Sekunde.
@export var fps: float = 10.0
## Beginnt der Clip nach dem letzten Bild von vorn? Aus: Er bleibt auf dem letzten Bild stehen.
@export var loop: bool = true


## Prüft sich selbst (Regel 8) gegen die Bildgröße der Figur. Leere Liste = gültig.
func validate(frame_size: int) -> Array[String]:
	var problems: Array[String] = []
	if frame_size <= 0:
		problems.append("frame_size muss größer als 0 sein (ist %d)." % frame_size)
		return problems

	if frames.is_empty():
		problems.append("frames ist leer.")
	if not is_finite(fps) or fps <= 0.0:
		problems.append("fps muss endlich und größer als 0 sein (ist %s)." % fps)
	if sheet == null:
		problems.append("sheet fehlt.")
		return problems

	problems.append_array(_find_sheet_problems(frame_size))
	return problems


func _find_sheet_problems(frame_size: int) -> Array[String]:
	var problems: Array[String] = []
	if sheet.get_width() % frame_size != 0:
		problems.append(
			(
				"sheet: Die Breite (%d px) ist kein Vielfaches der Bildgröße (%d px)."
				% [sheet.get_width(), frame_size]
			)
		)
	if sheet.get_height() < frame_size:
		problems.append(
			(
				"sheet: Die Höhe (%d px) ist kleiner als die Bildgröße (%d px)."
				% [sheet.get_height(), frame_size]
			)
		)

	var frame_count := SpriteSheetMath.get_frame_count_in_sheet(sheet.get_width(), frame_size)
	for frame_index in frames.size():
		var frame_number := frames[frame_index]
		if frame_number < 1 or frame_number > frame_count:
			problems.append(
				(
					"frames[%d]: Bildnummer %d liegt nicht im Sheet (1 bis %d, 1-basiert)."
					% [frame_index, frame_number, frame_count]
				)
			)
	return problems
