class_name EmberBeamLook
extends Resource
## Wie der Glutstrahl aussieht (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5), nur Optik, keine
## Spielwerte: ein Strahl mit fließender Glut (Shader), der mit dem Aufheizen von Orange zu Weiß
## wird und dicker flimmert, darum Hitzeflimmern (das Bild dahinter wabert), Funkenregen am
## Trefferpunkt und Lichter entlang des Strahls. Nebenstrahlen der Rune Streulicht sind dünner.
## Eine Instanz in `EmberBeamConfig.look`.

@export_group("Strahl")
## Breite des hellen Kerns ohne Aufheizen in Einheiten (größer als 0); unabhängig von der
## Ziel-Linie im Boss-Kampf (`aim_width_px`).
@export var core_width_px: float = 7.0
## Breite des Glühens um den Kern ohne Aufheizen in Einheiten (größer als 0).
@export var glow_width_px: float = 22.0
## So viel breiter werden Kern und Glühen bei voller Hitze, als Anteil (ab 0; 1 = doppelt so breit).
@export var heat_widen_share: float = 1.0
## Farbe des Strahls ohne Aufheizen (Alpha = Deckkraft).
@export var cold_color: Color = Color(1.0, 0.5, 0.12, 0.95)
## Farbe des Strahls bei voller Hitze (dazwischen gemischt).
@export var hot_color: Color = Color(1.0, 0.97, 0.86, 1.0)
## Farbe des Glühens ohne Aufheizen.
@export var glow_cold_color: Color = Color(1.0, 0.32, 0.06, 0.55)
## Farbe des Glühens bei voller Hitze.
@export var glow_hot_color: Color = Color(1.0, 0.82, 0.5, 0.6)
## So schnell fließt die Glut vom Stab zum Ziel, in Wellen je Sekunde (ab 0).
@export var flow_per_s: float = 3.0
## Länge einer Welle der fließenden Glut in Einheiten (größer als 0).
@export var flow_wavelength_px: float = 46.0
## Wie stark der Strahl flimmert, 0 bis 1; bei voller Hitze doppelt so stark (höchstens 1).
## „Blitzen verringern“ dämpft es.
@export var flicker_amount: float = 0.18
## So oft je Sekunde flimmert er (ab 0).
@export var flicker_per_s: float = 16.0
## Faktor auf die Breiten eines Nebenstrahls der Rune Streulicht (über 0, höchstens 1).
@export var split_width_share: float = 0.5

@export_group("Hitzeflimmern")
## Breite des Flimmerns um den Strahl in Einheiten (größer als 0).
@export var haze_width_px: float = 44.0
## Wie weit es das Bild dahinter verschiebt, in Bildpunkten bei voller Hitze (ab 0; 0 = aus, z. B.
## wenn die Bildrate leidet).
@export var haze_distortion_px: float = 2.5

@export_group("Funken")
## So viele Funken sprühen je Sekunde am Trefferpunkt des Hauptstrahls bei voller Hitze (ab 0;
## kalt die Hälfte).
@export var sparks_per_s: float = 46.0
## Tempo der Funken in Einheiten je Sekunde (größer als 0).
@export var spark_speed_px_per_s: float = 230.0
## Lebensdauer eines Funkens in Millisekunden (größer als 0).
@export var spark_life_ms: float = 320.0
## Breite eines Funkens in Einheiten (größer als 0).
@export var spark_width_px: float = 2.2
## Farbe der Funken.
@export var spark_color: Color = Color(1.0, 0.78, 0.4, 1.0)
## Höchstens so viele Funken gleichzeitig (ab 0); ab `particle_enemy_limit` Gegnern (Dungeon)
## keine neuen.
@export var max_sparks: int = 60

@export_group("Licht")
## So viele Lichter (`PointLight2D`) liegen gleichmäßig auf dem Hauptstrahl (ab 0; 0 = kein Licht).
@export var light_count: int = 3
## Reichweite eines Lichts in Einheiten (größer als 0).
@export var light_radius_px: float = 95.0
## Stärke eines Lichts bei voller Hitze (ab 0; kalt die Hälfte). „Blitzen verringern“ dämpft es.
@export var light_energy: float = 0.7

