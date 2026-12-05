class_name BoundSpellConfig
extends Resource
## Der gebundene Zauber im Bindungsplatz eines Boss-Stabs, wenn ein Auslöser ihn zündet (PRD Zauber,
## Auslöser, Runenwörter 5.2): Er wirkt einmal, mit einem Anteil seines Schadens, am Ziel des
## Auslösers (ohne Ziel an der Figur). Für den Glutstrahl heißt „einmal“ ein kurzer Strahl, für die
## Glutgeister ein zusätzlicher Geist auf Zeit. Die Runen des Stabs gelten nicht für ihn.

@export_group("Schaden")
## Anteil am Schaden des Zaubers in Prozent, mit dem ein ausgelöster Zauber trifft (60 = 60 %).
@export var triggered_damage_percent: float = 60.0

@export_group("Dauer")
## So lange brennt ein ausgelöster Glutstrahl auf dem Ziel, in Millisekunden.
@export var beam_duration_ms: float = 1000.0
## So lange lebt ein ausgelöster zusätzlicher Glutgeist, in Millisekunden.
@export var spirit_lifetime_ms: float = 6000.0
## Höchstzahl der ausgelösten zusätzlichen Glutgeister zugleich. Ist sie erreicht, erneuert ein
## weiterer Auslöser den Geist, der als Nächstes erlöschen würde.
@export var max_extra_spirits: int = 2

@export_group("Auslöser")
## Abstand der Würfe des Blink-Auslösers, der nach einem Blink mehrmals hintereinander zündet, in
## Millisekunden (0 = alle zugleich).
@export var blink_repeat_interval_ms: float = 150.0

@export_group("Regeln-Fenster")
## Die Texte der Seite „Zweitzauber und Auslöser“ (Etappe 12, `TriggerInfoBuilder`).
@export var info: TriggerInfoConfig


## Faktor auf den Schaden eines ausgelösten Zaubers (0,6 bei 60 %).
func get_damage_factor() -> float:
	return triggered_damage_percent / 100.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if triggered_damage_percent <= 0.0:
		problems.append("triggered_damage_percent muss größer als 0 sein.")
	if beam_duration_ms <= 0.0:
		problems.append("beam_duration_ms muss größer als 0 sein.")
	if spirit_lifetime_ms <= 0.0:
		problems.append("spirit_lifetime_ms muss größer als 0 sein.")
	if blink_repeat_interval_ms < 0.0:
		problems.append("blink_repeat_interval_ms darf nicht negativ sein.")
	if max_extra_spirits < 1:
		problems.append("max_extra_spirits muss mindestens 1 sein.")
	if info == null:
		problems.append("info fehlt.")
	else:
		for info_problem in info.validate():
			problems.append("info: %s" % info_problem)
	return problems
