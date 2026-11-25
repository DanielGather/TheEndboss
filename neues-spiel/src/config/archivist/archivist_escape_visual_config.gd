class_name ArchivistEscapeVisualConfig
extends Resource
## Die Optik von Flucht-Korridor und Labyrinth (PRD Boss4_Archivar, Abschnitte 5.8, 5.9 und 9).

@export_group("Geschosse")
## Größe einer Seite.
@export var page_size: Vector2 = Vector2(34.0, 24.0)
## Farbe einer Seite.
@export var page_color: Color = Color(0.93, 0.89, 0.78)
## Farbe ihrer Zeilen und ihres Rands.
@export var page_line_color: Color = Color(0.2, 0.15, 0.12)
## Umdrehungen einer Seite pro Sekunde.
@export var page_turns_per_s: float = 0.7
## Glühen einer Rune.
@export var rune_color: Color = Color(1.0, 0.69, 0.29)
## Kern einer Rune.
@export var rune_core_color: Color = Color(1.0, 0.96, 0.78)

@export_group("Bücher")
## Schatten eines fallenden Buchs.
@export var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.5)
## Rand der Aufschlagstelle.
@export var landing_color: Color = Color(1.0, 0.75, 0.3, 0.9)
## Größe eines Buchs.
@export var book_size: Vector2 = Vector2(48.0, 36.0)
## Farbe des Einbands.
@export var book_color: Color = Color(0.55, 0.12, 0.16)
## So hoch fällt es los (Einheiten).
@export var book_drop_height: float = 320.0

@export_group("Leere")
## Farbe am linken Bildrand.
@export var void_color: Color = Color(0.03, 0.0, 0.06, 0.95)
## Farbe der Teilchen, die nach links ziehen.
@export var void_particle_color: Color = Color(0.55, 0.35, 0.75, 0.7)
## Anzahl der Teilchen.
@export var void_particles: int = 24
## Tempo der Teilchen in Einheiten pro Sekunde.
@export var void_particle_speed: float = 160.0
## So weit reicht ihr Verlauf über die Leere hinaus (Einheiten).
@export var void_fade: float = 120.0

@export_group("Labyrinth")
## Licht des Suchstrahls.
@export var beam_color: Color = Color(1.0, 1.0, 1.0, 0.32)
## Rand des Suchstrahls.
@export var beam_edge_color: Color = Color(1.0, 0.95, 0.8, 0.8)
## Licht des Ausgangs.
@export var exit_color: Color = Color(0.4, 1.0, 0.65, 0.5)
## Pulsschläge des Ausgangs pro Sekunde.
@export var exit_pulses_per_s: float = 1.2
## Der Weg, wenn die Lösung eingeblendet ist (Debug).
@export var solution_color: Color = Color(0.3, 1.0, 0.4, 0.8)
## Breite des Wegs.
@export var solution_width: float = 5.0
## Schriftgröße der Restzeit.
@export var time_font_size: int = 40

@export_group("Übergang")
## Farbe beim Sturz und beim Weg ins Labyrinth.
@export var blackout_color: Color = Color.BLACK
## Lichtblitz am Ausgang.
@export var flash_color: Color = Color(1.0, 0.98, 0.9)
## Kamerawackeln, wenn alle Platten reißen (Pixel).
@export var shake_px: float = 10.0
## Dauer des Wackelns in Millisekunden.
@export var shake_ms: float = 1500.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for property_name: String in ["book_drop_height", "void_fade", "solution_width"]:
		var amount: float = get(property_name)
		problems.append_array(ConfigChecks.find_positive_problems(property_name, amount))
	problems.append_array(ConfigChecks.find_non_negative_problems("shake_px", shake_px))
	problems.append_array(ConfigChecks.find_non_negative_problems("shake_ms", shake_ms))
	if void_particles < 0 or time_font_size < 1:
		problems.append("void_particles und time_font_size sind zu klein.")
	return problems
