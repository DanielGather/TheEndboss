class_name FormElementLook
extends Resource
## Wie die Formen in einem anderen Element als Feuer aussehen (PRD Karten, Builds und Entwicklungen
## 11, Optik), nur Optik, keine Spielwerte. Die Ansichten nehmen diese Werte statt der Farben und
## `visuals` ihrer Feuer-Config. Dazu kommt je `style` etwas Eigenes:
## - Blitz: Am Rand von Statikfeld und Gewittersturm knistern gezackte Entladungen, die Front der
##   Donnerwelle ist ein gezackter Blitzring, und statt Meteoren fahren Blitze aus einer
##   Gewitterwolke in den Boden.
## - Frost: Eiszacken drehen sich am Rand von Eismantel und Eissturm, Reif glitzert darin, die
##   Front der Eiswelle ist ein Ring aus Eiszacken, Hagelbrocken fallen statt Meteoren und
##   zerspringen beim Einschlag, im Frostkrater wachsen Kristalle.

## Was die Formen in diesem Element Eigenes zeichnen.
enum Style {
	## Gezackte Entladungen und eine Gewitterwolke.
	LIGHTNING,
	## Eiszacken, Reif, Hagel und Scherben.
	FROST,
}

## Was die Formen in diesem Element Eigenes zeichnen.
@export var style: Style = Style.LIGHTNING

@export_group("Mantel")
## Füllfarbe des Mantels.
@export var cloak_color: Color = Color("6fb6ff")
## Deckkraft der Füllung, über 0 bis 1. Beispiel: 0.08.
@export var cloak_alpha: float = 0.08
## Ring, kreisende Funken und nach innen ziehende Teilchen des Mantels.
@export var cloak_visuals: FirestormVisuals = FirestormVisuals.new()
## Farbe der Explosion eines Toten (Wandlung der Leichen).
@export var cloak_explosion_color: Color = Color(0.6, 0.85, 1.0, 0.9)
## Leuchten der aufgeladenen Gegner (Wandlung des Aufheizens).
@export var cloak_heat_color: Color = Color(0.45, 0.75, 1.0, 0.85)
## So viele Entladungen knistern gleichzeitig am Rand des Mantels, mindestens 0. Beispiel: 5.
@export var cloak_arc_count: int = 5

@export_group("Welle")
## Farbe von Band und Front der Welle.
@export var wave_color: Color = Color("4aa8ff")
## Hellste Farbe der Funken an der Front.
@export var wave_particle_color: Color = Color("d8f0ff")
## Farbe des Rücklaufs (Wandlung des Nachhalls).
@export var wave_echo_color: Color = Color("9fe0ff")
## Farbe des Druckrings (Wandlung des Stoßes).
@export var wave_shock_color: Color = Color(0.85, 0.95, 1.0, 0.85)
## Farbe der Wellen, die ein Einschlag des Bebens schickt (statt magmarot).
@export var wave_quake_tint: Color = Color("7a6bff")
## So viele radiale Entladungen laufen mit der Front, mindestens 0. Beispiel: 6.
@export var wave_arc_count: int = 6

@export_group("Schauer")
## Warnkreis, Einschlag, Funken und Brandfleck der Einschläge.
@export var shower_visuals: MeteorShowerVisuals = MeteorShowerVisuals.new()
## Farbe des Warnkreises.
@export var shower_warning_color: Color = Color("8fd0ff")
## Farbe des Einschlags.
@export var shower_active_color: Color = Color("3f7dff")
## Farbe der Gewitterwolke über einem Einschlag.
@export var cloud_color: Color = Color(0.16, 0.18, 0.3, 0.75)
## Größe der Wolke im Verhältnis zum Radius des Einschlags, größer als 0. Beispiel: 1.1.
@export var cloud_radius_ratio: float = 1.1
## So viele weiche Ballen bilden die Wolke, mindestens 1. Beispiel: 5.
@export var cloud_puff_count: int = 5
## Füllfarbe des Spannungsfelds (Wandlung des Kraters).
@export var field_fill_color: Color = Color(0.3, 0.55, 1.0, 0.35)
## Randfarbe des Spannungsfelds.
@export var field_edge_color: Color = Color(0.7, 0.9, 1.0, 0.8)
## So viele Entladungen knistern gleichzeitig in einem Spannungsfeld und in einer Wolke kurz vor
## dem Einschlag, mindestens 0. Beispiel: 3.
@export var field_arc_count: int = 3

