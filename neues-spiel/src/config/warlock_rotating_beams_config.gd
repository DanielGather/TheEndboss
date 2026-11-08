class_name WarlockRotatingBeamsConfig
extends Resource
## Das Strahlenkreuz des Warlock (PRD Warlock-Mechaniken, Abschnitt 4): Der Warlock verschwindet,
## erscheint in der Arenamitte und dreht dort Strahlen im Kreis um sich. Ausweichen: mitlaufen oder
## mit Blink über einen Strahl springen. Jede Mechanik hat eine Gruppe, die Optik steht getrennt von
## Ablauf und Schaden (Regel 8). Nicht umgesetzt (das PRD stellt es auf "aus"): das Ghostfire-Sprite
## als Strahl.
## Balancing-Hinweis: Bei Drehtempo w (Grad pro Sekunde) und Abstand r muss die Figur mit
## r mal w im Bogenmaß laufen können, bei 45 Grad pro Sekunde und r = 300 sind das etwa 235 pro
## Sekunde; gegen das Lauftempo der Figur prüfen.

@export_group("Ablauf")
## Ist das Strahlenkreuz eingeschaltet? Ausgeschaltet zaubert der Warlock es nicht.
@export var enabled: bool = true
## Wie lange der Warlock am alten Ort ausblendet (Sekunden). In dieser Zeit ist er nicht treffbar.
@export var teleport_out_sec: float = 0.4
## Wie lange der Bodenkreis in der Mitte allein glüht, bevor der Warlock erscheint (Sekunden). Auch
## dann ist der Warlock nicht treffbar, und der Kreis macht keinen Schaden.
@export var teleport_marker_sec: float = 0.6
## Wie lange der Warlock in der Mitte einblendet (Sekunden), bevor die Vorwarnung beginnt.
@export var teleport_in_sec: float = 0.3
## Vorwarnzeit der Strahlen in Sekunden: dünne Linien zeigen Startrichtungen und Drehrichtung. Die
## Wut kann sie verkürzen (`enrage_telegraph_multiplier`).
@export var telegraph_sec: float = 1.0
## Wie lange die Strahlen sich drehen (Sekunden).
@export var active_sec: float = 10.0
## Wie lange die Strahlen verblassen (Sekunden). Auch das ohne Schaden.
@export var fade_out_sec: float = 0.3
## Abklingzeit in Sekunden. Die Wut verkürzt sie (`enrage_cooldown_multiplier`).
@export var cooldown_s: float = 10.0
## Mit welchem Faktor trifft Schaden den Warlock in der Wut, solange das Strahlenkreuz läuft (vom
## Ausblenden bis zum Verblassen)? 0.3 = 70 % weniger Schaden, 1 = normal, 0 = unverwundbar.
@export var enrage_damage_taken_multiplier: float = 0.3
## Ab welcher Boss-Phase das Strahlenkreuz verfügbar ist. In der Wut immer verfügbar.
@export var min_phase: int = 2

@export_group("Strahlen")
## Anzahl der Strahlen, gleichmäßig um den Warlock verteilt (4 = Kreuz im Abstand von 90 Grad).
@export var beam_count: int = 4
## Breite eines Strahls in Einheiten.
@export var beam_width_px: float = 28.0
## Kein Schaden innerhalb dieses Radius um den Warlock (der Strahl beginnt erst außerhalb).
@export var inner_safe_radius_px: float = 40.0
## Um wie viel die Strahlen über die halbe Diagonale der Arena hinausreichen (Einheiten), damit es
## keinen sicheren Ort am Rand gibt.
@export var beam_length_buffer_px: float = 100.0
## Zufälliger Startwinkel? Aus: Der erste Strahl zeigt nach rechts (0 Grad).
@export var randomize_start_angle: bool = true
## Drehtempo am Anfang in Grad pro Sekunde.
@export var rotation_deg_per_sec: float = 40.0
## Drehtempo am Ende in Grad pro Sekunde (gleich dem Anfang = konstantes Tempo, es wächst
## gleichmäßig dorthin).
@export var rotation_deg_per_sec_max: float = 55.0
## Faktor auf beide Drehtempi in der Wut (1 = unverändert). Gilt für das Strahlenkreuz, das in der
## Wut beginnt.
@export var enrage_rotation_multiplier: float = 1.5
## Zufällige Drehrichtung? Aus: immer im Uhrzeigersinn.
@export var random_direction: bool = true
## Wechselt die Drehrichtung während der Drehung einmal zu einem zufälligen Zeitpunkt?
@export var change_direction: bool = true
## Frühester Zeitpunkt des Richtungswechsels, in Sekunden nach Beginn der Drehung.
@export var direction_change_min_sec: float = 4.0
## Spätester Zeitpunkt des Richtungswechsels (gewürfelt zwischen diesem und dem frühesten Wert). Ist
## er größer als die Drehzeit, bleibt es manchmal bei einer Richtung.
@export var direction_change_max_sec: float = 10.0

