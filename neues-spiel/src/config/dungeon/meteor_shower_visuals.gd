class_name MeteorShowerVisuals
extends Resource
## Das Aussehen des Meteorschauers aus Godot-Effekten (PRD Fähigkeiten-Wandlung 6, Wunsch von
## Daniel vom 22.11.2026): ein Warnkreis am Boden, der sich bis zum Einschlag von innen füllt, ein
## wachsender Schatten, ein glühender Meteor mit Funkenschweif, der schräg von oben auf den Punkt
## fällt, und beim Einschlag Blitz, Druckwellen-Ring, Funken, Brocken, ein Brandfleck und ein kurzes
## Wackeln. Größen sind Anteile des Meteor-Radius, damit größere Meteore größer aussehen. Die Farben
## von Warnring und Einschlag stehen weiter in der `MeteorShowerConfig`.

@export_group("Warnung")
## Deckkraft der Füllung, die sich bis zum Einschlag von innen ausbreitet, von 0 bis 1. Beispiel:
## 0,16.
@export_range(0.0, 1.0, 0.01) var warning_fill_alpha: float = 0.16
## Wie schnell der Warnring am Anfang pulsiert, in Schwingungen je Sekunde (größer als 0). Beispiel:
## 1,5.
@export var warning_pulse_start_hz: float = 1.5
## Wie schnell er kurz vor dem Einschlag pulsiert (größer als 0). Beispiel: 7.
@export var warning_pulse_end_hz: float = 7.0
## Wie stark die Helligkeit des Rings pulsiert, von 0 bis 1. Beispiel: 0,35.
@export_range(0.0, 1.0, 0.01) var warning_pulse_amount: float = 0.35
## Farbe des Schattens am Boden (Alpha = Deckkraft kurz vor dem Einschlag).
@export var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.35)
## Radius des Schattens am Anfang der Warnung, als Anteil des Meteor-Radius (größer als 0).
## Beispiel: 0,15.
@export var shadow_start_ratio: float = 0.15
## Radius des Schattens beim Einschlag, als Anteil des Meteor-Radius (größer als 0). Beispiel: 0,6.
@export var shadow_end_ratio: float = 0.6

@export_group("Fall")
## Im letzten Teil der Warnung ist der fallende Meteor zu sehen, als Anteil der Warnzeit (größer
## als 0, höchstens 1). Beispiel: 0,45 = die letzten 45 %.
@export_range(0.05, 1.0, 0.01) var fall_visible_fraction: float = 0.45
## Wo der Meteor startet, relativ zum Einschlagspunkt in Einheiten (schräg von oben). Beispiel:
## (-260, -620).
@export var fall_offset: Vector2 = Vector2(-260.0, -620.0)
## Radius des hellen Kerns als Anteil des Meteor-Radius (größer als 0). Beispiel: 0,1.
@export var core_radius_ratio: float = 0.1
## Farbe des Kerns.
@export var core_color: Color = Color(1.0, 0.95, 0.8, 1.0)
## Radius des Glühens um den Kern als Anteil des Meteor-Radius (größer als 0). Beispiel: 0,3.
@export var glow_radius_ratio: float = 0.3
## Farbe des Glühens (Alpha = Deckkraft).
@export var glow_color: Color = Color(1.0, 0.45, 0.1, 0.9)
## Länge des Glutstreifens hinter dem Meteor als Anteil des Meteor-Radius (mindestens 0). Beispiel:
## 1,3.
@export var streak_length_ratio: float = 1.3
## Farbe des Glutstreifens (Alpha = Deckkraft direkt hinter dem Meteor).
@export var streak_color: Color = Color(1.0, 0.5, 0.12, 0.6)
## Funken des Schweifs gleichzeitig (mindestens 1). Beispiel: 40.
@export var trail_amount: int = 40
## So viele Sekunden lebt ein Funke des Schweifs (größer als 0). Beispiel: 0,45.
@export var trail_lifetime_s: float = 0.45
## Kleinste Größe eines Schweif-Funkens in Einheiten bei einem Meteor mit `size_reference_radius_px`
## (größer als 0). Beispiel: 18.
@export var trail_size_min: float = 18.0
## Größte Größe eines Schweif-Funkens (größer als 0). Beispiel: 36.
@export var trail_size_max: float = 36.0
## Farbe eines Schweif-Funkens am Anfang.
@export var trail_start_color: Color = Color(1.0, 0.7, 0.25, 0.9)
## Farbe am Ende (meist durchsichtig).
@export var trail_end_color: Color = Color(0.8, 0.12, 0.0, 0.0)
## Tempo der Schweif-Funken nach hinten in Einheiten je Sekunde (mindestens 0). Beispiel: 50.
@export var trail_speed: float = 50.0
## Streuung des Schweifs in Grad (0 bis 180). Beispiel: 20.
@export_range(0.0, 180.0, 1.0) var trail_spread_deg: float = 20.0

