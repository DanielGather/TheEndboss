class_name FirewaveRing
extends RefCounted
## Ein sichtbarer Ring der Feuerwelle (`ActivePulseRing` in FirewaveController.ts in TheIdle): wo,
## wie groß und wie alt. Nur Optik, gehört der Ansicht.

var center: Vector2
var radius: float
var age_ms: float = 0.0
## Rücklauf (Nachhall): Der Ring läuft von außen zur Mitte.
var is_echo: bool = false
## Druckwelle: Ein heller Druckring läuft vor der Front.
var pushes: bool = false
## Eigene Farbe (Glutbeben); Alpha 0 = die Farbe der Config.
var tint: Color = Color(0, 0, 0, 0)


static func create(ring_center: Vector2, ring_radius: float) -> FirewaveRing:
	var ring := FirewaveRing.new()
	ring.center = ring_center
	ring.radius = ring_radius
	return ring
