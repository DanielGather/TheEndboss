class_name FrostNovaConfig
extends Resource
## Die Frostnova des Deathknight, „Der Winter“ (PRD Boss2_Deathknight 3.4, neu nach Daniels
## Probelauf 19.11.2026: „80–85 % des Bildschirms sollen weiß eingedeckt werden und es soll nur ein
## kleiner Kreis auf der Karte noch frei sein … ruhig 30–40 % des Lebens … 5 Sekunden erstmal
## Zeit“): Er bleibt stehen, fast die ganze Arena färbt sich weiß, nur ein Kreis an einer
## zufälligen Stelle bleibt frei. Wer beim Einfrieren nicht darin steht, verliert einen Anteil
## seines vollen Lebens. Danach liegt das Eis noch eine Weile, und der Kreis zu verlassen kostet
## noch einmal so viel.

@export_group("Ablauf")
## Ist die Frostnova eingeschaltet? Aus: Sie kommt nie.
@export var enabled: bool = true
## Ab dieser Phase kommt sie (1 bis 3).
@export var min_phase: int = 3
## Wann die erste kommt, in Sekunden nach dem Beginn der Phase `min_phase`.
@export var first_cast_s: float = 2.0
## Pause vom Ende des Eises (`hold_s` nach dem Einfrieren) bis zur nächsten Warnung, in Sekunden.
@export var cooldown_s: float = 11.0

@export_group("Fläche")
## So lange färbt sich die Arena, in Sekunden; so lange hat die Figur Zeit, in den freien Kreis zu
## kommen. Der Boss steht dabei.
@export var warning_s: float = 5.0
## Dieser Anteil der Arena friert (0 bis 1); der Rest ist der freie Kreis. Beispiel: 0,85.
@export var frozen_share: float = 0.85
## Schaden beim Einfrieren in Prozent des vollen Lebens der Figur (beim Kampfstart).
@export var damage_percent_of_max_hp: float = 35.0
## So lange liegt das Eis nach dem Einfrieren, in Sekunden (Daniel 19.11.2026): Wer den Kreis in
## dieser Zeit verlässt, verliert den Anteil noch einmal. Der Boss steht dabei weiter.
@export var hold_s: float = 4.0

@export_group("Frostblitze")
## So viele Frostblitze fliegen je Eis vom Rand auf die Figur (Daniel 19.11.2026); 0 = keine.
@export var bolt_count: int = 6
## Wann der erste fliegt, in Sekunden nach dem Einfrieren.
@export var bolt_first_s: float = 0.3
## Abstand zwischen zwei Blitzen, in Sekunden.
@export var bolt_interval_s: float = 0.6
## Tempo eines Blitzes in Einheiten pro Sekunde.
@export var bolt_speed: float = 800.0
## Radius eines Blitzes (für den Treffer), in Arena-Einheiten.
@export var bolt_radius: float = 14.0
## So weit startet ein Blitz mindestens von der Figur; liegt die zufällige Stelle am Rand näher,
## startet er gegenüber. Höchstens die halbe kürzere Seite der Arena.
@export var bolt_min_spawn_distance: float = 400.0
## Schaden eines Blitzes in Prozent des vollen Lebens der Figur (beim Kampfstart).
@export var bolt_damage_percent_of_max_hp: float = 10.0

@export_group("Optik")
## Farbe der gefrorenen Fläche; die Deckkraft wächst mit der Warnung von 0 bis zu diesem Alpha.
@export var frozen_color: Color = Color(0.92, 0.97, 1.0, 0.6)
## Farbe des Randes um den freien Kreis (voll sichtbar, solange die Arena sich färbt).
@export var edge_color: Color = Color(0.55, 0.85, 1.0, 1.0)
## Breite des Randes in Arena-Einheiten.
@export var edge_width: float = 4.0
## Höhe der waagerechten Streifen, aus denen die Fläche um den Kreis gezeichnet wird (kleiner =
## runder, aber mehr Rechtecke).
@export var strip_height: float = 6.0
## Farbe eines Frostblitzes.
@export var bolt_color: Color = Color(0.7, 0.92, 1.0, 1.0)
## Länge des Schweifs hinter einem Blitz, in Arena-Einheiten.
@export var bolt_trail_length: float = 60.0


## Kommt sie in dieser Phase?
func is_available_in(phase: BossPhase.Phase) -> bool:
	return enabled and phase >= min_phase


## Der Radius des freien Kreises in einer Arena dieser Größe: Seine Fläche ist der Teil, der nicht
## friert.
func get_safe_radius(arena_size: Vector2) -> float:
	return sqrt((1.0 - frozen_share) * arena_size.x * arena_size.y / PI)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if min_phase < 1 or min_phase > 3:
		problems.append("min_phase muss zwischen 1 und 3 liegen (ist %d)." % min_phase)
	if not (0.0 < frozen_share and frozen_share < 1.0):
		problems.append(
			"frozen_share muss größer als 0 und kleiner als 1 sein (ist %s)." % frozen_share
		)
	var positive_values: Dictionary[String, float] = {
		"cooldown_s": cooldown_s,
		"warning_s": warning_s,
		"hold_s": hold_s,
		"edge_width": edge_width,
		"strip_height": strip_height,
		"bolt_interval_s": bolt_interval_s,
		"bolt_speed": bolt_speed,
		"bolt_radius": bolt_radius,
		"bolt_min_spawn_distance": bolt_min_spawn_distance,
	}
	for value_name in positive_values:
		problems.append_array(
			ConfigChecks.find_positive_problems(value_name, positive_values[value_name])
		)
	var non_negative_values: Dictionary[String, float] = {
		"first_cast_s": first_cast_s,
		"bolt_first_s": bolt_first_s,
		"bolt_trail_length": bolt_trail_length,
	}
	for value_name in non_negative_values:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(value_name, non_negative_values[value_name])
		)
	if bolt_count < 0:
		problems.append("bolt_count muss mindestens 0 sein (ist %d)." % bolt_count)
	var percent_values: Dictionary[String, float] = {
		"damage_percent_of_max_hp": damage_percent_of_max_hp,
		"bolt_damage_percent_of_max_hp": bolt_damage_percent_of_max_hp,
	}
	for value_name in percent_values:
		problems.append_array(
			ConfigChecks.find_range_problems(value_name, percent_values[value_name], 0.0, 100.0)
		)
	return problems
