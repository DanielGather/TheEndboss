class_name FrostLanceLook
extends Resource
## Wie die Frostlanze aussieht (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5), nur Optik, keine
## Spielwerte: ein langer Eiskristall, in dem ein Lichtband von hinten zur Spitze wandert und der
## das Bild dahinter leicht bricht (Shader), mit einer Nebelschleppe hinter sich. Trifft sie einen
## eingefrorenen Gegner (im Boss-Kampf den spröden Boss), zerspringt das Eis als Scherbenwolke
## bis an den Rand des Zersplitterns; der Effekt dehnt dabei kurz seine eigene Zeit (Zeitlupe des
## Bildes, nicht des Spiels). Eine Instanz in `FrostLanceConfig.look`.

@export_group("Kristall")
## Länge des Kristalls in Einheiten (größer als 0); unabhängig vom Trefferkreis.
@export var crystal_length_px: float = 46.0
## Breite des Kristalls an der dicksten Stelle in Einheiten (größer als 0).
@export var crystal_width_px: float = 11.0
## Farbe der Kanten (Facetten außen).
@export var edge_color: Color = Color(0.5, 0.78, 1.0, 0.95)
## Farbe des Kerns (Mitte des Kristalls).
@export var core_color: Color = Color(0.9, 0.97, 1.0, 1.0)
## Farbe des Lichtbands, das durch den Kristall wandert.
@export var glint_color: Color = Color(1.0, 1.0, 1.0, 1.0)
## So oft je Sekunde läuft das Lichtband von hinten zur Spitze (ab 0; 0 = steht).
@export var glint_per_s: float = 1.6
## Wie weit der Kristall das Bild dahinter verschiebt, in Bildpunkten (ab 0; 0 = keine Brechung).
@export var refraction_px: float = 3.0
## Radius des weichen Glühens um den Kristall in Einheiten (ab 0).
@export var glow_radius_px: float = 26.0
## Farbe des Glühens (Alpha = Deckkraft).
@export var glow_color: Color = Color(0.55, 0.82, 1.0, 0.45)

@export_group("Nebelschleppe")
## So viele Nebelflecken zieht die Lanze hinter sich her (ab 0; 0 = keine Schleppe).
@export var mist_point_count: int = 9
## Abstand zweier Nebelflecken in Einheiten Flugstrecke (größer als 0).
@export var mist_spacing_px: float = 11.0
## Radius eines Nebelflecks an der Lanze in Einheiten (größer als 0); nach hinten kleiner.
@export var mist_radius_px: float = 11.0
## Farbe des Nebels an der Lanze (Alpha = Deckkraft; nach hinten durchsichtiger).
@export var mist_color: Color = Color(0.78, 0.92, 1.0, 0.35)

@export_group("Zersplittern")
## So viele Scherben fliegen beim Zersplittern auseinander (ab 1).
@export var shard_count: int = 14
## Länge einer Scherbe in Einheiten (größer als 0).
@export var shard_length_px: float = 15.0
## Farbe der Scherben.
@export var shard_color: Color = Color(0.85, 0.96, 1.0, 1.0)
## So lange dauert das Zersplittern in der Zeit des Effekts, in Millisekunden (größer als 0); die
## Scherben erreichen dabei den Rand des Zersplitterns.
@export var shatter_duration_ms: float = 420.0
## Nach so vielen Millisekunden beginnt die Zeitlupe des Effekts (ab 0).
@export var slow_start_ms: float = 50.0
## So lange dauert die Zeitlupe in echter Zeit, in Millisekunden (ab 0; 0 = keine).
@export var slow_duration_ms: float = 220.0
## Tempo des Effekts in der Zeitlupe (über 0, höchstens 1; 0,25 = viermal langsamer).
@export var slow_factor: float = 0.25
## Farbe des Frostrings, der sich bis zum Rand ausbreitet (Alpha = Deckkraft).
@export var ring_color: Color = Color(0.6, 0.86, 1.0, 0.7)
## Radius des hellen Aufblitzens als Anteil des Umkreises (ab 0).
@export var flash_radius_share: float = 0.45
## Deckkraft des Aufblitzens (0 bis 1); „Blitzen verringern“ dämpft es.
@export var flash_alpha: float = 0.85
## Stärke des kurzen Lichts beim Zersplittern (ab 0; 0 = kein Licht); „Blitzen verringern“ dämpft
## es.
@export var light_energy: float = 1.0
## So lange leuchtet das Licht, in Millisekunden (größer als 0).
@export var light_ms: float = 160.0

