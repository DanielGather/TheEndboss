class_name AreaPulse
extends RefCounted
## Ein Puls einer Fläche um die Figur (Feuerwelle, Tick des Flammenmantels): wo, wie groß und wen er
## trifft. Die Szene zeigt ihn (Ring der Feuerwelle), die Welt wendet die Treffer an. Nach `create`
## nie verändert.

var center: Vector2
var radius: float
var hits: Array[AbilityHit]
## Ist es der Rücklauf einer Welle (Nachhall)? Die Ansicht zeigt dann einen schrumpfenden Ring.
var is_echo: bool = false
## Stößt der Puls die Getroffenen weg (Druckwelle)? Die Ansicht zeigt dann einen Druckring.
var pushes: bool = false
## Eigene Farbe der Welle (Glutbeben); Alpha 0 = die Farbe der Feuerwelle.
var tint: Color = Color(0, 0, 0, 0)
## Pulsschlag-Form Feuerwalze: die Richtung des Halbkreises; `Vector2.ZERO` = ein voller Kreis. Nur
## für die Optik.
var facing: Vector2 = Vector2.ZERO
## Pulsschlag-Form Implosion: Läuft die Welle von außen nach innen? Nur für die Optik.
var runs_inward: bool = false


static func create(
	pulse_center: Vector2, pulse_radius: float, pulse_hits: Array[AbilityHit]
) -> AreaPulse:
	var pulse := AreaPulse.new()
	pulse.center = pulse_center
	pulse.radius = pulse_radius
	pulse.hits = pulse_hits
	for hit in pulse_hits:
		hit.area_center = pulse_center
		hit.has_area_center = true
	return pulse