@export_group("Schaden")
## Schaden an der Figur bei einem Treffer (mehrere Strahlen gleichzeitig zählen als einer).
@export var damage_per_hit: float = 25.0
## Nach einem Treffer so lange kein weiterer Schaden (Sekunden), kein Schaden in jedem Frame.
@export var hit_cooldown_sec: float = 0.5
## Schaden am Warlock mal diesem Faktor, solange er in der Mitte steht und treffbar ist (1 =
## normal).
@export var boss_damage_taken_multiplier: float = 1.0

@export_group("Optik")
## Farbe im Kern der Strahlen (hell).
@export var color_core: Color = Color("ffd0c0")
## Farbe am Rand der Strahlen (dunkelrot).
@export var color_outer: Color = Color("b3121a")
## Farbe des Bodenkreises in der Mitte vor dem Erscheinen.
@export var color_marker: Color = Color(1.0, 0.25, 0.15, 0.7)
## Breite des Glühens im Verhältnis zur Strahlbreite.
@export var glow_width_factor: float = 2.2
## Deckkraft des Glühens (0 = aus).
@export var glow_alpha: float = 0.35
## Anzahl der Funken je Strahl (0 = keine).
@export var particles_per_beam: int = 30
## Anzahl der Partikel beim Ausblenden und Erscheinen (0 = keine).
@export var teleport_particle_amount: int = 40
## Radius des Bodenkreises und des Lichtkreises an der Mündung des Warlock in Einheiten.
@export var marker_radius_px: float = 80.0
## Radius des pulsierenden Lichtkreises, der in der Mitte um den Warlock liegt, in Einheiten.
@export var muzzle_radius_px: float = 36.0
## Wie oft Bodenkreis, Lichtkreis und Linien der Vorwarnung pro Sekunde pulsieren oder blinken.
@export var pulse_hz: float = 4.0
## Deckkraft der dünnen Linien in der Vorwarnung (0 bis 1).
@export var telegraph_alpha: float = 0.3
## Breite der dünnen Linien in der Vorwarnung in Einheiten.
@export var telegraph_width_px: float = 4.0


## Ist das Strahlenkreuz in dieser Phase verfügbar? In der Wut gilt jede Phase.
func is_available_in(phase_number: int, is_enraged: bool) -> bool:
	if not enabled:
		return false
	return is_enraged or phase_number >= min_phase


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if min_phase < 1:
		problems.append("min_phase muss mindestens 1 sein (ist %d)." % min_phase)
	if beam_count < 1:
		problems.append("beam_count muss mindestens 1 sein (ist %d)." % beam_count)
	if particles_per_beam < 0 or teleport_particle_amount < 0:
		problems.append("particles_per_beam und teleport_particle_amount müssen mindestens 0 sein.")
	if direction_change_max_sec < direction_change_min_sec:
		problems.append("direction_change_max_sec muss mindestens direction_change_min_sec sein.")
	if not is_finite(telegraph_alpha) or telegraph_alpha < 0.0 or telegraph_alpha > 1.0:
		problems.append("telegraph_alpha muss zwischen 0 und 1 liegen (ist %s)." % telegraph_alpha)
	problems.append_array(_find_problems_of(_get_positive_values(), true))
	problems.append_array(_find_problems_of(_get_non_negative_values(), false))
	return problems


func _get_positive_values() -> Dictionary[String, float]:
	return {
		"active_sec": active_sec,
		"cooldown_s": cooldown_s,
		"beam_width_px": beam_width_px,
		"boss_damage_taken_multiplier": boss_damage_taken_multiplier,
		"enrage_rotation_multiplier": enrage_rotation_multiplier,
		"marker_radius_px": marker_radius_px,
		"muzzle_radius_px": muzzle_radius_px,
		"glow_width_factor": glow_width_factor,
		"telegraph_width_px": telegraph_width_px,
	}


func _get_non_negative_values() -> Dictionary[String, float]:
	return {
		"teleport_out_sec": teleport_out_sec,
		"teleport_marker_sec": teleport_marker_sec,
		"teleport_in_sec": teleport_in_sec,
		"telegraph_sec": telegraph_sec,
		"fade_out_sec": fade_out_sec,
		"inner_safe_radius_px": inner_safe_radius_px,
		"beam_length_buffer_px": beam_length_buffer_px,
		"rotation_deg_per_sec": rotation_deg_per_sec,
		"rotation_deg_per_sec_max": rotation_deg_per_sec_max,
		"direction_change_min_sec": direction_change_min_sec,
		"direction_change_max_sec": direction_change_max_sec,
		"enrage_damage_taken_multiplier": enrage_damage_taken_multiplier,
		"damage_per_hit": damage_per_hit,
		"hit_cooldown_sec": hit_cooldown_sec,
		"glow_alpha": glow_alpha,
		"pulse_hz": pulse_hz,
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
