class_name WarlockArcaneOrbConfig
extends Resource
## Die Arkankugel des Warlock (PRD Warlock-Mechaniken, Abschnitt 2), sein Standardangriff: eine
## lila-blaue Kugel, die beim Abschuss auf die Figur gerichtet wird und geradeaus fliegt. Jede
## Mechanik hat eine Gruppe, die Optik steht getrennt von Schaden und Flug (Regel 8). Hitbox-Radius
## und sichtbare Größe sind bewusst unabhängige Werte.

@export_group("Ablauf")
## Ist die Arkankugel eingeschaltet? Ausgeschaltet schießt der Warlock sie nicht.
@export var enabled: bool = true
## Ab welcher Boss-Phase sie verfügbar ist (1 = von Anfang an). In der Wut ist sie immer verfügbar.
@export var min_phase: int = 1
## Bis zu welcher Phase sie verfügbar ist (0 = keine Obergrenze). In der Wut immer verfügbar.
@export var max_phase: int = 0
## Zeit zwischen zwei Schüssen in Sekunden. Die Wut verkürzt sie (`enrage_cooldown_multiplier`).
@export var cooldown_s: float = 2.0

@export_group("Flug")
## Fluggeschwindigkeit in Einheiten pro Sekunde.
@export var speed_px_per_sec: float = 380.0
## Nach so vielen Einheiten Flug ist die Kugel weg, auch ohne Treffer.
@export var max_range_px: float = 1600.0
## Hat die Kugel mehr als so viel (Einheiten) außerhalb der Arena erreicht, ist sie weg.
@export var arena_exit_margin_px: float = 30.0
## Vorhalten: 0 = genau auf die Position der Figur beim Abschuss, 1 = volle Vorausberechnung aus
## ihrem Tempo.
@export var lead_factor: float = 0.0
## Anzahl der Kugeln pro Schuss (sie fliegen im Fächer).
@export var count: int = 1
## Winkel zwischen zwei Kugeln des Fächers in Grad.
@export var spread_deg: float = 15.0

@export_group("Schaden")
## Schaden an der Figur bei einem Treffer. Kein Durchschlag: Die Kugel verschwindet dabei.
@export var damage: float = 15.0
## Radius des Trefferkreises. Unabhängig von der sichtbaren Größe (`scale`).
@export var hitbox_radius_px: float = 14.0

@export_group("Optik")
## Das Bild der Kugel: Flug und Einschlag des Feuerballs der Spielfigur, im Shader umgefärbt.
@export var sprite: FireballSpriteConfig
## Nutzt die Kugel das Feuerball-Bild? Aus: ein leuchtender Kreis aus einem Farbverlauf.
@export var use_fireball_sprite: bool = true
## Vergrößerung der Kugel (Bild oder Kreis).
@export var scale: float = 2.0
## Streckung des Kreises (ohne Feuerball-Bild): x entlang der Flugrichtung, y quer dazu. 1 × 1 =
## rund; der Knochenspeer ist ein langer, schmaler Splitter.
@export var body_stretch: Vector2 = Vector2.ONE
## Farbe des Glühens hinter der Kugel (Weiß = die Farben des Verlaufs unverändert). Die Deckkraft
## kommt aus `glow_alpha`.
@export var glow_tint: Color = Color.WHITE
## Farbe im Kern der Kugel.
@export var color_core: Color = Color("bfe3ff")
## Farbe zwischen Kern und Rand.
@export var color_mid: Color = Color("5b7bff")
## Farbe am Rand der Kugel.
@export var color_outer: Color = Color("8a2be2")
## Deckkraft des Glühens hinter der Kugel (0 = aus).
@export var glow_alpha: float = 0.4
## Größe des Glühens im Verhältnis zum Trefferkreis.
@export var glow_radius_factor: float = 3.0
## Wie oft das Glühen pro Sekunde pulsiert.
@export var glow_pulse_hz: float = 3.0
## Wie stark das Glühen pulsiert (0 = gar nicht, 0.3 = 30 % kleiner und größer).
@export var glow_pulse_amount: float = 0.2
## Anzahl der Partikel des Schweifs (0 = kein Schweif).
@export var trail_amount: int = 24
## Wie lange ein Partikel des Schweifs lebt, in Sekunden.
@export var trail_lifetime_s: float = 0.4
## Größe der Schweif-Partikel im Verhältnis zum Trefferkreis.
@export var trail_size_factor: float = 0.6
## Dauer des Einschlags (Ring und Funken) in Millisekunden.
@export var impact_ms: float = 300.0
## Wie weit der Ring des Einschlags wächst, im Verhältnis zum Trefferkreis.
@export var impact_ring_radius_factor: float = 4.0
## Anzahl der Funken beim Einschlag.
@export var impact_particle_amount: int = 16
## Radius des kurzen Blitzes beim Abschuss.
@export var muzzle_flash_radius_px: float = 28.0
## Dauer des Blitzes beim Abschuss in Millisekunden.
@export var muzzle_flash_ms: float = 150.0


