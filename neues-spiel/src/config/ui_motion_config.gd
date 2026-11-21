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

@export_group("Kacheln")
## So weit wächst eine Kachel bei Hover oder Tastaturfokus (1 = gar nicht, höchstens 1,2).
@export var tile_hover_scale: float = 1.03
## So lange dauert das Anheben und Absenken bei Hover, in Sekunden.
@export var tile_hover_duration_s: float = 0.15
## So lange blendet eine Kachel beim Erscheinen ein, in Sekunden.
@export var tile_appear_duration_s: float = 0.25
## Maßstab, aus dem eine Kachel beim Erscheinen wächst (größer als 0, höchstens 1).
@export var tile_appear_scale: float = 0.96
## So viel später als die vorige erscheint die nächste Kachel, in Sekunden.
@export var tile_stagger_step_s: float = 0.06

@export_group("Aufleuchten")
## So lange leuchtet etwas Freigeschaltetes auf und klingt wieder ab, in Sekunden (größer als 0).
@export var flash_duration_s: float = 0.45
## So hell leuchtet es am Anfang (Faktor auf die Farbe, größer als 1).
@export var flash_brightness: float = 1.8

@export_group("Zahlen")
## So lange zählt eine Zahl vom alten zum neuen Wert (`CountUpLabel`), in Sekunden (größer als 0).
@export var count_up_duration_s: float = 0.6


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for duration_name: String in [
		"window_open_duration_s",
		"window_close_duration_s",
		"marker_move_duration_s",
		"page_fade_duration_s",
		"tile_hover_duration_s",
		"tile_appear_duration_s",
		"tile_stagger_step_s",
	]:
		var duration_s := float(get(duration_name))
		if not is_finite(duration_s) or duration_s < 0.0:
			problems.append("%s muss mindestens 0 sein (ist %s)." % [duration_name, duration_s])
	if not is_finite(window_start_scale) or window_start_scale <= 0.0 or window_start_scale > 1.0:
		problems.append("window_start_scale muss in (0, 1] liegen (ist %s)." % window_start_scale)
	if not is_finite(tile_hover_scale) or tile_hover_scale < 1.0 or tile_hover_scale > 1.2:
		problems.append("tile_hover_scale muss in [1, 1,2] liegen (ist %s)." % tile_hover_scale)
	if not is_finite(tile_appear_scale) or tile_appear_scale <= 0.0 or tile_appear_scale > 1.0:
		problems.append("tile_appear_scale muss in (0, 1] liegen (ist %s)." % tile_appear_scale)
	if not is_finite(flash_duration_s) or flash_duration_s <= 0.0:
		problems.append("flash_duration_s muss größer als 0 sein (ist %s)." % flash_duration_s)
	if not is_finite(flash_brightness) or flash_brightness <= 1.0:
		problems.append("flash_brightness muss größer als 1 sein (ist %s)." % flash_brightness)
	if not is_finite(count_up_duration_s) or count_up_duration_s <= 0.0:
		problems.append(
			"count_up_duration_s muss größer als 0 sein (ist %s)." % count_up_duration_s
		)
	if not is_finite(page_slide_px) or page_slide_px < 0.0:
		problems.append("page_slide_px muss mindestens 0 sein (ist %s)." % page_slide_px)
	return problems