@export_group("Sturm")
## Ring, kreisende Funken und nach innen ziehende Teilchen des Sturms.
@export var storm_visuals: FirestormVisuals = FirestormVisuals.new()
## Farbe des Lichtkreises am Höhepunkt des Pulses.
@export var storm_flash_color: Color = Color(0.75, 0.9, 1.0)
## So viele Entladungen knistern gleichzeitig am Rand des Sturms, mindestens 0. Beispiel: 8.
@export var storm_arc_count: int = 8

@export_group("Blitze")
## Farbe des Halos der Entladungen.
@export var arc_halo_color: Color = Color(0.35, 0.65, 1.0, 0.55)
## Farbe des Kerns der Entladungen.
@export var arc_core_color: Color = Color(0.92, 0.97, 1.0, 1.0)
## Breite des Halos in Pixeln, größer als 0. Beispiel: 6.
@export var arc_halo_width_px: float = 6.0
## Breite des Kerns in Pixeln, größer als 0. Beispiel: 2.
@export var arc_core_width_px: float = 2.0
## Abstand der Knicke einer Entladung in Pixeln, größer als 0. Beispiel: 18.
@export var arc_jag_spacing_px: float = 18.0
## Wie weit ein Knick seitlich ausschlägt (Pixel), mindestens 0. Beispiel: 9.
@export var arc_jag_amplitude_px: float = 9.0
## So viele Millisekunden bleibt eine Entladung, bevor sie neu springt, größer als 0. Mit
## „Blitzen verringern“ länger. Beispiel: 90.
@export var arc_reroll_ms: float = 90.0
## Bogen einer Entladung am Rand in Grad (von Randpunkt zu Randpunkt), größer als 0. Beispiel: 50.
@export var rim_arc_span_deg: float = 50.0
## Breite des Blitzes, der aus der Wolke einschlägt, als Vielfaches der Entladung, größer als 0.
## Beispiel: 1.8.
@export var strike_width_scale: float = 1.8
## Breite des gezackten Rings an der Front der Welle als Vielfaches der Entladung, größer als 0.
## Beispiel: 1.5.
@export var front_width_scale: float = 1.5
@export_group("Eis")
## Kalter Schein um jede Eiszacke und jeden Hagelbrocken.
@export var crystal_halo_color: Color = Color(0.55, 0.8, 1.0, 0.45)
## Füllung der Eiszacken und Brocken.
@export var crystal_core_color: Color = Color(0.85, 0.95, 1.0, 0.9)
## Glanzkante, Spitze und Reif.
@export var crystal_glint_color: Color = Color(1.0, 1.0, 1.0, 1.0)
## Wie viel breiter der Schein als die Zacke ist, mindestens 1. Beispiel: 1.8.
@export var crystal_halo_scale: float = 1.8
## Länge einer langen Eiszacke in Pixeln, größer als 0. Beispiel: 16.
@export var crystal_length_px: float = 16.0
## Breite einer Eiszacke am Fuß in Pixeln, größer als 0. Beispiel: 7.
@export var crystal_width_px: float = 7.0
## Abstand der Zacken an der Front der Eiswelle in Pixeln, größer als 0. Beispiel: 26.
@export var crystal_spacing_px: float = 26.0
## So schnell drehen sich die Zacken am Rand (Grad je Sekunde). Beispiel: 12.
@export var crystal_spin_deg_per_s: float = 12.0
## So viele Zacken am Rand des Eismantels, mindestens 0. Beispiel: 14.
@export var cloak_crystal_count: int = 14
## So viele Zacken am Rand des Eissturms, mindestens 0. Beispiel: 20.
@export var storm_crystal_count: int = 20
## So viele Kristalle wachsen in einem Frostkrater, mindestens 0. Beispiel: 6.
@export var field_crystal_count: int = 6
## So viele Reif-Sterne glitzern in Mantel, Sturm und Krater, mindestens 0. Beispiel: 10.
@export var sparkle_count: int = 10
## Größe eines Reif-Sterns in Pixeln, größer als 0. Beispiel: 4.
@export var sparkle_size_px: float = 4.0
## So oft blitzt ein Reif-Stern je Sekunde auf, größer als 0. Beispiel: 1.2.
@export var sparkle_hz: float = 1.2
## So viele Scherben springen bei einem Einschlag weg, mindestens 1. Beispiel: 8.
@export var shatter_shard_count: int = 8
## Größe eines Hagelbrockens im Verhältnis zum Radius des Einschlags, größer als 0. Beispiel: 0.3.
@export var hail_chunk_ratio: float = 0.3
## So schnell dreht sich ein fallender Hagelbrocken (Grad je Sekunde). Beispiel: 240.
@export var hail_spin_deg_per_s: float = 240.0