@export_group("Einschlag")
## Dauer des hellen Blitzes in Sekunden (größer als 0). Beispiel: 0,18.
@export var flash_duration_s: float = 0.18
## Farbe des Blitzes (Alpha = Deckkraft am Anfang).
@export var flash_color: Color = Color(1.0, 0.9, 0.6, 0.9)
## Radius des Blitzes als Anteil des Meteor-Radius (größer als 0). Beispiel: 1,2.
@export var flash_radius_ratio: float = 1.2
## Dauer des Druckwellen-Rings in Sekunden (größer als 0). Beispiel: 0,4.
@export var shockwave_duration_s: float = 0.4
## Farbe des Rings (Alpha = Deckkraft am Anfang).
@export var shockwave_color: Color = Color(1.0, 0.6, 0.2, 0.85)
## Dicke des Rings in Einheiten (größer als 0). Beispiel: 7.
@export var shockwave_width_px: float = 7.0
## Radius des Rings am Anfang und am Ende, als Anteil des Meteor-Radius (größer als 0). Beispiel:
## 0,3 und 1,35.
@export var shockwave_start_ratio: float = 0.3
## Siehe `shockwave_start_ratio`.
@export var shockwave_end_ratio: float = 1.35
## Funken beim Einschlag (mindestens 0). Beispiel: 36.
@export var spark_count: int = 36
## Tempo der Funken nach außen in Einheiten je Sekunde (größer als 0). Beispiel: 420.
@export var spark_speed: float = 420.0
## So viele Sekunden leben die Funken (größer als 0). Beispiel: 0,55.
@export var spark_lifetime_s: float = 0.55
## Kleinste und größte Größe eines Funkens in Einheiten (größer als 0). Beispiel: 12 und 26.
@export var spark_size_min: float = 12.0
## Siehe `spark_size_min`.
@export var spark_size_max: float = 26.0
## Farbe der Funken am Anfang (sie verblassen zu durchsichtig).
@export var spark_color: Color = Color(1.0, 0.75, 0.3, 1.0)
## Gesteinsbrocken beim Einschlag (mindestens 0). Beispiel: 10.
@export var debris_count: int = 10
## Tempo der Brocken in Einheiten je Sekunde (größer als 0). Beispiel: 230.
@export var debris_speed: float = 230.0
## So viele Sekunden leben die Brocken (größer als 0). Beispiel: 0,7.
@export var debris_lifetime_s: float = 0.7
## Kleinste und größte Größe eines Brockens in Einheiten (größer als 0). Beispiel: 4 und 8.
@export var debris_size_min: float = 4.0
## Siehe `debris_size_min`.
@export var debris_size_max: float = 8.0
## Farbe der Brocken.
@export var debris_color: Color = Color("4a2b1c")
## Bildschirmwackeln je Einschlag in Pixeln (mindestens 0). Beispiel: 2.
@export var shake_px: float = 2.0
## Dauer des Wackelns in Millisekunden (mindestens 0). Beispiel: 110.
@export var shake_ms: float = 110.0
## Das Wackeln wächst mit der Größe des Meteors, höchstens um diesen Faktor (größer als 0).
## Beispiel: 3 (der Riesenmeteor des Weltenbrechers wackelt stärker).
@export var max_shake_scale: float = 3.0
## Höchstens so viele Partikel-Effekte gleichzeitig (Leistung; mindestens 1). Darüber zeigt ein
## Einschlag nur Blitz, Ring und Brandfleck. Beispiel: 60.
@export var max_particle_effects: int = 60

