class_name WarlockSweepWallConfig
extends Resource
## Die Feuerwand des Warlock (PRD Warlock-Mechaniken, Abschnitt 3): Eine Wand fährt von links oder
## rechts (zufällig) einmal über die ganze Arena, über die volle Höhe. Ausweichen geht nur mit
## Blink durch die Wand hindurch. Die Optik steht getrennt von Ablauf und Schaden (Regel 8).
## Nicht umgesetzt (das PRD stellt beides auf 0 und nennt es optional): Zusatzschaden in Prozent des
## Lebens der Figur und Rückstoß.

@export_group("Ablauf")
## Ist die Feuerwand eingeschaltet? Ausgeschaltet zaubert der Warlock sie nicht.
@export var enabled: bool = true
## Vorwarnzeit am Startrand in Sekunden. Die Wut kann sie verkürzen (`enrage_telegraph_multiplier`).
@export var telegraph_s: float = 1.2
## Geschwindigkeit der Wand in Einheiten pro Sekunde.
@export var speed_px_per_sec: float = 700.0
## Breite der Wand in Einheiten. Muss zusammen mit dem Durchmesser der Figur kleiner sein als die
## Sprungweite von Blink, sonst lässt sich die Wand nicht überspringen (Warnung beim Start).
@export var width_px: float = 60.0
## Abklingzeit in Sekunden. Die Wut verkürzt sie (`enrage_cooldown_multiplier`).
@export var cooldown_s: float = 8.0
## Kommt die erste Wand sofort, sobald die Phase sie freigibt (Phase 2)? Aus: erst nach einer vollen
## Abklingzeit.
@export var starts_ready: bool = true
## Kommt die Wand in Phase 2 zweimal hintereinander, die zweite von der Gegenseite? In der Wut
## kommt sie nur einmal (sie darf sich dann mit dem Strahlenkreuz überschneiden).
@export var second_wall_in_phase_two: bool = true
## Wie viele Sekunden nach dem Beginn der ersten Wand die zweite beginnt (die Vorwarnung der
## Gegenseite). Beide können zugleich unterwegs sein.
@export var second_wall_delay_s: float = 2.0
## Ab welcher Boss-Phase die Wand verfügbar ist (1 = von Anfang an). In der Wut immer verfügbar.
@export var min_phase: int = 2

@export_group("Schaden")
## Schaden an der Figur. Die Wand trifft jede Figur höchstens einmal.
@export var damage: float = 40.0

@export_group("Optik")
## Hauptfarbe der Wand.
@export var color_core: Color = Color("ff6a1a")
## Farbe der Vorderkante (hell).
@export var color_edge: Color = Color("ffd27a")
## Farbe der Rückseite der Wand (dunkel).
@export var color_back: Color = Color("5a0b0b")
## Farbe der Vorwarnung am Rand.
@export var color_telegraph: Color = Color(1.0, 0.15, 0.1, 0.55)
## Wand mit Shader (fließendes Rauschen)? Aus: ein einfacher Farbverlauf.
@export var use_shader: bool = true
## Wie schnell das Rauschen der Wand fließt (Shader).
@export var noise_scroll_speed: float = 1.5
## Anzahl der Funken, die von der Vorderkante nach hinten wegfliegen (0 = keine).
@export var particle_amount: int = 80
## Zieht die Wand ein verblassendes Nachglühen hinter sich her?
@export var trail_enabled: bool = true
## Länge des Nachglühens in Einheiten.
@export var trail_length_px: float = 220.0
## Breite der hellen Vorderkante in Einheiten.
@export var edge_width_px: float = 4.0
## Wie oft die Vorderkante pro Sekunde flackert.
@export var edge_flicker_hz: float = 18.0
## Breite des glühenden Streifens der Vorwarnung am Rand in Einheiten.
@export var telegraph_strip_width_px: float = 48.0
## Wie oft der Streifen der Vorwarnung pro Sekunde pulsiert.
@export var telegraph_pulse_hz: float = 3.0
## Stärke des Kamerawackelns, wenn die Wand erscheint, in Einheiten (0 = kein Wackeln).
@export var screen_shake_px: float = 3.0
## Dauer des Kamerawackelns in Millisekunden.
@export var screen_shake_ms: float = 200.0


## Ist die Wand in dieser Phase verfügbar? In der Wut gilt jede Phase.
func is_available_in(phase_number: int, is_enraged: bool) -> bool:
	if not enabled:
		return false
	return is_enraged or phase_number >= min_phase


## Gibt zurück, warum sich die Wand nicht per Blink überspringen lässt, sonst einen leeren Text:
## Die Wand plus der Durchmesser der Figur muss kleiner sein als die Sprungweite.
func get_blink_problem(blink_distance: float, player_radius: float) -> String:
	if width_px + player_radius * 2.0 < blink_distance:
		return ""
	return (
		(
			"Die Feuerwand (Breite %s) plus Figur (Durchmesser %s) ist nicht kleiner als die Sprungweite"
			+ " von Blink (%s): Sie lässt sich nicht überspringen."
		)
		% [width_px, player_radius * 2.0, blink_distance]
	)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if min_phase < 1:
		problems.append("min_phase muss mindestens 1 sein (ist %d)." % min_phase)
	if particle_amount < 0:
		problems.append("particle_amount muss mindestens 0 sein.")
	problems.append_array(_find_problems_of(_get_positive_values(), true))
	problems.append_array(_find_problems_of(_get_non_negative_values(), false))
	return problems


func _get_positive_values() -> Dictionary[String, float]:
	return {
		"speed_px_per_sec": speed_px_per_sec,
		"width_px": width_px,
		"cooldown_s": cooldown_s,
		"trail_length_px": trail_length_px,
		"edge_width_px": edge_width_px,
		"telegraph_strip_width_px": telegraph_strip_width_px,
	}


func _get_non_negative_values() -> Dictionary[String, float]:
	return {
		"telegraph_s": telegraph_s,
		"second_wall_delay_s": second_wall_delay_s,
		"damage": damage,
		"noise_scroll_speed": noise_scroll_speed,
		"edge_flicker_hz": edge_flicker_hz,
		"telegraph_pulse_hz": telegraph_pulse_hz,
		"screen_shake_px": screen_shake_px,
		"screen_shake_ms": screen_shake_ms,
	}


func _find_problems_of(values: Dictionary[String, float], must_be_positive: bool) -> Array[String]:
	var problems: Array[String] = []
	for value_name in values:
		var value := values[value_name]
		if must_be_positive and (not is_finite(value) or value <= 0.0):
			problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [value_name, value])
		elif not must_be_positive and (not is_finite(value) or value < 0.0):
			problems.append("%s muss endlich und mindestens 0 sein (ist %s)." % [value_name, value])
	return problems
