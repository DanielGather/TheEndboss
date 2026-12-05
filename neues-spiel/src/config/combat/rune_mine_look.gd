class_name RuneMineLook
extends Resource
## Wie die Runenmine aussieht (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5), nur Optik, keine
## Spielwerte: ein leuchtendes Runenzeichen am Boden, das sich blass und vergrößert dreht, bis die
## Mine scharf ist, dann mit einem Aufblitzen einrastet und ruhig glüht. Im Boss-Kampf blinkt es
## vor dem Ende der Zündschnur. Die Explosion: heller Blitz, Feuerring, Glut und ein Bodenriss, der
## langsam verblasst. Zündet eine Kette mehrere Minen zugleich, läuft eine Zündschnur von Mine zu
## Mine. Eine Instanz in `RuneMineConfig.look`.

@export_group("Runenzeichen")
## Radius des Runenzeichens in Einheiten (größer als 0); unabhängig vom Kontaktkreis.
@export var glyph_radius_px: float = 16.0
## Breite der Striche des Zeichens in Einheiten (größer als 0).
@export var stroke_width_px: float = 2.2
## Farbe einer Mine, die noch nicht scharf ist (Alpha = Deckkraft).
@export var unarmed_color: Color = Color(0.85, 0.42, 0.22, 0.5)
## Farbe einer scharfen Mine.
@export var armed_color: Color = Color(1.0, 0.48, 0.2, 1.0)
## Farbe des Glühens unter einer scharfen Mine (Alpha = Deckkraft).
@export var glow_color: Color = Color(1.0, 0.32, 0.1, 0.4)
## Radius des Glühens in Einheiten (ab 0).
@export var glow_radius_px: float = 34.0
## Größe des Zeichens, solange die Mine nicht scharf ist, als Vielfaches (ab 1); beim Einrasten
## schrumpft es auf 1.
@export var unarmed_scale: float = 1.35
## Umdrehungen je Sekunde, solange sie nicht scharf ist (ab 0); scharf steht das Zeichen still.
@export var unarmed_turns_per_s: float = 0.6
## So lange dauert das Einrasten in Millisekunden (größer als 0): ein Aufblitzen, das Zeichen
## federt in seine Größe.
@export var lock_ms: float = 180.0
## Deckkraft des Aufblitzens beim Einrasten (0 bis 1); „Blitzen verringern“ dämpft es.
@export var lock_flash_alpha: float = 0.9
## So oft je Sekunde atmet das Glühen einer scharfen Mine (ab 0).
@export var breathe_per_s: float = 1.2
## Wie stark es atmet, 0 bis 1.
@export var breathe_amount: float = 0.2

@export_group("Warnung im Boss-Kampf")
## So viele Millisekunden vor dem Ende der Zündschnur blinkt die Mine (ab 0; 0 = nie).
@export var warn_ms: float = 700.0
## So oft je Sekunde blinkt sie dann (größer als 0). „Blitzen verringern“ halbiert es.
@export var warn_blinks_per_s: float = 7.0

@export_group("Explosion")
## So lange ist die Explosion zu sehen, in Millisekunden (größer als 0).
@export var explosion_ms: float = 280.0
## Farbe des Blitzes in der Mitte.
@export var flash_color: Color = Color(1.0, 0.92, 0.65, 1.0)
## Deckkraft des Blitzes (0 bis 1); „Blitzen verringern“ dämpft ihn.
@export var flash_alpha: float = 0.9
## Farbe des Feuerrings.
@export var ring_color: Color = Color(1.0, 0.5, 0.18, 0.9)
## Farbe der Fläche hinter dem Ring.
@export var fire_color: Color = Color(1.0, 0.3, 0.08, 0.35)
## So viele Glutteilchen fliegen auseinander (ab 0).
@export var ember_count: int = 14
## Tempo der Glut in Einheiten je Sekunde (größer als 0).
@export var ember_speed_px_per_s: float = 320.0
## Lebensdauer eines Glutteilchens in Millisekunden (größer als 0).
@export var ember_life_ms: float = 380.0
## Farbe der Glut.
@export var ember_color: Color = Color(1.0, 0.66, 0.28, 1.0)

