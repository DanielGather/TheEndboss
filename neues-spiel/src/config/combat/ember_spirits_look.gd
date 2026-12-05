class_name EmberSpiritsLook
extends Resource
## Wie die Glutgeister aussehen (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5), nur Optik,
## keine Spielwerte: kleine Flammengestalten mit Gesicht und Schweif, die um die Figur schweben.
## Kurz vor dem Angriffstakt nehmen sie Anlauf (ziehen sich zurück und glühen auf), dann stürzen
## sie sich auf ihr Ziel und kehren zurück. Ein erlöschender Geist stiebt als Funken nach oben
## auseinander, ein neuer bildet sich aus Funken, die zusammenfliegen. Die Explosion der Rune
## Opferglut ist ein Glutring mit Funken und kurzem Licht. Eine Instanz in
## `EmberSpiritsConfig.look`.

@export_group("Schweben")
## Abstand der schwebenden Geister von der Mitte der Figur in Einheiten (größer als 0).
@export var orbit_radius_px: float = 46.0
## Umläufe der Geister um die Figur je Sekunde (ab 0).
@export var orbit_turns_per_s: float = 0.35
## So weit wippen sie auf und ab, in Einheiten (ab 0).
@export var bob_px: float = 4.0
## So oft je Sekunde wippen sie (ab 0).
@export var bob_per_s: float = 1.6

@export_group("Gestalt")
## Radius des Körpers in Einheiten (größer als 0); unabhängig von jedem Trefferkreis.
@export var body_radius_px: float = 8.0
## Höhe der Flammenspitze über dem Körper als Vielfaches seines Radius (ab 0).
@export var flame_height_share: float = 1.4
## Farbe des Körpers.
@export var body_color: Color = Color(1.0, 0.52, 0.18, 0.95)
## Farbe des hellen Inneren.
@export var core_color: Color = Color(1.0, 0.9, 0.62, 1.0)
## Farbe der Augen (dunkel gegen die Glut).
@export var eye_color: Color = Color(0.28, 0.06, 0.02, 0.95)
## Radius eines Auges in Einheiten (ab 0; 0 = ohne Gesicht).
@export var eye_radius_px: float = 1.5
## Abstand der Augen voneinander in Einheiten (ab 0).
@export var eye_spacing_px: float = 4.2
## Radius des weichen Glühens um den Geist in Einheiten (ab 0).
@export var glow_radius_px: float = 24.0
## Farbe des Glühens (Alpha = Deckkraft).
@export var glow_color: Color = Color(1.0, 0.45, 0.12, 0.45)
## Wie stark die Flamme flackert, 0 bis 1. „Blitzen verringern“ dämpft es.
@export var flicker_amount: float = 0.15
## So oft je Sekunde flackert sie (ab 0).
@export var flicker_per_s: float = 9.0

@export_group("Schweif")
## So viele Punkte hat der Schweif (ab 2).
@export var tail_point_count: int = 8
## Breite des Schweifs am Geist in Einheiten (größer als 0); nach hinten spitz.
@export var tail_width_px: float = 8.0
## Farbe des Schweifs am Geist (nach hinten durchsichtig).
@export var tail_color: Color = Color(1.0, 0.42, 0.12, 0.7)

@export_group("Anlauf und Sturz")
## So viele Millisekunden vor dem Angriffstakt nimmt ein Geist Anlauf (ab 0; 0 = ohne).
@export var windup_ms: float = 160.0
## So weit zieht er sich beim Anlauf zur Figur zurück, in Einheiten (ab 0).
@export var windup_pull_px: float = 14.0
## In so vielen Millisekunden stürzt er sich auf sein Ziel (größer als 0).
@export var dash_ms: float = 90.0
## In so vielen Millisekunden kehrt er zurück (größer als 0).
@export var return_ms: float = 240.0

@export_group("Erlöschen und Neubildung")
## So viele Funken stieben beim Erlöschen nach oben (ab 0).
@export var fade_spark_count: int = 12
## So viele Funken fliegen bei der Neubildung zusammen (ab 0).
@export var reform_spark_count: int = 10
## So weit von seinem Platz beginnen sie, in Einheiten (ab 0).
@export var reform_spread_px: float = 42.0
## In so vielen Millisekunden bildet sich die Gestalt aus den Funken (größer als 0).
@export var reform_ms: float = 380.0
## Tempo der Funken beim Erlöschen in Einheiten je Sekunde (größer als 0).
@export var spark_speed_px_per_s: float = 120.0
## Lebensdauer eines Funkens in Millisekunden (größer als 0).
@export var spark_life_ms: float = 520.0
## Breite eines Funkens in Einheiten (größer als 0).
@export var spark_width_px: float = 2.0
## Farbe der Funken.
@export var spark_color: Color = Color(1.0, 0.7, 0.3, 1.0)

@export_group("Opferglut")
## Radius des Glutrings der Explosion in Einheiten (größer als 0); nur Bild, der Umkreis des
## Schadens steht in der Rune.
@export var burst_radius_px: float = 90.0
## So lange ist die Explosion zu sehen, in Millisekunden (größer als 0).
@export var burst_ms: float = 320.0
## Farbe des Glutrings.
@export var burst_color: Color = Color(1.0, 0.36, 0.16, 0.85)
## So viele Funken sprühen aus der Explosion (ab 0).
@export var burst_spark_count: int = 16
## Stärke des kurzen Lichts der Explosion (ab 0; 0 = kein Licht). „Blitzen verringern“ dämpft es.
@export var burst_light_energy: float = 1.0

