class_name UiMotionConfig
extends Resource
## Wie sich die Oberfläche bewegt (PRD UI-Überarbeitung 2 und 4; neu, ohne Vorbild in TheIdle). Alle
## Zeiten in Sekunden echter Zeit: Die Zeitlupe im Dungeon bremst die Oberfläche nicht. Mit
## „Animationen reduzieren“ (`UiSettings.reduce_motion`) springt alles sofort in den Endzustand.
## Bewegt werden nur Maßstab und Deckkraft, nie Größe oder Layout.

@export_group("Fenster")
## So lange zoomt ein Fenster auf (ease-out), in Sekunden. Mindestens 0.
@export var window_open_duration_s: float = 0.22
## So lange zoomt ein Fenster zu (ease-in), in Sekunden. Kürzer als das Öffnen, damit Schließen nie
## bremst. Mindestens 0.
@export var window_close_duration_s: float = 0.15
## Maßstab, bei dem ein Fenster beim Öffnen beginnt und beim Schließen endet; es wächst aus seiner
## Mitte. Größer als 0, höchstens 1.
@export var window_start_scale: float = 0.94

@export_group("Navigation")
## So lange gleitet der Marker der Seitenleiste zum gewählten Eintrag (ease-out), in Sekunden.
@export var marker_move_duration_s: float = 0.22

@export_group("Seitenwechsel")
## So lange blendet eine neue Seite ein (ease-out), in Sekunden.
@export var page_fade_duration_s: float = 0.2
## So weit unter ihrem Platz beginnt eine neue Seite, in Pixeln der Basisauflösung. Mindestens 0.
@export var page_slide_px: float = 12.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for duration_name: String in [
		"window_open_duration_s",
		"window_close_duration_s",
		"marker_move_duration_s",
		"page_fade_duration_s",
	]:
		var duration_s := float(get(duration_name))
		if not is_finite(duration_s) or duration_s < 0.0:
			problems.append("%s muss mindestens 0 sein (ist %s)." % [duration_name, duration_s])
	if not is_finite(window_start_scale) or window_start_scale <= 0.0 or window_start_scale > 1.0:
		problems.append("window_start_scale muss in (0, 1] liegen (ist %s)." % window_start_scale)
	if not is_finite(page_slide_px) or page_slide_px < 0.0:
		problems.append("page_slide_px muss mindestens 0 sein (ist %s)." % page_slide_px)
	return problems