@export_group("Bodenriss")
## So viele Risse laufen von der Mitte nach außen (ab 0; 0 = kein Riss).
@export var crack_count: int = 7
## So viele Knicke hat ein Riss (ab 1).
@export var crack_segments: int = 4
## Länge eines Risses als Anteil des Umkreises (über 0, höchstens 1).
@export var crack_length_share: float = 0.75
## Breite eines Risses in Einheiten (größer als 0).
@export var crack_width_px: float = 3.0
## Farbe eines Risses (dunkel, Alpha = Deckkraft).
@export var crack_color: Color = Color(0.1, 0.03, 0.01, 0.85)
## Farbe der Glut in den Rissen am Anfang (verglimmt zuerst).
@export var crack_glow_color: Color = Color(1.0, 0.42, 0.12, 0.9)
## So lange ist ein Riss zu sehen, in Millisekunden (größer als 0).
@export var crack_ms: float = 1400.0

@export_group("Kettenzündung")
## So lange ist die Zündschnur zwischen zwei Minen einer Kette zu sehen, in Millisekunden (größer
## als 0).
@export var chain_ms: float = 240.0
## Farbe der Zündschnur.
@export var chain_color: Color = Color(1.0, 0.82, 0.4, 1.0)
## Breite der Zündschnur in Einheiten (größer als 0).
@export var chain_width_px: float = 3.0

@export_group("Licht")
## Stärke des kurzen Lichts einer Explosion (ab 0; 0 = kein Licht). „Blitzen verringern“ dämpft es.
@export var light_energy: float = 1.1
## Reichweite dieses Lichts als Faktor auf den Umkreis (größer als 0).
@export var light_radius_factor: float = 1.4

@export_group("Lockrune")
## Farbe der Lockwellen, die vom Rand des Lockkreises zur Mine laufen (Patina wie die Glyphe).
@export var lure_color: Color = Color(0.45, 0.8, 0.65, 0.55)
## So viele Wellen laufen je Sekunde vom Rand zur Mine (größer als 0).
@export var lure_waves_per_s: float = 0.6
## So viele Wellen sind zugleich unterwegs (ab 1).
@export var lure_wave_count: int = 2
## Breite einer Welle in Einheiten (größer als 0).
@export var lure_width_px: float = 2.0

@export_group("Zeitbombe und Pechfalle")
## Abstand des Zündschnur-Rings von der Mitte als Vielfaches des Zeichens (größer als 0).
@export var fuse_ring_scale: float = 1.65
## Breite des Zündschnur-Rings in Einheiten (größer als 0).
@export var fuse_width_px: float = 3.0
## Farbe der Zündschnur gleich nach dem Legen.
@export var fuse_color: Color = Color(1.0, 0.74, 0.28, 0.95)
## Farbe der Zündschnur kurz vor der Explosion.
@export var fuse_end_color: Color = Color(1.0, 0.2, 0.08, 1.0)
## So oft je Sekunde pocht die Bombe gleich nach dem Legen (ab 0).
@export var tick_start_per_s: float = 1.0
## So oft je Sekunde pocht sie kurz vor der Explosion (ab 0).
@export var tick_end_per_s: float = 7.0
## Farbe des Pechs um eine tickende Zeitbombe (Pechfalle; dunkel, Alpha = Deckkraft).
@export var tar_color: Color = Color(0.06, 0.04, 0.03, 0.62)
## Farbe des Pechrands und der Blasen.
@export var tar_edge_color: Color = Color(0.36, 0.24, 0.13, 0.75)
## So weit wellt sich der Pechrand, als Anteil des Umkreises (0 bis 1).
@export var tar_wobble_share: float = 0.06
## So viele Blasen steigen je Pechfläche auf (ab 0).
@export var tar_bubble_count: int = 4

@export_group("Springmine")
## Farbe der Sprungspur einer springenden Mine.
@export var leap_trail_color: Color = Color(1.0, 0.55, 0.2, 0.8)
## So viele Punkte hat die Sprungspur (ab 2).
@export var leap_trail_points: int = 10
## Breite der Sprungspur an der Mine in Einheiten (größer als 0); nach hinten spitz.
@export var leap_trail_width_px: float = 7.0