@export_group("Prisma")
## Größe des Kristalls, der am Ziel kreist und die Nebenstrahlen des Prismas bricht, in Einheiten
## (größer als 0).
@export var prism_size_px: float = 18.0
## So viele Umdrehungen je Sekunde macht er (ab 0).
@export var prism_spin_per_s: float = 0.6
## Farbe seiner Fläche (Alpha = Deckkraft).
@export var prism_color: Color = Color(1.0, 0.97, 0.9, 0.45)
## Farbe seines Scheins (Alpha = Deckkraft); „Blitzen verringern“ dämpft ihn.
@export var prism_glow_color: Color = Color(1.0, 0.85, 0.6, 0.5)

@export_group("Schweißbrenner")
## Farbe der Stichflamme an der Düse und in der Mitte des Kegels (heiß, blauweiß).
@export var torch_core_color: Color = Color(0.78, 0.9, 1.0, 1.0)
## Farbe der Flamme am Rand des Kegels (Alpha = Deckkraft).
@export var torch_edge_color: Color = Color(1.0, 0.42, 0.08, 0.8)
## So schnell zieht die Flamme nach außen, in Wellen je Sekunde (ab 0).
@export var torch_flow_per_s: float = 2.4
## Deckkraft des Kegels (0 bis 1); mit der Hitze heller.
@export var torch_alpha: float = 0.75
## So viele Punkte hat der Bogen am Ende des Kegels (ab 2; reine Zeichen-Auflösung).
@export var torch_arc_points: int = 12

@export_group("Leuchtfeuer")
## So heiß sieht ein kreisender Strahl aus (0 bis 1; er kennt keine Hitze).
@export var beacon_heat: float = 0.6
## So weit reicht die Leuchtspur hinter jedem Strahl, in Grad (ab 0; 0 = keine).
@export var beacon_trail_deg: float = 42.0
## Farbe der Leuchtspur direkt am Strahl (nach hinten durchsichtig).
@export var beacon_trail_color: Color = Color(1.0, 0.62, 0.22, 0.5)
## Farbe des Kreises, den die Spitzen ziehen (Alpha = Deckkraft; 0 = keiner).
@export var beacon_ring_color: Color = Color(1.0, 0.55, 0.2, 0.16)
## Breite dieses Kreises in Einheiten (größer als 0).
@export var beacon_ring_width_px: float = 2.0
## So viele Punkte hat der Bogen einer Leuchtspur (ab 2; reine Zeichen-Auflösung).
@export var beacon_trail_points: int = 10

@export_group("Ebene")
## Tiefe des Strahls im Boss-Kampf (relativ): über dem Körper des Bosses.
@export var arena_z_index: int = 10


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for positive_name: String in [
		"core_width_px",
		"glow_width_px",
		"flow_wavelength_px",
		"haze_width_px",
		"spark_speed_px_per_s",
		"spark_life_ms",
		"spark_width_px",
		"light_radius_px",
		"prism_size_px",
		"beacon_ring_width_px",
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(positive_name, get(positive_name))
		)
	for non_negative_name: String in [
		"heat_widen_share",
		"flow_per_s",
		"flicker_per_s",
		"haze_distortion_px",
		"sparks_per_s",
		"light_energy",
		"prism_spin_per_s",
		"torch_flow_per_s",
		"beacon_trail_deg",
	]:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(non_negative_name, get(non_negative_name))
		)
	problems.append_array(
		ConfigChecks.find_range_problems("flicker_amount", flicker_amount, 0.0, 1.0)
	)
	if not is_finite(split_width_share) or split_width_share <= 0.0 or split_width_share > 1.0:
		problems.append(
			"split_width_share muss über 0 und höchstens 1 sein (ist %s)." % split_width_share
		)
	problems.append_array(ConfigChecks.find_range_problems("torch_alpha", torch_alpha, 0.0, 1.0))
	problems.append_array(ConfigChecks.find_range_problems("beacon_heat", beacon_heat, 0.0, 1.0))
	for points_name: String in ["torch_arc_points", "beacon_trail_points"]:
		var points: int = get(points_name)
		if points < 2:
			problems.append("%s muss mindestens 2 sein (ist %d)." % [points_name, points])
	for count_name: String in ["max_sparks", "light_count"]:
		var count: int = get(count_name)
		if count < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [count_name, count])
	return problems
