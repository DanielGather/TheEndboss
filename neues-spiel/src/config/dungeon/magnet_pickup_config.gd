class_name MagnetPickupConfig
extends Resource
## Der Magnet im Dungeon (PRD_Magnet_Pickup, ohne Vorbild in TheIdle): Er erscheint in festem Takt
## an einer zufälligen Stelle mit Abstand zur Figur. Hebt sie ihn auf, ziehen alle EXP-Orbs und
## Item-Drops im Feld zu ihr und werden beim Erreichen wie sonst gutgeschrieben. Steht als
## Sub-Resource in der `DungeonConfig` (Feld `magnet`). Ob der Spawnpunkt mit `edge_margin_px` in
## die Welt passt, prüft die `DungeonConfig`, denn nur sie kennt die Größe der Welt.

## Schaltet den Magnet ein oder aus; aus = es erscheint nie einer. Beispiel: an.
@export var enabled: bool = true

@export_group("Erscheinen")
## Der erste Magnet erscheint nach so vielen Sekunden Laufzeit (mindestens 0). Beispiel: 60.
@export var first_spawn_s: float = 60.0
## Danach erscheint alle so viele Sekunden ein Magnet (größer als 0). Beispiel: 60.
@export var interval_s: float = 60.0
## Höchstens so viele Magnete liegen gleichzeitig im Feld (mindestens 1). Liegen schon so viele,
## fällt der fällige Magnet aus, er wird nicht nachgeholt. Beispiel: 1.
@export var max_on_field: int = 1
## Abstand des Spawnpunkts zum Rand der Welt in Einheiten (mindestens 0). Beispiel: 150.
@export var edge_margin_px: float = 150.0
## Mindestabstand des Spawnpunkts zur Figur in Einheiten (mindestens 0): Man soll ein Stück
## hinlaufen müssen. Beispiel: 400.
@export var min_distance_from_player_px: float = 400.0
## Höchstabstand des Spawnpunkts zur Figur in Einheiten (0 = egal, sonst größer als der
## Mindestabstand). Verhindert, dass der Magnet immer in der fernsten Ecke liegt. Beispiel: 1100.
@export var max_distance_from_player_px: float = 1100.0
## Nach so vielen Sekunden verschwindet ein Magnet, den die Figur nicht aufgehoben hat (mindestens
## 0, 0 = bleibt liegen). Zieht er schon zur Figur, verschwindet er nicht mehr. Beispiel: 0.
@export var lifetime_s: float = 0.0

@export_group("Aufheben")
## Steht die Figur so nah an seiner Ruheposition, zieht der Magnet zu ihr wie ein Item, in Einheiten
## (größer als 0). Aufsammel-Boni der Upgrades vergrößern den Radius mit. Aufgehoben ist er erst,
## wenn er die Figur erreicht. Beispiel: 40.
@export var pickup_radius_px: float = 40.0

@export_group("Wirkung")
## Der Magnet zieht die EXP-Orbs im Feld an. Beispiel: an.
@export var pulls_exp_orbs: bool = true
## Der Magnet zieht die Item-Drops im Feld an (Erz, Barren, Glutkohle …). Beispiel: an.
@export var pulls_item_drops: bool = true
## Der Magnet sammelt auch die Truhen im Feld ein (PRD_Beute_Fortschrittskette 8.1a). Beispiel: aus
## (Truhen holt man selbst).
@export var pulls_chests: bool = false
## So viele Sekunden nach dem Aufheben ziehen auch Orbs und Drops, die neu erscheinen, zur Figur,
## sobald sie gelandet sind (mindestens 0, 0 = nur, was beim Aufheben im Feld liegt). Beispiel: 0.
@export var pull_duration_s: float = 0.0
## Faktor auf Beschleunigung und Höchsttempo des Zugs, damit auch weit entfernte Beute schnell
## ankommt (größer als 0, 1 = normales Tempo). Beispiel: 2,5.
@export var pull_speed_factor: float = 2.5

@export_group("Bewegung")
## Pop-Sprung beim Erscheinen, Schweben in Ruhe, Zug zur Figur und Schrumpfen auf den letzten
## Pixeln (Pflicht).
@export var motion: LootMotionConfig