@export_group("Glyphenkreis")
## Größe des Zeichens einer kleinen Mine des Rings als Vielfaches (größer als 0).
@export var small_glyph_scale: float = 0.62
## Farbe der Linie, die die kleinen Minen eines Rings verbindet (Patina).
@export var glyph_ring_color: Color = Color(0.45, 0.8, 0.65, 0.6)
## Breite dieser Linie in Einheiten (größer als 0).
@export var glyph_ring_width_px: float = 1.6
## Farbe der Fläche im Inneren eines bannenden Rings (Glyphenbann; Alpha = Deckkraft).
@export var ban_color: Color = Color(0.4, 0.85, 0.68, 0.2)
## Farbe des Bannzeichens (Sechsstern) im Ring.
@export var ban_sigil_color: Color = Color(0.72, 1.0, 0.86, 0.8)
## Umdrehungen des Bannzeichens je Sekunde (ab 0).
@export var ban_turns_per_s: float = 0.2

@export_group("Leistung und Ebene")
## Höchstens so viele Explosionen gleichzeitig mit Ring und Glut (ab 1); weitere zeigen nur den
## Riss.
@export var max_blasts: int = 8
## Höchstens so viele Lichter gleichzeitig (ab 0).
@export var max_lights: int = 3
## Höchstens so viele Risse gleichzeitig (ab 0); der älteste weicht.
@export var max_cracks: int = 12
## Tiefe von Zeichen und Rissen im Dungeon (absolut, wie die Feuerpfützen: über dem Boden, unter
## den Gegnern). Die Explosion liegt in der Ebene des Zaubers.
@export var dungeon_ground_z_index: int = -1
## Tiefe der Explosion im Boss-Kampf (relativ): über dem Körper des Bosses.
@export var arena_z_index: int = 10


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for positive_name: String in [
		"glyph_radius_px",
		"stroke_width_px",
		"lock_ms",
		"warn_blinks_per_s",
		"explosion_ms",
		"ember_speed_px_per_s",
		"ember_life_ms",
		"crack_width_px",
		"crack_ms",
		"chain_ms",
		"chain_width_px",
		"light_radius_factor",
		"lure_waves_per_s",
		"lure_width_px",
		"fuse_ring_scale",
		"fuse_width_px",
		"leap_trail_width_px",
		"small_glyph_scale",
		"glyph_ring_width_px",
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(positive_name, get(positive_name))
		)
	for non_negative_name: String in [
		"glow_radius_px",
		"unarmed_turns_per_s",
		"breathe_per_s",
		"warn_ms",
		"light_energy",
		"tick_start_per_s",
		"tick_end_per_s",
		"ban_turns_per_s",
	]:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(non_negative_name, get(non_negative_name))
		)
	for share_name: String in [
		"lock_flash_alpha", "breathe_amount", "flash_alpha", "tar_wobble_share"
	]:
		problems.append_array(
			ConfigChecks.find_range_problems(share_name, get(share_name), 0.0, 1.0)
		)
	if not is_finite(unarmed_scale) or unarmed_scale < 1.0:
		problems.append("unarmed_scale muss mindestens 1 sein (ist %s)." % unarmed_scale)
	if not is_finite(crack_length_share) or crack_length_share <= 0.0 or crack_length_share > 1.0:
		problems.append(
			"crack_length_share muss über 0 und höchstens 1 sein (ist %s)." % crack_length_share
		)
	if crack_segments < 1:
		problems.append("crack_segments muss mindestens 1 sein (ist %d)." % crack_segments)
	if lure_wave_count < 1:
		problems.append("lure_wave_count muss mindestens 1 sein (ist %d)." % lure_wave_count)
	if leap_trail_points < 2:
		problems.append("leap_trail_points muss mindestens 2 sein (ist %d)." % leap_trail_points)
	if tar_bubble_count < 0:
		problems.append("tar_bubble_count darf nicht negativ sein (ist %d)." % tar_bubble_count)
	if max_blasts < 1:
		problems.append("max_blasts muss mindestens 1 sein (ist %d)." % max_blasts)
	for count_name: String in ["ember_count", "crack_count", "max_lights", "max_cracks"]:
		var count: int = get(count_name)
		if count < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [count_name, count])
	return problems
