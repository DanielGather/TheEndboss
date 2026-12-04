class_name BarrierLook
extends Resource
## Wie die Barriere aussieht (PRD Barriere, Schwarzglut und Verderben 4.3): der schimmernde Balken
## über der Lebensleiste (über der Figur und im HUD des Dungeons), die leuchtende Hülle um die
## Figur, die Welle beim Treffer, die Scherben beim Brechen und das Aufbauen von unten beim
## Wiederaufladen. Die Farbe ist die Akzentfarbe der `BarrierConfig` (eine Quelle).

@export_group("Balken")
## Höhe des Barriere-Balkens über der Figur als Anteil der Höhe der Lebensleiste (er sitzt über ihr
## und ist so breit wie sie; Dungeon und Boss-Kampf haben verschieden hohe Leisten).
@export var strip_height_share: float = 0.85
## Abstand zwischen Barriere-Balken und Lebensleiste (Arena-Einheiten).
@export var strip_gap: float = 2.0
## Länge der Rauten-Spitze am rechten Ende der Füllung (Arena-Einheiten); die eigene Form, damit
## die Barriere nicht nur an der Farbe erkennbar ist.
@export var strip_tip_length: float = 5.0
## Hintergrund des Barriere-Balkens (Alpha = Deckkraft).
@export var strip_background_color: Color = Color(0.0, 0.05, 0.08, 0.55)
## Deckkraft der Füllung (0 bis 1), mal der Akzentfarbe.
@export var strip_fill_alpha: float = 0.9
## Schriftgröße von Symbol und Zahl im Balken über der Figur (Arena-Einheiten). Die Zahl steht nur
## dort, wo auch die Lebensleiste ihre Zahl zeigt (`HealthBarConfig.shows_value`, Boss-Kampf); im
## Dungeon steht sie im HUD.
@export var strip_font_size_px: int = 13
## Farbe von Symbol und Zahl (mit dunklem Rand, lesbar auf Füllung und Hintergrund).
@export var strip_text_color: Color = Color(1.0, 1.0, 1.0, 1.0)
## Farbe des Rands um Symbol und Zahl.
@export var strip_text_outline_color: Color = Color(0.0, 0.0, 0.0, 1.0)
## Dicke des Rands um Symbol und Zahl (Arena-Einheiten).
@export var strip_text_outline_px: int = 3
## Schräge der Füllung im HUD des Dungeons (StyleBox-Skew, waagerecht, mal der Balkenhöhe): die
## schräge Kante dort, mit eckigen Ecken.
@export var hud_fill_skew: float = 1.0

@export_group("Schimmer")
## So viele Sekunden braucht das bewegte Licht einmal über den Balken. Mit „Animationen reduzieren“
## steht es still (kein Schimmer).
@export var shimmer_cycle_s: float = 2.4
## Breite des Lichts als Anteil der Balkenbreite (0 bis 1).
@export var shimmer_band_share: float = 0.22
## Wie stark das Licht die Füllung aufhellt (0 = gar nicht).
@export var shimmer_strength: float = 0.6

@export_group("Hülle")
## Radius der Hülle um die Körpermitte der Figur (Arena-Einheiten). Reine Optik, unabhängig von
## der Hitbox.
@export var shell_radius: float = 44.0
## Dicke der Linie der Hülle bei voller Barriere (Arena-Einheiten); bei wenig Barriere dünner.
@export var shell_width: float = 2.5
## Dicke der Linie der Hülle bei fast leerer Barriere (Arena-Einheiten).
@export var shell_min_width: float = 1.0
## Deckkraft der Hülle bei voller Barriere (0 bis 1).
@export var shell_alpha: float = 0.8
## Deckkraft der Hülle bei fast leerer Barriere (0 bis 1); dazwischen folgt sie dem Füllstand.
@export var shell_min_alpha: float = 0.2
## Breite des weichen Scheins außen um die Linie (Arena-Einheiten).
@export var shell_glow_width: float = 7.0
## Deckkraft des Scheins bei voller Barriere (0 bis 1).
@export var shell_glow_alpha: float = 0.18
## Deckkraft der hellen Kante, an der sich die Hülle beim Wiederaufladen von unten aufbaut.
@export var rebuild_edge_alpha: float = 0.6
## Punkte des Kreises der Hülle (mehr = runder, teurer).
@export var shell_point_count: int = 48