@export_group("Eisspeer-Fächer")
## So weit fliegen die äußeren Lanzen eines Fächers höchstens neben der Bahn, in Einheiten (ab 0;
## kleiner als der Radius der Gegner, damit Bild und Treffer zusammenpassen).
@export var fan_arc_px: float = 14.0
## Der Bogen ist höchstens so breit wie dieser Anteil der Strecke zum Ziel (ab 0): Nahe Ziele
## bekommen einen flachen Bogen.
@export var fan_arc_reach_share: float = 0.12
## Kennt der Wurf sein Ziel nicht (z. B. Spiegelschuss), laufen die Bögen nach so vielen Einheiten
## zusammen (größer als 0).
@export var fan_default_reach_px: float = 220.0

@export_group("Eiswand und Eisring")
## Farbe der Kanten einer Eiswand (Alpha = Deckkraft).
@export var wall_edge_color: Color = Color(0.45, 0.74, 1.0, 0.9)
## Farbe des Inneren einer Eiswand (klarer als die Kanten).
@export var wall_core_color: Color = Color(0.82, 0.94, 1.0, 0.62)
## Farbe des Lichts, das über die Wand wandert.
@export var wall_glint_color: Color = Color(1.0, 1.0, 1.0, 0.8)
## So oft je Sekunde wandert das Licht über die Wand (ab 0).
@export var wall_glint_per_s: float = 0.45
## So weit stehen die Zacken der Wand über ihre Breite hinaus, in Einheiten (ab 0).
@export var wall_spike_px: float = 9.0
## So lange wächst eine Wand aus dem Boden, in Millisekunden (größer als 0).
@export var wall_grow_ms: float = 140.0
## So lange vor dem Schmelzen wird sie durchsichtig, in Millisekunden (größer als 0).
@export var wall_fade_ms: float = 500.0
## Farbe des Frostscheins um Wand und Ring (Alpha = Deckkraft).
@export var wall_glow_color: Color = Color(0.5, 0.8, 1.0, 0.32)
## So viele Eiszacken bilden einen Eisring (ab 3).
@export var ring_spike_count: int = 18
## Länge einer Eiszacke des Rings in Einheiten (größer als 0).
@export var ring_spike_length_px: float = 26.0
## Breite einer Eiszacke des Rings in Einheiten (größer als 0).
@export var ring_spike_width_px: float = 10.0
## Farbe des Reifs am Boden im Ring (Alpha = Deckkraft).
@export var ring_floor_color: Color = Color(0.6, 0.85, 1.0, 0.12)
## So viele Eisbrocken fliegen, wenn eine Wand oder ein Ring zerspringt (ab 0).
@export var break_shard_count: int = 18
## Tempo der Eisbrocken in Einheiten je Sekunde (größer als 0).
@export var break_shard_speed_px_per_s: float = 240.0
## Lebensdauer eines Eisbrockens in Millisekunden (größer als 0).
@export var break_life_ms: float = 520.0

@export_group("Frostkern")
## So lange läuft die Kältewelle des Frostkerns bis an ihren Rand, in Millisekunden (größer als 0).
@export var core_flash_ms: float = 420.0
## Breite des Rings der Kältewelle in Einheiten (größer als 0).
@export var core_ring_width_px: float = 6.0
## Farbe des Rings der Kältewelle (Alpha = Deckkraft).
@export var core_ring_color: Color = Color(0.7, 0.9, 1.0, 0.85)
## Farbe des Kältenebels in der Welle (Alpha = Deckkraft); „Blitzen verringern“ dämpft ihn.
@export var core_fill_color: Color = Color(0.55, 0.82, 1.0, 0.35)
## So viele Schneeflocken fliegen mit der Welle nach außen (ab 0).
@export var core_flake_count: int = 22
## Farbe der Schneeflocken.
@export var core_flake_color: Color = Color(0.92, 0.98, 1.0, 1.0)

