class_name SelfBurnLook
extends Resource
## Wie der Selbstbrand aussieht (PRD Boss-Ressourcen und Unikate 5.4, Optik mit Shader, Partikeln
## und Licht): Die Figur trägt Glut auf den Schultern (glühende Flecken, aufsteigende Funken, ein
## flackerndes warmes Licht), und die Lebensleiste brennt an ihrer Kante (ein Shader mit
## züngelnden Flammen über der Kante und einem glühenden Band dahinter, dazu Funken). Im Dungeon
## und in der Arena, über der Figur und in der Lebensleiste des Dungeon-HUD. Reine Optik: Die
## Werte des Brands stehen in der `SelfBurnRule`.
##
## „Animationen reduzieren“: Flammen und Glut stehen still, keine Funken. „Blitzen verringern“:
## Flackern und Licht mit `reduced_flash_factor` gedämpft.

@export_group("Farben")
## Die tiefe Glut (Rand der Flammen, glühendes Band, Funken am Ende ihres Lebens).
@export var ember_color: Color = Color(1.0, 0.24, 0.08, 1.0)
## Die heiße Mitte (Kante der Leiste, Kern der Flammen, junge Funken).
@export var hot_color: Color = Color(1.0, 0.8, 0.42, 1.0)
## Farbe des Lichts um die Figur.
@export var light_color: Color = Color(1.0, 0.42, 0.16, 1.0)

@export_group("Kante der Lebensleiste")
## So hoch (Arena-Einheiten bzw. Pixel im HUD) züngeln die Flammen über der Kante.
@export var flame_height: float = 18.0
## So breit (Arena-Einheiten bzw. Pixel) ist der Fuß der Flammen um die Kante.
@export var flame_width: float = 10.0
## So weit hinter der Kante glüht die Füllung, als Anteil der Breite der Leiste (0 bis 1).
@export var band_share: float = 0.3
## Tempo, mit dem Flammen und Glut über die Kante laufen (1 = normal, 0 = still).
@export var flow_speed: float = 1.0
## Wie hell die Kante leuchtet (0 = gar nicht, 1 = voll).
@export var edge_strength: float = 1.0
## Wie stark die Kante flackert (0 bis 1).
@export var flicker_amount: float = 0.35
## So viele Funken fliegen gleichzeitig von der Kante über der Figur.
@export var edge_spark_count: int = 10

@export_group("Glut auf der Figur")
## Abstand der beiden Glutflecken (Schultern) von der Körpermitte (Arena-Einheiten; x nach außen,
## y nach unten negativ = nach oben).
@export var shoulder_offset: Vector2 = Vector2(11.0, 3.0)
## Radius eines Glutflecks (Arena-Einheiten).
@export var glow_radius: float = 12.0
## Deckkraft der Glutflecken (0 bis 1).
@export var glow_alpha: float = 0.6
## So oft je Sekunde pulsieren die Glutflecken.
@export var glow_pulse_per_s: float = 1.6
## So viele Funken steigen gleichzeitig von den Schultern auf.
@export var spark_count: int = 32
## So lange (Sekunden) lebt ein Funke.
@export var spark_lifetime_s: float = 1.1
## So schnell (Arena-Einheiten je Sekunde) steigt ein Funke auf.
@export var spark_rise_speed: float = 42.0
## Größe eines Funkens (Arena-Einheiten).
@export var spark_size: float = 4.0

@export_group("Licht")
## Stärke des Lichts um die Figur (`PointLight2D.energy`); 0 = kein Licht.
@export var light_energy: float = 1.1
## Reichweite des Lichts (Arena-Einheiten, Durchmesser).
@export var light_size: float = 230.0
## So stark flackert das Licht (Anteil der Stärke, 0 bis 1).
@export var light_flicker: float = 0.3

@export_group("Barrierefreiheit")
## Mit „Blitzen verringern“ werden Flackern und Licht mit diesem Faktor gedämpft (0 bis 1).
@export var reduced_flash_factor: float = 0.35


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for field: String in [
		"flame_height",
		"flame_width",
		"glow_radius",
		"glow_pulse_per_s",
		"spark_lifetime_s",
		"spark_size",
		"light_size",
	]:
		problems.append_array(ConfigChecks.find_positive_problems(field, get(field) as float))
	for field: String in [
		"band_share",
		"edge_strength",
		"flicker_amount",
		"glow_alpha",
		"light_flicker",
		"reduced_flash_factor",
	]:
		problems.append_array(
			ConfigChecks.find_range_problems(field, get(field) as float, 0.0, 1.0)
		)
	for field: String in ["flow_speed", "spark_rise_speed", "light_energy"]:
		problems.append_array(ConfigChecks.find_non_negative_problems(field, get(field) as float))
	for field: String in ["edge_spark_count", "spark_count"]:
		if (get(field) as int) < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [field, get(field) as int])
	return problems