## Ist die Kugel in dieser Phase verfügbar? In der Wut gilt jede Phase.
func is_available_in(phase_number: int, is_enraged: bool) -> bool:
	if not enabled:
		return false
	if is_enraged:
		return true
	if phase_number < min_phase:
		return false
	return max_phase == 0 or phase_number <= max_phase


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_flow_problems())
	problems.append_array(_find_flight_problems())
	problems.append_array(_find_optics_problems())
	return problems


func _find_flow_problems() -> Array[String]:
	var problems: Array[String] = []
	if min_phase < 1:
		problems.append("min_phase muss mindestens 1 sein (ist %d)." % min_phase)
	if max_phase < 0 or (max_phase != 0 and max_phase < min_phase):
		problems.append(
			(
				"max_phase muss 0 oder mindestens min_phase sein (ist %d, min %d)."
				% [max_phase, min_phase]
			)
		)
	if not is_finite(cooldown_s) or cooldown_s <= 0.0:
		problems.append("cooldown_s muss endlich und größer als 0 sein (ist %s)." % cooldown_s)
	if not is_finite(damage) or damage < 0.0:
		problems.append("damage muss endlich und mindestens 0 sein (ist %s)." % damage)
	if not is_finite(hitbox_radius_px) or hitbox_radius_px <= 0.0:
		problems.append(
			"hitbox_radius_px muss endlich und größer als 0 sein (ist %s)." % hitbox_radius_px
		)
	return problems


func _find_flight_problems() -> Array[String]:
	var problems: Array[String] = []
	var positive_values: Dictionary[String, float] = {
		"speed_px_per_sec": speed_px_per_sec, "max_range_px": max_range_px
	}
	for value_name in positive_values:
		var value := positive_values[value_name]
		if not is_finite(value) or value <= 0.0:
			problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [value_name, value])
	var non_negative_values: Dictionary[String, float] = {
		"arena_exit_margin_px": arena_exit_margin_px,
		"lead_factor": lead_factor,
		"spread_deg": spread_deg,
	}
	for value_name in non_negative_values:
		var value := non_negative_values[value_name]
		if not is_finite(value) or value < 0.0:
			problems.append("%s muss endlich und mindestens 0 sein (ist %s)." % [value_name, value])
	if count < 1:
		problems.append("count muss mindestens 1 sein (ist %d)." % count)
	return problems


func _find_optics_problems() -> Array[String]:
	var problems: Array[String] = []
	if sprite == null:
		problems.append("sprite fehlt.")
	else:
		for problem in sprite.validate():
			problems.append("sprite: %s" % problem)
	var positive_values: Dictionary[String, float] = {
		"scale": scale,
		"glow_radius_factor": glow_radius_factor,
		"trail_size_factor": trail_size_factor,
		"trail_lifetime_s": trail_lifetime_s,
		"impact_ring_radius_factor": impact_ring_radius_factor,
		"muzzle_flash_radius_px": muzzle_flash_radius_px,
	}
	for value_name in positive_values:
		var value := positive_values[value_name]
		if not is_finite(value) or value <= 0.0:
			problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [value_name, value])
	var non_negative_values: Dictionary[String, float] = {
		"glow_alpha": glow_alpha,
		"glow_pulse_hz": glow_pulse_hz,
		"glow_pulse_amount": glow_pulse_amount,
		"impact_ms": impact_ms,
		"muzzle_flash_ms": muzzle_flash_ms,
	}
	for value_name in non_negative_values:
		var value := non_negative_values[value_name]
		if not is_finite(value) or value < 0.0:
			problems.append("%s muss endlich und mindestens 0 sein (ist %s)." % [value_name, value])
	if not body_stretch.is_finite() or body_stretch.x <= 0.0 or body_stretch.y <= 0.0:
		problems.append(
			(
				"body_stretch muss endlich und in beiden Richtungen größer als 0 sein (ist %s)."
				% body_stretch
			)
		)
	if trail_amount < 0 or impact_particle_amount < 0:
		problems.append("trail_amount und impact_particle_amount müssen mindestens 0 sein.")
	return problems