@export_group("Bild")
## Das Bild des Magneten (Pflicht), gezeichnet mit dem Pixel-Filter der Welt. Beispiel:
## `res://assets/items/magnet_24x24.png` (24 × 24 px).
@export var texture: Texture2D
## Vergrößerung des Bildes (größer als 0); 1 = Originalgröße. Beispiel: 1,5 (wie Items, 36 px).
@export var sprite_scale: float = 1.5
## Farbe des Leuchtkreises unter dem Magnet; er hellt additiv auf und liegt unter den Gegnern.
## Beispiel: #ff4d4d.
@export var glow_color: Color = Color("ff4d4d")
## Radius des Leuchtkreises in Einheiten (größer als 0). Beispiel: 26.
@export var glow_radius_px: float = 26.0
## Dauer eines Pulses des Leuchtkreises in Millisekunden (größer als 0). Beispiel: 900.
@export var glow_pulse_period_ms: float = 900.0
## Stärke des Leuchtkreises am schwächsten Punkt des Pulses, 0 bis 1 (1 = pulsiert nicht). Beispiel:
## 0,4.
@export_range(0.0, 1.0, 0.01) var glow_pulse_min_strength: float = 0.4

@export_group("Rückmeldung")
## Farbe des Rings, der sich beim Aufheben von der Figur aus über den Bildschirm ausbreitet; die
## Deckkraft sinkt dabei auf 0. Beispiel: Rot mit Deckkraft 0,6.
@export var pulse_ring_color: Color = Color(1.0, 0.35, 0.35, 0.6)
## Wie lange der Ring wächst und verblasst, in Millisekunden (größer als 0). Beispiel: 450.
@export var pulse_ring_duration_ms: float = 450.0
## Radius des Rings am Ende in Einheiten (größer als 0). Beispiel: 1800.
@export var pulse_ring_max_radius_px: float = 1800.0
## Linienbreite des Rings in Einheiten (größer als 0). Beispiel: 8.
@export var pulse_ring_width_px: float = 8.0
## Text über der Figur beim Aufheben (nicht leer). Beispiel: „Magnet!“.
@export var collect_text: String = "Magnet!"


## Gibt es einen Höchstabstand des Spawnpunkts zur Figur? (0 = egal)
func has_max_distance() -> bool:
	return max_distance_from_player_px > 0.0


## Verschwindet ein liegender Magnet nach einer Zeit? (0 = bleibt liegen)
func has_lifetime() -> bool:
	return lifetime_s > 0.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for property_name: String in [
		"first_spawn_s",
		"edge_margin_px",
		"min_distance_from_player_px",
		"max_distance_from_player_px",
		"lifetime_s",
		"pull_duration_s",
	]:
		var property_value: float = get(property_name)
		problems.append_array(
			ConfigChecks.find_non_negative_problems(property_name, property_value)
		)
	for property_name: String in [
		"interval_s",
		"pickup_radius_px",
		"pull_speed_factor",
		"sprite_scale",
		"glow_radius_px",
		"glow_pulse_period_ms",
		"pulse_ring_duration_ms",
		"pulse_ring_max_radius_px",
		"pulse_ring_width_px",
	]:
		var property_value: float = get(property_name)
		problems.append_array(ConfigChecks.find_positive_problems(property_name, property_value))
	problems.append_array(
		ConfigChecks.find_range_problems(
			"glow_pulse_min_strength", glow_pulse_min_strength, 0.0, 1.0
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems("collect_text", collect_text, PackedStringArray())
	)
	if texture == null:
		problems.append("texture fehlt.")
	if max_on_field < 1:
		problems.append("max_on_field muss mindestens 1 sein (ist %d)." % max_on_field)
	if has_max_distance() and min_distance_from_player_px >= max_distance_from_player_px:
		var distances := [min_distance_from_player_px, max_distance_from_player_px]
		problems.append(
			"min_distance_from_player_px (%s) muss unter dem Höchstabstand (%s) liegen." % distances
		)
	if motion == null:
		problems.append("motion fehlt.")
	else:
		for motion_problem in motion.validate():
			problems.append("motion: %s" % motion_problem)
	return problems