@export_group("Koloss")
## Größe des Koloss als Vielfaches eines Geists (ab 1); unabhängig vom Umkreis seines Stoßes.
@export var colossus_body_scale: float = 2.6
## So lange ist der Stampfring eines Stoßes zu sehen, in Millisekunden (größer als 0).
@export var stomp_ms: float = 420.0
## Farbe des Stampfrings (Alpha = Deckkraft).
@export var stomp_color: Color = Color(1.0, 0.66, 0.3, 0.85)
## Farbe der Glut am Boden innerhalb des Rings (Alpha = Deckkraft).
@export var stomp_ground_color: Color = Color(0.9, 0.35, 0.1, 0.3)
## So viele Stoßlinien laufen vom Ring nach außen (ab 0).
@export var stomp_streak_count: int = 10
## Höchstens so viele Stampfringe gleichzeitig (ab 1).
@export var max_stomps: int = 6

@export_group("Geisterschwarm")
## Größe eines Geists des Schwarms als Vielfaches eines Geists (größer als 0).
@export var swarm_body_scale: float = 0.72
## Farbe der Geister des Schwarms (Nebelviolett wie die Glyphe des Baums).
@export var swarm_body_color: Color = Color(0.74, 0.52, 0.98, 0.92)
## Farbe ihres hellen Inneren.
@export var swarm_core_color: Color = Color(1.0, 0.86, 0.78, 1.0)
## Farbe ihres Glühens (Alpha = Deckkraft).
@export var swarm_glow_color: Color = Color(0.62, 0.4, 0.98, 0.42)

@export_group("Irrlichter")
## Radius einer Glutkugel in Einheiten (größer als 0); unabhängig von ihrem Trefferkreis.
@export var orb_radius_px: float = 4.5
## Länge ihrer Leuchtspur in Einheiten (ab 0).
@export var orb_tail_px: float = 28.0
## Farbe des Kerns der Kugel.
@export var orb_core_color: Color = Color(1.0, 0.95, 0.78, 1.0)
## Farbe ihres Scheins und ihrer Spur (Alpha = Deckkraft).
@export var orb_glow_color: Color = Color(1.0, 0.55, 0.2, 0.6)
## Radius eines Irrlichts der Lichterbrut in Einheiten (größer als 0).
@export var wisp_radius_px: float = 5.5
## Farbe eines Irrlichts der Lichterbrut (Nebelviolett mit Glut).
@export var wisp_color: Color = Color(0.78, 0.6, 1.0, 0.92)
## So oft je Sekunde pulsiert ein Irrlicht (ab 0).
@export var wisp_pulse_per_s: float = 1.8
## So weit schwebt es dabei auf und ab, in Einheiten (ab 0).
@export var wisp_bob_px: float = 3.0

@export_group("Leistung und Ebene")
## Höchstens so viele Funken gleichzeitig (ab 0).
@export var max_sparks: int = 160
## Höchstens so viele Lichter der Explosionen gleichzeitig (ab 0).
@export var max_lights: int = 2
## Tiefe der Geister im Boss-Kampf (relativ): über dem Körper des Bosses.
@export var arena_z_index: int = 10


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for positive_name: String in [
		"orbit_radius_px",
		"body_radius_px",
		"tail_width_px",
		"dash_ms",
		"return_ms",
		"reform_ms",
		"spark_speed_px_per_s",
		"spark_life_ms",
		"spark_width_px",
		"burst_radius_px",
		"burst_ms",
		"stomp_ms",
		"swarm_body_scale",
		"orb_radius_px",
		"wisp_radius_px",
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(positive_name, get(positive_name))
		)
	for non_negative_name: String in [
		"orbit_turns_per_s",
		"bob_px",
		"bob_per_s",
		"flame_height_share",
		"eye_radius_px",
		"eye_spacing_px",
		"glow_radius_px",
		"flicker_per_s",
		"windup_ms",
		"windup_pull_px",
		"reform_spread_px",
		"burst_light_energy",
		"orb_tail_px",
		"wisp_pulse_per_s",
		"wisp_bob_px",
	]:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(non_negative_name, get(non_negative_name))
		)
	problems.append_array(
		ConfigChecks.find_range_problems("flicker_amount", flicker_amount, 0.0, 1.0)
	)
	if not is_finite(colossus_body_scale) or colossus_body_scale < 1.0:
		problems.append(
			"colossus_body_scale muss mindestens 1 sein (ist %s)." % colossus_body_scale
		)
	if max_stomps < 1:
		problems.append("max_stomps muss mindestens 1 sein (ist %d)." % max_stomps)
	if tail_point_count < 2:
		problems.append("tail_point_count muss mindestens 2 sein (ist %d)." % tail_point_count)
	for count_name: String in [
		"fade_spark_count",
		"reform_spark_count",
		"burst_spark_count",
		"max_sparks",
		"max_lights",
		"stomp_streak_count",
	]:
		var count: int = get(count_name)
		if count < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [count_name, count])
	return problems
