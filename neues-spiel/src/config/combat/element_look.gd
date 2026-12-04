class_name ElementLook
extends Resource
## Wie ein Element im Kampf aussieht (PRD Elemente und Zustände 6.5), nur Optik, keine Spielwerte.
## Je Element eine (`ElementDef.look`). Etappe 7: der Zustand am Körper von Gegner und Boss (Shader
## `condition_look.gdshader`): Feuer lässt Flammen am Umriss aufsteigen und die Ränder glühen, Frost
## lässt Reif von den Rändern über den Körper kriechen und schließt ihn eingefroren in einen
## Eispanzer (am Boss: Eis mit Rissen, wenn er spröde ist), Blitz lässt Entladungen ruckartig über
## den Körper springen. Die Formen und Bewegungen unterscheiden sich, nicht nur die Farben.
## Etappe 7a: Geschoss (eigener Kern, Schweif und eine Form um den Kern), Einschlag (Reifring,
## Blitzverästelung, Helligkeit des Lichtblitzes) und Höhepunkt (Feuer: Flammenzunge beim
## Lauffeuer, Frost: Zerspringen des Eisblocks, Blitz: Blitzeinschlag beim Krit auf geschockt).

## Die Form um den Kern des Geschosses.
enum Detail {
	## Keine (Feuer: der Feuerball wie heute).
	NONE,
	## Kristallsplitter, die um den Kern kreisen (Frost).
	CRYSTALS,
	## Zuckende Entladungen, die vom Kern abspringen (Blitz).
	ARCS,
}

@export_group("Zustand am Körper")
## Grundfarbe des Zustands: Flammen (Brand), Reif und Eis (Frost), Entladung (Schock).
@export var condition_color: Color = Color.WHITE
## Hellste Farbe: Flammenkern, Eiskanten und Glanz, Blitzkern.
@export var condition_highlight_color: Color = Color.WHITE
## Deckkraft der Optik über dem Körper, über 0 bis 1. Beispiel: 0.85.
@export var condition_opacity: float = 0.85
## Größe des Musters in Welt-Einheiten (Flammenzungen, Eiskristalle, Blitzäste), größer als 0.
## Beispiel: 6.
@export var pattern_size: float = 6.0
## Tempo der Bewegung je Sekunde (Flackern und Aufsteigen, Glitzern, Zucken), mindestens 0.
## Beispiel: 1.5.
@export var motion_speed: float = 1.0
## Breite des Rands um den Körper in Welt-Einheiten (Flammensaum, Eispanzer, Entladungssaum),
## mindestens 0. Beispiel: 1.5.
@export var rim_width: float = 1.5

@export_group("Am Boss")
## Am Boss ist alles größer: Faktor auf `pattern_size` und `rim_width` (mindestens 1). Beispiel:
## 2.5.
@export var boss_pattern_factor: float = 2.0

@export_group("Geschoss")
## Kern, Glühen, Schweif und Einschlag-Funken des Geschosses in diesem Element; leer = der Feuerball
## wie heute (bei anderen Elementen in der Akzentfarbe getönt).
@export var projectile: FireballEffectLookConfig = null
## Die Form um den Kern: keine, Kristallsplitter (Frost) oder zuckende Entladungen (Blitz).
@export var projectile_detail: Detail = Detail.NONE
## Wie viele Splitter bzw. Entladungen gleichzeitig (mindestens 0). Beispiel: 5.
@export var projectile_detail_count: int = 0
## Länge eines Splitters bzw. einer Entladung in Einheiten (größer als 0). Beispiel: 14.
@export var projectile_detail_length: float = 12.0
## Linienbreite der Splitter bzw. Entladungen in Einheiten (größer als 0). Beispiel: 2.
@export var projectile_detail_width: float = 2.0
## Tempo: Umdrehungen der Splitter je Sekunde bzw. neue Entladungen je Sekunde (mindestens 0).
@export var projectile_detail_speed: float = 1.0
## Farbe der Splitter bzw. Entladungen (additiv gezeichnet).
@export var projectile_detail_color: Color = Color.WHITE

