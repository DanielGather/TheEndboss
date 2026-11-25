class_name ArchivistMirrorVisualConfig
extends Resource
## Die Optik des Spiegelschilds (PRD Boss4_Archivar, Abschnitt 9).

@export_group("Sechseck")
## Radius in Einheiten.
@export var radius: float = 78.0
## Mitte des Sechsecks von der Körpermitte aus.
@export var center_offset: Vector2 = Vector2(0.0, 2.0)
## Farbe der Linie.
@export var line_color: Color = Color("e6eef5")
## Farbe der Füllung.
@export var fill_color: Color = Color(0.6627451, 0.7490196, 0.8156863, 0.18)
## Linienbreite in Einheiten.
@export var line_width: float = 4.0

@export_group("Glanz")
## Radius des wandernden Glanzpunkts in Einheiten.
@export var glint_radius: float = 8.0
## Umläufe des Glanzpunkts pro Sekunde.
@export var glint_turns_per_s: float = 0.5

@export_group("Rückwurf")
## So lange ist die Linie vom Boss zur Figur zu sehen (Millisekunden).
@export var reflect_ms: float = 150.0
## Linienbreite in Einheiten.
@export var reflect_width: float = 8.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("radius", radius))
	problems.append_array(ConfigChecks.find_positive_problems("line_width", line_width))
	problems.append_array(ConfigChecks.find_positive_problems("glint_radius", glint_radius))
	problems.append_array(ConfigChecks.find_positive_problems("reflect_ms", reflect_ms))
	problems.append_array(ConfigChecks.find_positive_problems("reflect_width", reflect_width))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("glint_turns_per_s", glint_turns_per_s)
	)
	return problems
