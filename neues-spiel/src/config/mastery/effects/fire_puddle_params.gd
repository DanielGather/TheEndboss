class_name FirePuddleParams
extends Resource
## Die Werte einer Feuerpfütze (`EmberPuddleField`): wie lange sie brennt, wie groß sie ist, was
## ihre Takte anrichten und wie sie aussieht. Genutzt von Glutsamen (Pfütze an jedem Treffer) und
## Korona (Flammenschweif hinter dem Sonnenfeuer), je mit eigenen Werten.

@export_group("Wirkung")
## Wie lange eine Pfütze brennt, in Millisekunden (größer als 0). Beispiel: 2000 = 2 s.
@export var duration_ms: float = 2000.0
## Radius der Pfütze in Einheiten (größer als 0). Beispiel: 50.
@export var radius_px: float = 50.0
## Schaden je Takt in Prozent des Treffers (größer als 0, höchstens 100). Beispiel: 20.
@export var damage_percent: float = 20.0
## Abstand der Takte in Millisekunden (größer als 0). Beispiel: 500.
@export var tick_ms: float = 500.0
## Wie stark der Pfützenschaden Lebensraub auslöst, 0 bis 1. Beispiel: 0,1.
@export var lifesteal_coefficient: float = 0.1
## Höchstens so viele Pfützen zugleich; darüber geht die älteste (mindestens 1). Beispiel: 40.
@export var max_puddles: int = 40

@export_group("Aussehen")
## Füllfarbe einer frischen Pfütze (die Deckkraft sinkt mit der verbleibenden Zeit).
@export var fill_color: Color = Color(1.0, 0.42, 0.1, 0.45)
## Farbe des Randes.
@export var edge_color: Color = Color(1.0, 0.7, 0.25, 0.7)
## Breite des Randes in Einheiten (mindestens 0; 0 = kein Rand).
@export var edge_width_px: float = 2.0
## Glühen über der Fläche (Rune Verweilen: „glühender Boden“, PRD Kettenblitz/Pulsschlag 7): ein
## weicher, leuchtender Verlauf in der Randfarbe, der langsam pulsiert. Deckkraft 0 bis 1; 0 = kein
## Glühen (Glutsamen und Korona).
@export var glow_alpha: float = 0.0
## Wie oft das Glühen je Sekunde pulsiert (mindestens 0).
@export var glow_pulse_per_s: float = 1.5
## Wie stark es dabei schwankt, 0 bis 1 (0 = gleichmäßig).
@export var glow_pulse_amount: float = 0.35
## Zeichenreihenfolge (`z_index`), negativ = unter den Gegnern. Beispiel: -1.
@export var z_index: int = -1
## Zeichenreihenfolge im Boss-Kampf (nur der Boden der Rune Verweilen): Der Boden der Arena liegt
## auf 0, darunter wäre die Pfütze unsichtbar. Beispiel: 0.
@export var arena_z_index: int = 0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("duration_ms", duration_ms))
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	if not is_finite(damage_percent) or damage_percent <= 0.0 or damage_percent > 100.0:
		problems.append(
			"damage_percent muss größer als 0 und höchstens 100 sein (ist %s)." % damage_percent
		)
	problems.append_array(ConfigChecks.find_positive_problems("tick_ms", tick_ms))
	problems.append_array(
		ConfigChecks.find_range_problems("lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0)
	)
	if max_puddles < 1:
		problems.append("max_puddles muss mindestens 1 sein (ist %d)." % max_puddles)
	problems.append_array(ConfigChecks.find_non_negative_problems("edge_width_px", edge_width_px))
	problems.append_array(ConfigChecks.find_range_problems("glow_alpha", glow_alpha, 0.0, 1.0))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("glow_pulse_per_s", glow_pulse_per_s)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("glow_pulse_amount", glow_pulse_amount, 0.0, 1.0)
	)
	return problems