@export_group("Einschlag")
## Größter Radius des Rings am Boden in Einheiten (Frost: Reifring); 0 = kein Ring.
@export var impact_ring_radius: float = 0.0
## Breite des Rings in Einheiten (größer als 0). Beispiel: 3.
@export var impact_ring_width: float = 3.0
## Äste der Verästelung beim Einschlag (Blitz), mindestens 0; 0 = keine.
@export var impact_fork_count: int = 0
## Länge eines Asts in Einheiten (größer als 0). Beispiel: 40.
@export var impact_fork_length: float = 40.0
## Helligkeit des Lichtblitzes beim Einschlag als Faktor auf den des Feuerballs (mindestens 0; Blitz
## heller als 1). „Blitzen verringern“ dämpft ihn.
@export var impact_flash_factor: float = 1.0

@export_group("Höhepunkt")
## So viele Sekunden dauert der Höhepunkt (Flammenzunge, Zerspringen, Blitzeinschlag), größer als 0.
@export var highlight_duration_s: float = 0.5
## Größe in Einheiten: Bogenhöhe der Flammenzunge, Flugweite der Scherben, Höhe des Blitzes über
## dem Ziel (größer als 0).
@export var highlight_size: float = 40.0
## Wie viele Teile: Flammenglieder, Scherben oder Äste des Blitzes (mindestens 1).
@export var highlight_piece_count: int = 8
## Partikel je Höhepunkt (Glut, Eisstaub, Funken), mindestens 0; fallen bei großer Horde weg.
@export var highlight_particle_count: int = 16
## Stärke des Lichts, das die Umgebung kurz aufhellt (`PointLight2D`), mindestens 0; 0 = kein
## Licht. „Blitzen verringern“ dämpft es.
@export var highlight_light_energy: float = 0.0
## Reichweite dieses Lichts in Einheiten (größer als 0). Beispiel: 180.
@export var highlight_light_radius: float = 160.0
## So viele Sekunden leuchtet das Licht auf, dann ist es aus (größer als 0; kurzes Aufleuchten).
## Beispiel: 0,15.
@export var highlight_light_duration_s: float = 0.15
## In so vielen Sekunden wächst der Eisblock um einen einfrierenden Gegner zu (nur Frost),
## mindestens 0; 0 = sofort ganz.
@export var freeze_grow_s: float = 0.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(condition_opacity) or condition_opacity <= 0.0 or condition_opacity > 1.0:
		problems.append(
			"condition_opacity muss über 0 und höchstens 1 sein (ist %s)." % condition_opacity
		)
	problems.append_array(ConfigChecks.find_positive_problems("pattern_size", pattern_size))
	if not is_finite(motion_speed) or motion_speed < 0.0:
		problems.append("motion_speed muss mindestens 0 sein (ist %s)." % motion_speed)
	if not is_finite(rim_width) or rim_width < 0.0:
		problems.append("rim_width muss mindestens 0 sein (ist %s)." % rim_width)
	if not is_finite(boss_pattern_factor) or boss_pattern_factor < 1.0:
		problems.append(
			"boss_pattern_factor muss mindestens 1 sein (ist %s)." % boss_pattern_factor
		)
	if projectile != null:
		for projectile_problem in projectile.validate():
			problems.append("projectile: %s" % projectile_problem)
	for count_name: String in ["projectile_detail_count", "impact_fork_count"]:
		var count: int = get(count_name)
		if count < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [count_name, count])
	if highlight_piece_count < 1:
		problems.append(
			"highlight_piece_count muss mindestens 1 sein (ist %d)." % highlight_piece_count
		)
	if highlight_particle_count < 0:
		problems.append(
			"highlight_particle_count darf nicht negativ sein (ist %d)." % highlight_particle_count
		)
	for value_name: String in [
		"projectile_detail_length",
		"projectile_detail_width",
		"impact_ring_width",
		"impact_fork_length",
		"highlight_duration_s",
		"highlight_size",
		"highlight_light_radius",
		"highlight_light_duration_s",
	]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	for value_name: String in [
		"projectile_detail_speed",
		"impact_ring_radius",
		"impact_flash_factor",
		"highlight_light_energy",
		"freeze_grow_s",
	]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_non_negative_problems(value_name, value))
	return problems
