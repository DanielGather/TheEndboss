class_name ChainLightningLook
extends Resource
## Wie der Kettenblitz aussieht (PRD Kettenblitz/Pulsschlag 7), nur Optik, keine Spielwerte: ein
## gezackter Blitz je Glied der Kette (`Line2D` mit Shader, Kern und Halo getrennt), dessen Zacken
## in den ersten `jitter_ms` jedes Bild neu gewürfelt werden; die Glieder erscheinen nacheinander
## (`link_delay_ms`), damit das Auge der Kette folgt. Am Einschlag Funken und ein Nachleuchten am
## Boden, bei einem Krit ein kurzes Licht. Ein erneuter Einschlag im selben Ziel (Boss-Kampf) kommt
## als Blitz von oben. Den Schaden zeigt das Bild nur: Alle Treffer eines Wurfs kommen sofort an.

@export_group("Farben")
## Farbe des Halos um den Blitz (additiv gezeichnet). Gilt, solange der Kettenblitz Blitz ist; mit
## einer Wechsel-Rune nimmt er die Farben des neuen Elements (`ElementLook`).
@export var halo_color: Color = Color(1.0, 0.82, 0.3, 1.0)
## Farbe des hellen Kerns in der Mitte des Blitzes (additiv).
@export var core_color: Color = Color(1.0, 0.98, 0.88, 1.0)

@export_group("Blitz")
## Breite des Blitzes samt Halo in Einheiten (größer als 0). Beispiel: 22.
@export var halo_width_px: float = 22.0
## Anteil des Kerns an der Breite, über 0 bis 1. Beispiel: 0,3.
@export var core_width_share: float = 0.3
## Abstand der Knicke entlang des Blitzes in Einheiten (größer als 0). Beispiel: 18.
@export var jag_spacing_px: float = 18.0
## Wie weit ein Knick höchstens seitlich ausschlägt, in Einheiten (mindestens 0). Beispiel: 10.
@export var jag_amplitude_px: float = 10.0
## So lange werden die Zacken jedes Bild neu gewürfelt, in Millisekunden (mindestens 0). Danach
## steht die Form, bis das Glied verblasst. Mit „Blitzen verringern“ höchstens
## `reduced_flicker_max_per_s` Mal je Sekunde (`ElementConfig`).
@export var jitter_ms: float = 80.0
## Versatz zwischen zwei Gliedern der Kette in Millisekunden (mindestens 0). Beispiel: 30.
@export var link_delay_ms: float = 30.0
## So lange ist ein Glied zu sehen, in Millisekunden (größer als 0); es verblasst zum Ende hin.
@export var link_duration_ms: float = 200.0
## Wie stark der Blitz flackert (Anteil der Helligkeit, 0 bis 1). „Blitzen verringern“ dämpft es mit
## `reduced_flash_factor`.
@export var flicker_amount: float = 0.35
## So oft je Sekunde wechselt das Flackern (mindestens 0). „Blitzen verringern“ deckelt es auf
## `reduced_flicker_max_per_s`.
@export var flicker_per_s: float = 24.0

@export_group("Einschlag")
## Funken je Einschlag (mindestens 0).
@export var spark_count: int = 7
## Wie weit ein Funke fliegt, in Einheiten (größer als 0). Beispiel: 18.
@export var spark_length_px: float = 18.0
## So lange sind die Funken zu sehen, in Millisekunden (größer als 0).
@export var spark_duration_ms: float = 220.0
## Radius des Nachleuchtens am Boden in Einheiten (größer als 0). Beispiel: 30.
@export var afterglow_radius_px: float = 30.0
## So lange glimmt der Boden nach, in Millisekunden (größer als 0).
@export var afterglow_duration_ms: float = 650.0
## Deckkraft des Nachleuchtens am Anfang, über 0 bis 1.
@export var afterglow_alpha: float = 0.55

@export_group("Erneuter Einschlag")
## Höhe, aus der ein erneuter Einschlag im selben Ziel (Boss-Kampf, kein neues Sprungziel) von oben
## kommt, in Einheiten (größer als 0). Beispiel: 150.
@export var strike_height_px: float = 150.0

@export_group("Licht")
## Stärke des kurzen Lichts (`PointLight2D`) bei einem kritischen Einschlag (mindestens 0; 0 = kein
## Licht). Nur Krits leuchten (Licht nur für Höhepunkte). „Blitzen verringern“ dämpft es.
@export var crit_light_energy: float = 1.3
## Reichweite dieses Lichts in Einheiten (größer als 0).
@export var light_radius_px: float = 200.0
## So lange leuchtet das Licht, in Millisekunden (größer als 0).
@export var light_duration_ms: float = 130.0

@export_group("Kugelblitz")
## So lange wächst und verblasst die Blitzkugel des Runenworts Kugelblitz am Ende eines Zweigs, in
## Millisekunden (größer als 0).
@export var ball_blast_ms: float = 340.0
## Breite ihres Rings in Einheiten (größer als 0).
@export var ball_ring_width_px: float = 3.0
## So viele Blitzarme zucken von der Mitte zum Ring (mindestens 0).
@export var ball_arm_count: int = 7
## Höchstens so viele Kugeln gleichzeitig (mindestens 1); weitere fallen weg.
@export var max_ball_blasts: int = 12

@export_group("Leistung und Ebene")
## Höchstens so viele Blitze gleichzeitig (mindestens 1); ein weiterer fällt weg. Sie kommen aus
## einem Pool und werden wiederverwendet.
@export var max_bolts: int = 12
## Tiefe des Nachleuchtens im Dungeon (absolut, wie die Feuerpfützen: über dem Boden, unter den
## Gegnern). Im Boss-Kampf liegt es in der Ebene des Zaubers.
@export var dungeon_ground_z_index: int = -1
## Tiefe des Blitzes im Boss-Kampf (relativ): über dem Körper des Bosses (0), unter seinen
## Überlagerungen (Dunkelheit des Archivars ab 90).
@export var arena_z_index: int = 10


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for value_name: String in [
		"halo_width_px",
		"jag_spacing_px",
		"link_duration_ms",
		"spark_length_px",
		"spark_duration_ms",
		"afterglow_radius_px",
		"afterglow_duration_ms",
		"strike_height_px",
		"light_radius_px",
		"light_duration_ms",
		"ball_blast_ms",
		"ball_ring_width_px",
	]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	for value_name: String in [
		"jag_amplitude_px", "jitter_ms", "link_delay_ms", "flicker_per_s", "crit_light_energy"
	]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_non_negative_problems(value_name, value))
	problems.append_array(
		ConfigChecks.find_range_problems("flicker_amount", flicker_amount, 0.0, 1.0)
	)
	for share_name: String in ["core_width_share", "afterglow_alpha"]:
		var share: float = get(share_name)
		if not is_finite(share) or share <= 0.0 or share > 1.0:
			problems.append("%s muss über 0 und höchstens 1 sein (ist %s)." % [share_name, share])
	if spark_count < 0:
		problems.append("spark_count darf nicht negativ sein (ist %d)." % spark_count)
	if ball_arm_count < 0 or max_ball_blasts < 1:
		problems.append("ball_arm_count darf nicht negativ, max_ball_blasts nicht unter 1 sein.")
	if max_bolts < 1:
		problems.append("max_bolts muss mindestens 1 sein (ist %d)." % max_bolts)
	return problems
