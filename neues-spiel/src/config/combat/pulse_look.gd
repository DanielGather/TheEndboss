class_name PulseLook
extends Resource
## Wie der Pulsschlag aussieht (PRD Kettenblitz/Pulsschlag 7), nur Optik, keine Spielwerte: eine
## Druckwelle als Ring, die das Bild dahinter bricht (Shader), Glut fliegt nach außen, ein heller
## Kern an der Figur und eine Brandspur am Boden, die verblasst. Die Stärke der Welle folgt dem
## Schaden: in der Mitte kräftig, am Rand so schwach wie `PulseConfig.edge_damage_percent`. Bei
## einem Krit ein kurzes Licht. Den Schaden zeigt das Bild nur: Der Puls trifft sofort.

@export_group("Farben")
## Farbe der Welle (Leuchten an der Front). Gilt, solange der Pulsschlag Feuer ist; mit einer
## Wechsel-Rune nimmt er die Farben des neuen Elements (`ElementLook`).
@export var wave_color: Color = Color(1.0, 0.3, 0.16, 1.0)
## Farbe des hellen Kerns an der Figur.
@export var core_color: Color = Color(1.0, 0.86, 0.64, 1.0)
## Farbe der Glut, die nach außen fliegt.
@export var ember_color: Color = Color(1.0, 0.56, 0.2, 1.0)
## Farbe der Brandspur am Boden (Alpha = höchste Deckkraft).
@export var scorch_color: Color = Color(0.5, 0.08, 0.03, 0.5)

@export_group("Welle")
## In so vielen Millisekunden läuft die Welle von der Figur bis zum Rand (größer als 0); schnell
## los, dann langsamer.
@export var expand_ms: float = 300.0
## Breite des leuchtenden Rings in Einheiten (größer als 0). Beispiel: 24.
@export var band_width_px: float = 24.0
## Deckkraft des Leuchtens in der Mitte des Kreises, über 0 bis 1 (am Rand schwächer, wie der
## Schaden).
@export var ring_alpha: float = 0.9
## Wie weit die Welle das Bild dahinter verschiebt (Brechung), in Bildpunkten (mindestens 0; 0 =
## keine Brechung, z. B. wenn die Bildrate leidet).
@export var distortion_px: float = 14.0

@export_group("Kern")
## Radius des hellen Kerns an der Figur in Einheiten (größer als 0).
@export var core_radius_px: float = 46.0
## So lange leuchtet der Kern, in Millisekunden (größer als 0). „Blitzen verringern“ dämpft ihn.
@export var core_flash_ms: float = 180.0

@export_group("Glut")
## Glutteilchen je Puls (mindestens 0). Ab `particle_enemy_limit` Gegnern (`ElementConfig`) keine.
@export var ember_count: int = 28
## Lebensdauer eines Glutteilchens in Millisekunden (größer als 0); es fliegt in der Zeit bis etwa
## an den Rand.
@export var ember_lifetime_ms: float = 450.0

@export_group("Brandspur")
## So lange ist die Brandspur am Boden zu sehen, in Millisekunden (größer als 0).
@export var trail_duration_ms: float = 900.0
## Breite der Brandspur in Einheiten (größer als 0).
@export var trail_width_px: float = 10.0
## Glutpunkte in der Brandspur (mindestens 0).
@export var trail_ember_count: int = 18

@export_group("Strudel")
## Mit der Rune Strudel: so viele Glutstriche wirbeln vom Rand zur Mitte und zeigen, dass der Puls
## Gegner einzieht (mindestens 0; 0 = nichts zu sehen).
@export var vortex_streak_count: int = 16
## So lange wirbeln sie nach innen, in Millisekunden (größer als 0).
@export var vortex_duration_ms: float = 420.0
## Um so viele Grad dreht sich ein Strich auf seinem Weg nach innen (Wirbel).
@export var vortex_twist_deg: float = 80.0
## Welchen Anteil des Radius ein Strich nach innen zurücklegt (über 0, höchstens 1).
@export var vortex_travel_share: float = 0.7
## Länge eines Strichs als Anteil seines Wegs (über 0, höchstens 1).
@export var vortex_streak_share: float = 0.18
## Breite eines Strichs in Einheiten (größer als 0).
@export var vortex_width_px: float = 4.0
## Deckkraft der Striche (über 0, höchstens 1).
@export var vortex_alpha: float = 0.85
## Farbe der Striche zwischen Glut (0) und Kern (1), damit sie vor der Welle hell genug sind.
@export var vortex_core_blend: float = 0.5

@export_group("Licht")
## Stärke des kurzen Lichts (`PointLight2D`) bei einem kritischen Puls (mindestens 0; 0 = kein
## Licht). Nur Krits leuchten (Licht nur für Höhepunkte). „Blitzen verringern“ dämpft es.
@export var crit_light_energy: float = 1.2
## Reichweite dieses Lichts als Faktor auf den Radius des Pulses (größer als 0).
@export var light_radius_factor: float = 1.4
## So lange leuchtet das Licht, in Millisekunden (größer als 0).
@export var light_duration_ms: float = 150.0

@export_group("Leistung und Ebene")
## Höchstens so viele Wellen gleichzeitig (mindestens 1); eine weitere fällt weg. Sie kommen aus
## einem Pool und werden wiederverwendet.
@export var max_waves: int = 4
## Tiefe der Brandspur im Dungeon (absolut, wie die Feuerpfützen: über dem Boden, unter den
## Gegnern). Im Boss-Kampf liegt sie in der Ebene des Zaubers.
@export var dungeon_ground_z_index: int = -1
## Tiefe der Welle im Boss-Kampf (relativ): über dem Körper des Bosses (0), unter seinen
## Überlagerungen (Dunkelheit des Archivars ab 90).
@export var arena_z_index: int = 10


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for value_name: String in [
		"expand_ms",
		"band_width_px",
		"core_radius_px",
		"core_flash_ms",
		"ember_lifetime_ms",
		"trail_duration_ms",
		"trail_width_px",
		"light_radius_factor",
		"light_duration_ms",
		"vortex_duration_ms",
		"vortex_width_px",
	]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	for value_name: String in ["distortion_px", "crit_light_energy"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_non_negative_problems(value_name, value))
	if not is_finite(ring_alpha) or ring_alpha <= 0.0 or ring_alpha > 1.0:
		problems.append("ring_alpha muss über 0 und höchstens 1 sein (ist %s)." % ring_alpha)
	for share_name: String in ["vortex_travel_share", "vortex_streak_share", "vortex_alpha"]:
		var share: float = get(share_name)
		if not is_finite(share) or share <= 0.0 or share > 1.0:
			problems.append("%s muss über 0 und höchstens 1 sein (ist %s)." % [share_name, share])
	problems.append_array(
		ConfigChecks.find_range_problems("vortex_core_blend", vortex_core_blend, 0.0, 1.0)
	)
	for count_name: String in ["ember_count", "trail_ember_count", "vortex_streak_count"]:
		var count: int = get(count_name)
		if count < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [count_name, count])
	if max_waves < 1:
		problems.append("max_waves muss mindestens 1 sein (ist %d)." % max_waves)
	return problems