@export_group("Brandfleck")
## So lange bleibt der Brandfleck sichtbar, in Sekunden (größer als 0). Beispiel: 2,5.
@export var scorch_duration_s: float = 2.5
## Farbe des Brandflecks (Alpha = Deckkraft am Anfang).
@export var scorch_color: Color = Color(0.08, 0.04, 0.02, 0.45)
## Radius des Brandflecks als Anteil des Meteor-Radius (größer als 0). Beispiel: 0,85.
@export var scorch_radius_ratio: float = 0.85
## Farbe der Glut im Brandfleck (verblasst schneller als der Fleck).
@export var scorch_glow_color: Color = Color(1.0, 0.35, 0.05, 0.4)

@export_group("Lava (Glutkrater)")
## Blasen je Lavafeld, die auf- und abschwellen (mindestens 0). Beispiel: 5.
@export var lava_bubble_count: int = 5
## Wie schnell die Blasen schwellen, in Schwingungen je Sekunde (größer als 0). Beispiel: 1,2.
@export var lava_bubble_hz: float = 1.2
## Farbe der Blasen (Alpha = Deckkraft auf dem Höhepunkt).
@export var lava_bubble_color: Color = Color(1.0, 0.85, 0.35, 0.8)

@export_group("Größe und Tiefe")
## Bei diesem Meteor-Radius gelten die Partikelgrößen wie eingetragen; größere Meteore haben
## größere Partikel (größer als 0). Beispiel: 120.
@export var size_reference_radius_px: float = 120.0
## Zeichenreihenfolge der Bodeneffekte (Warnung, Schatten, Brandfleck), negativ = unter den
## Gegnern. Beispiel: -1.
@export var ground_z_index: int = -1
## Zeichenreihenfolge des fallenden Meteors und des Einschlags, über den Gegnern (deren Tiefe ist
## ihre Höhe im Bild, bis etwa 2500). Beispiel: 2800.
@export var air_z_index: int = 2800


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for property_name: String in [
		"warning_pulse_start_hz",
		"warning_pulse_end_hz",
		"shadow_start_ratio",
		"shadow_end_ratio",
		"core_radius_ratio",
		"glow_radius_ratio",
		"trail_lifetime_s",
		"trail_size_min",
		"trail_size_max",
		"flash_duration_s",
		"flash_radius_ratio",
		"shockwave_duration_s",
		"shockwave_width_px",
		"shockwave_start_ratio",
		"shockwave_end_ratio",
		"spark_speed",
		"spark_lifetime_s",
		"spark_size_min",
		"spark_size_max",
		"debris_speed",
		"debris_lifetime_s",
		"debris_size_min",
		"debris_size_max",
		"scorch_duration_s",
		"scorch_radius_ratio",
		"size_reference_radius_px",
		"max_shake_scale",
		"lava_bubble_hz",
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(property_name, get(property_name))
		)
	for property_name: String in ["streak_length_ratio", "trail_speed", "shake_px", "shake_ms"]:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(property_name, get(property_name))
		)
	for property_name: String in ["warning_fill_alpha", "warning_pulse_amount"]:
		problems.append_array(
			ConfigChecks.find_range_problems(property_name, get(property_name), 0.0, 1.0)
		)
	problems.append_array(
		ConfigChecks.find_range_problems("fall_visible_fraction", fall_visible_fraction, 0.05, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("trail_spread_deg", trail_spread_deg, 0.0, 180.0)
	)
	if trail_amount < 1:
		problems.append("trail_amount muss mindestens 1 sein (ist %d)." % trail_amount)
	if max_particle_effects < 1:
		problems.append(
			"max_particle_effects muss mindestens 1 sein (ist %d)." % max_particle_effects
		)
	for count_name: String in ["spark_count", "debris_count", "lava_bubble_count"]:
		if int(get(count_name)) < 0:
			problems.append(
				"%s darf nicht negativ sein (ist %d)." % [count_name, int(get(count_name))]
			)
	return problems