@export_group("Welle")
## So lange (Millisekunden) läuft die Welle nach einem Treffer, den die Barriere abfängt.
@export var wave_duration_ms: float = 300.0
## So weit (Arena-Einheiten) läuft die Welle über die Hülle hinaus.
@export var wave_spread: float = 14.0
## Deckkraft der Welle am Anfang (0 bis 1).
@export var wave_alpha: float = 0.85
## Dicke der Welle am Anfang als Vielfaches von `shell_width`; sie wird bis zum Ende um
## `shell_width` dünner.
@export var wave_start_width_factor: float = 1.5

@export_group("Brechen")
## So viele Scherben fliegen, wenn die Barriere bricht.
@export var shard_count: int = 12
## So lange (Millisekunden) fliegen und verblassen die Scherben.
@export var shard_duration_ms: float = 550.0
## Geschwindigkeit der Scherben nach außen (Arena-Einheiten je Sekunde).
@export var shard_speed: float = 110.0
## Länge einer Scherbe (Arena-Einheiten).
@export var shard_size: float = 13.0
## Breite einer Scherbe als Anteil ihrer Länge (Raute; 0 bis 1).
@export var shard_width_share: float = 0.45
## So weit (Bogenmaß) weichen die Scherben von gleichmäßig verteilten Richtungen ab (fest, ohne
## Zufall: jedes Brechen sieht gleich aus).
@export var shard_angle_jitter: float = 0.35
## Drehung der Scherben (Umdrehungen je Sekunde).
@export var shard_spin_per_s: float = 1.5
## Deckkraft des Lichtblitzes beim Brechen (0 bis 1).
@export var break_flash_alpha: float = 0.5
## So lange (Millisekunden) leuchtet der Lichtblitz.
@export var break_flash_ms: float = 160.0
## Stärke des Lichts beim Brechen (`PointLight2D.energy`); 0 = kein Licht.
@export var break_light_energy: float = 1.2
## Reichweite des Lichts (Arena-Einheiten, Durchmesser).
@export var break_light_size: float = 220.0
## Mit „Blitzen verringern“ werden Lichtblitz und Licht mit diesem Faktor gedämpft (0 bis 1).
@export var reduced_flash_factor: float = 0.3


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for field: String in [
		"strip_height_share",
		"strip_tip_length",
		"shimmer_cycle_s",
		"shell_radius",
		"shell_width",
		"shell_min_width",
		"wave_duration_ms",
		"shard_duration_ms",
		"shard_size",
		"break_flash_ms",
		"break_light_size",
		"wave_start_width_factor",
	]:
		problems.append_array(ConfigChecks.find_positive_problems(field, get(field) as float))
	for field: String in [
		"strip_fill_alpha",
		"shimmer_band_share",
		"shell_alpha",
		"shell_min_alpha",
		"shell_glow_alpha",
		"rebuild_edge_alpha",
		"wave_alpha",
		"break_flash_alpha",
		"reduced_flash_factor",
		"shard_width_share",
	]:
		problems.append_array(
			ConfigChecks.find_range_problems(field, get(field) as float, 0.0, 1.0)
		)
	problems.append_array(ConfigChecks.find_non_negative_problems("strip_gap", strip_gap))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("shard_angle_jitter", shard_angle_jitter)
	)
	if shell_point_count < 8:
		problems.append("shell_point_count muss mindestens 8 sein (ist %s)." % shell_point_count)
	if shard_count < 0:
		problems.append("shard_count muss mindestens 0 sein (ist %s)." % shard_count)
	if strip_font_size_px < 1:
		problems.append("strip_font_size_px muss mindestens 1 sein (ist %s)." % strip_font_size_px)
	if shell_min_alpha > shell_alpha:
		problems.append("shell_min_alpha darf nicht größer als shell_alpha sein.")
	if shell_min_width > shell_width:
		problems.append("shell_min_width darf nicht größer als shell_width sein.")
	return problems