@export_group("Blitzen verringern")
## So viel seltener springen die Zacken mit „Blitzen verringern“, mindestens 1. Beispiel: 3.
@export var reduced_reroll_factor: float = 3.0
## Deckkraft der Entladungen mit „Blitzen verringern“, über 0 bis 1. Beispiel: 0.5.
@export var reduced_alpha_factor: float = 0.5


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if cloak_visuals == null or storm_visuals == null or shower_visuals == null:
		problems.append("cloak_visuals, storm_visuals und shower_visuals müssen gesetzt sein.")
	if cloak_alpha <= 0.0 or cloak_alpha > 1.0:
		problems.append("cloak_alpha muss über 0 und höchstens 1 sein.")
	for count: int in [
		cloak_arc_count,
		wave_arc_count,
		field_arc_count,
		storm_arc_count,
		cloak_crystal_count,
		storm_crystal_count,
		field_crystal_count,
		sparkle_count,
	]:
		if count < 0:
			problems.append("Die Zahl der Entladungen und Zacken darf nicht negativ sein.")
	if shatter_shard_count < 1:
		problems.append("shatter_shard_count muss mindestens 1 sein.")
	if crystal_halo_scale < 1.0:
		problems.append("crystal_halo_scale muss mindestens 1 sein.")
	var positives: Dictionary[String, float] = {
		"cloud_radius_ratio": cloud_radius_ratio,
		"arc_halo_width_px": arc_halo_width_px,
		"arc_core_width_px": arc_core_width_px,
		"arc_jag_spacing_px": arc_jag_spacing_px,
		"arc_reroll_ms": arc_reroll_ms,
		"rim_arc_span_deg": rim_arc_span_deg,
		"strike_width_scale": strike_width_scale,
		"front_width_scale": front_width_scale,
		"crystal_length_px": crystal_length_px,
		"crystal_width_px": crystal_width_px,
		"crystal_spacing_px": crystal_spacing_px,
		"sparkle_size_px": sparkle_size_px,
		"sparkle_hz": sparkle_hz,
		"hail_chunk_ratio": hail_chunk_ratio,
	}
	for field_name in positives:
		if positives[field_name] <= 0.0:
			problems.append("%s muss größer als 0 sein." % field_name)
	if cloud_puff_count < 1:
		problems.append("cloud_puff_count muss mindestens 1 sein.")
	if reduced_reroll_factor < 1.0:
		problems.append("reduced_reroll_factor muss mindestens 1 sein.")
	if reduced_alpha_factor <= 0.0 or reduced_alpha_factor > 1.0:
		problems.append("reduced_alpha_factor muss über 0 und höchstens 1 sein.")
	if arc_jag_amplitude_px < 0.0:
		problems.append("arc_jag_amplitude_px darf nicht negativ sein.")
	return problems