@export_group("Frostsaat")
## Größe eines Eiskristalls der Frostsaat in Einheiten (größer als 0); unabhängig vom Umkreis, in
## dem er einfriert.
@export var seed_size_px: float = 11.0
## So oft je Sekunde pulsiert sein Schein (ab 0).
@export var seed_pulse_per_s: float = 1.2
## Farbe seines Scheins (Alpha = Deckkraft).
@export var seed_glow_color: Color = Color(0.55, 0.85, 1.0, 0.5)

@export_group("Reifbahn")
## Breite des Reifs am Boden hinter einer Lanze mit Reifbahn, in Einheiten (größer als 0).
@export var rime_width_px: float = 22.0
## Farbe des Reifs (Alpha = Deckkraft).
@export var rime_color: Color = Color(0.62, 0.86, 1.0, 0.16)
## Farbe der Reifkristalle auf der Spur (Alpha = Deckkraft).
@export var rime_crystal_color: Color = Color(0.88, 0.97, 1.0, 0.55)
## Abstand zweier Reifkristalle auf der Spur in Einheiten (größer als 0).
@export var rime_crystal_spacing_px: float = 14.0
## Länge eines Reifkristalls in Einheiten (größer als 0).
@export var rime_crystal_length_px: float = 6.0
## So lange vergeht die Spur, nachdem die Lanze endet, in Millisekunden (größer als 0).
@export var rime_fade_ms: float = 900.0
## Höchstens so viele Spuren gleichzeitig (ab 0); eine weitere verdrängt die älteste.
@export var max_rime_trails: int = 16

@export_group("Leistung und Ebene")
## Tiefe von Eiswand, Eisring, Kristallen, Kältewelle und Reifspur im Dungeon (absolut): unter den
## Gegnern, wie die Feuerpfützen, damit Festgehaltene sichtbar bleiben.
@export var dungeon_ground_z_index: int = -1
## Höchstens so viele Zersplittern gleichzeitig (ab 1); ein weiteres fällt weg.
@export var max_shatters: int = 6
## Tiefe des Zersplitterns im Boss-Kampf (relativ): über dem Körper des Bosses.
@export var arena_z_index: int = 10


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for positive_name: String in [
		"crystal_length_px",
		"crystal_width_px",
		"mist_spacing_px",
		"mist_radius_px",
		"shard_length_px",
		"shatter_duration_ms",
		"light_ms",
		"fan_default_reach_px",
		"wall_grow_ms",
		"wall_fade_ms",
		"ring_spike_length_px",
		"ring_spike_width_px",
		"break_shard_speed_px_per_s",
		"break_life_ms",
		"core_flash_ms",
		"core_ring_width_px",
		"seed_size_px",
		"rime_width_px",
		"rime_crystal_spacing_px",
		"rime_crystal_length_px",
		"rime_fade_ms",
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(positive_name, get(positive_name))
		)
	for non_negative_name: String in [
		"glint_per_s",
		"refraction_px",
		"glow_radius_px",
		"slow_start_ms",
		"slow_duration_ms",
		"flash_radius_share",
		"light_energy",
		"fan_arc_px",
		"fan_arc_reach_share",
		"wall_glint_per_s",
		"wall_spike_px",
		"seed_pulse_per_s",
	]:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(non_negative_name, get(non_negative_name))
		)
	problems.append_array(ConfigChecks.find_range_problems("flash_alpha", flash_alpha, 0.0, 1.0))
	if not is_finite(slow_factor) or slow_factor <= 0.0 or slow_factor > 1.0:
		problems.append("slow_factor muss über 0 und höchstens 1 sein (ist %s)." % slow_factor)
	if mist_point_count < 0:
		problems.append("mist_point_count darf nicht negativ sein (ist %d)." % mist_point_count)
	if shard_count < 1:
		problems.append("shard_count muss mindestens 1 sein (ist %d)." % shard_count)
	for count_name: String in ["break_shard_count", "core_flake_count", "max_rime_trails"]:
		var count: int = get(count_name)
		if count < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [count_name, count])
	if ring_spike_count < 3:
		problems.append("ring_spike_count muss mindestens 3 sein (ist %d)." % ring_spike_count)
	if max_shatters < 1:
		problems.append("max_shatters muss mindestens 1 sein (ist %d)." % max_shatters)
	return problems
