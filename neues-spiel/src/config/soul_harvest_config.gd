class_name SoulHarvestConfig
extends Resource
## Die Seelenernte des Seelenhirten (PRD Boss3_Seelenhirte, Abschnitt 3.4): Bei 70 % und 40 % Leben
## teleportiert er in die Mitte, ist immun, ruft Seelenanker und zaubert; ist die Leiste voll,
## stirbt die Figur. Zerstört sie alle Anker, bricht der Zauber ab und er ist erschöpft. Index 0 der
## Listen ist Ernte I, Index 1 Ernte II. Optik: `HarvestLook` und `AnchorLook`.

@export_group("Ablauf")
## Ist die Seelenernte eingeschaltet? Aus: Die Phasen wechseln direkt bei 70 % und 40 %.
@export var enabled: bool = true
## Anzahl der Anker je Ernte (I, II).
@export var anchor_count: Array[int] = [3, 4]
## Dauer des Zaubers je Ernte in Sekunden (I, II); ist er fertig, stirbt die Figur.
@export var cast_s: Array[float] = [24.0, 30.0]

@export_group("Teleport")
## Wie lange der Boss verschwindet, in Sekunden (kein Ziel, kein Kontakt).
@export var teleport_out_s: float = 0.4
## Wie lange der Bodenkreis in der Mitte allein glüht, in Sekunden.
@export var teleport_marker_s: float = 0.6
## Wie lange der Boss in der Mitte auftaucht, in Sekunden (ab hier immun).
@export var teleport_in_s: float = 0.3

@export_group("Anker")
## Radius des Kreises um die Mitte, auf dem die Anker gleichmäßig verteilt stehen.
@export var anchor_ring_radius: float = 420.0
## Grundleben eines Ankers (ohne Ausrüstung); wächst mit dem Schaden der Figur.
@export var anchor_hp: float = 8.0
## Radius des Trefferkreises eines Ankers.
@export var anchor_hitbox_radius: float = 34.0
## Fokus-Regel: So viele Sekunden ohne Treffer, dann heilt sich ein Anker vollständig.
@export var anchor_regen_delay_s: float = 3.0
## Der Seelenblitz, den jeder lebende Anker auf die Figur schießt (Schaden wächst mit ihrem Leben).
@export var anchor_bolt: WarlockArcaneOrbConfig

@export_group("Seelenflut")
## Fährt in Ernte II einmal eine Seelenflut durch die Arena? (In Ernte I nie.)
@export var flood_in_second_harvest: bool = true
## Bei diesem Fortschritt des Zaubers (0 bis 1) beginnt die Seelenflut in Ernte II.
@export var flood_at_cast_fraction: float = 0.5

@export_group("Erschöpft")
## So lange ist der Boss nach dem letzten Anker erschöpft (steht, greift nicht an), in Sekunden.
@export var exhausted_s: float = 6.0
## Faktor auf den Schaden, den der erschöpfte Boss nimmt.
@export var exhausted_damage_taken_multiplier: float = 1.5


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if anchor_count.size() != 2:
		problems.append("anchor_count braucht zwei Werte (ist %d)." % anchor_count.size())
	for count in anchor_count:
		if count < 1:
			problems.append("anchor_count: jeder Wert mindestens 1 (ist %d)." % count)
	if cast_s.size() != 2:
		problems.append("cast_s braucht zwei Werte (ist %d)." % cast_s.size())
	for seconds in cast_s:
		if not is_finite(seconds) or seconds <= 0.0:
			problems.append("cast_s: jeder Wert größer als 0 (ist %s)." % seconds)
	var positive_values: Dictionary[String, float] = {
		"teleport_out_s": teleport_out_s,
		"teleport_marker_s": teleport_marker_s,
		"teleport_in_s": teleport_in_s,
		"anchor_ring_radius": anchor_ring_radius,
		"anchor_hp": anchor_hp,
		"anchor_hitbox_radius": anchor_hitbox_radius,
		"anchor_regen_delay_s": anchor_regen_delay_s,
		"exhausted_s": exhausted_s,
	}
	for value_name in positive_values:
		var value := positive_values[value_name]
		if not is_finite(value) or value <= 0.0:
			problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [value_name, value])
	var multiplier := exhausted_damage_taken_multiplier
	if not is_finite(multiplier) or multiplier < 1.0:
		problems.append(
			"exhausted_damage_taken_multiplier muss mindestens 1 sein (ist %s)." % multiplier
		)
	var fraction := flood_at_cast_fraction
	if not is_finite(fraction) or fraction < 0.0 or fraction > 1.0:
		problems.append("flood_at_cast_fraction muss zwischen 0 und 1 liegen (ist %s)." % fraction)
	if anchor_bolt == null:
		problems.append("anchor_bolt fehlt.")
	else:
		for problem in anchor_bolt.validate():
			problems.append("anchor_bolt: %s" % problem)
	return problems
