class_name GraveFieldLook
extends Resource
## Die Optik des Grabfelds (PRD Boss3_Seelenhirte, Abschnitt 9.2): Warnring und wachsende Füllung,
## dann ein wirbelnder Kreis (Shader oder radialer Verlauf) mit hellem Rand und aufsteigenden
## Seelenfunken, ein kurzer Lichtblitz beim Aktivwerden und ein Ausblenden am Ende. Nur Optik:
## Radius und Zeiten stehen in der `GraveFieldConfig`.

@export_group("Allgemein")
## Nutzt die aktive Zone den Shader `grave_field.gdshader`? Aus: radialer Farbverlauf.
@export var use_shader: bool = true
## Punkte, aus denen ein Kreis (Ring, Füllung) gebaut wird.
@export var circle_points: int = 48

@export_group("Warnung")
## Farbe des Warnrings und der hellen Füllung (Rot-Violett der Vorwarnungen).
@export var warning_color: Color = Color("ff3b6b")
## Dunkle Farbe der Füllung, in die sie pulsiert.
@export var warning_dark_color: Color = Color("5a0f2e")
## Breite des Warnrings in Einheiten.
@export var warning_ring_width: float = 3.0
## Deckkraft der Füllung während der Warnung (0 bis 1).
@export var fill_alpha: float = 0.35
## Wie oft die Füllung pro Sekunde pulsiert.
@export var warning_pulse_hz: float = 4.0

@export_group("Aktiv")
## Farbe in der Mitte der aktiven Zone (dunkles Petrol).
@export var active_center_color: Color = Color("0f6e7a")
## Farbe am Rand der aktiven Zone (Türkis).
@export var active_rim_color: Color = Color("3fe0c5")
## Deckkraft der aktiven Fläche (0 bis 1).
@export var active_alpha: float = 0.55
## Farbe des hellen Randrings.
@export var rim_line_color: Color = Color("d6fff5")
## Breite des Randrings in Einheiten.
@export var rim_line_width: float = 2.0
## Drehtempo des Wirbels im Shader (Umdrehungen pro Sekunde).
@export var swirl_speed: float = 0.15
## Feinheit des Rauschens im Shader (größer = feiner).
@export var noise_scale: float = 6.0
## Wie stark das Rauschen die Helligkeit verändert (0 = gar nicht, 1 = von schwarz bis voll).
@export var noise_strength: float = 0.4
## Deckkraft in der Mitte im Verhältnis zum Rand (0 bis 1; der Rand hat `active_alpha`).
@export var center_alpha_ratio: float = 0.5

@export_group("Funken")
## Anzahl der Seelenfunken je Zone (0 = keine).
@export var particle_amount: int = 14
## Lebensdauer eines Funkens in Sekunden.
@export var particle_lifetime_s: float = 1.2
## Tempo, mit dem die Funken aufsteigen (Einheiten pro Sekunde).
@export var particle_rise_speed: float = 40.0
## Größe eines Funkens in Einheiten.
@export var particle_size: float = 4.0
## Farbe der Funken.
@export var particle_color: Color = Color("3fe0c5")

@export_group("Übergänge")
## Kurzer Lichtblitz beim Aktivwerden: größte Skalierung.
@export var flash_scale: float = 1.08
## Dauer des Lichtblitzes in Millisekunden.
@export var flash_ms: float = 120.0
## So viele Sekunden vor dem Ende blendet die Zone aus.
@export var fade_out_s: float = 0.5


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var alphas: Dictionary[String, float] = {
		"fill_alpha": fill_alpha,
		"active_alpha": active_alpha,
		"noise_strength": noise_strength,
		"center_alpha_ratio": center_alpha_ratio,
	}
	for value_name in alphas:
		var value := alphas[value_name]
		if not is_finite(value) or value < 0.0 or value > 1.0:
			problems.append("%s muss zwischen 0 und 1 liegen (ist %s)." % [value_name, value])
	var positive_values: Dictionary[String, float] = {
		"warning_ring_width": warning_ring_width,
		"rim_line_width": rim_line_width,
		"particle_lifetime_s": particle_lifetime_s,
		"particle_size": particle_size,
		"flash_scale": flash_scale,
		"flash_ms": flash_ms,
	}
	for value_name in positive_values:
		var value := positive_values[value_name]
		if not is_finite(value) or value <= 0.0:
			problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [value_name, value])
	var non_negative_values: Dictionary[String, float] = {
		"warning_pulse_hz": warning_pulse_hz,
		"swirl_speed": swirl_speed,
		"noise_scale": noise_scale,
		"particle_rise_speed": particle_rise_speed,
		"fade_out_s": fade_out_s,
	}
	for value_name in non_negative_values:
		var value := non_negative_values[value_name]
		if not is_finite(value) or value < 0.0:
			problems.append("%s muss endlich und mindestens 0 sein (ist %s)." % [value_name, value])
	if particle_amount < 0:
		problems.append("particle_amount muss mindestens 0 sein (ist %d)." % particle_amount)
	if circle_points < 8:
		problems.append("circle_points muss mindestens 8 sein (ist %d)." % circle_points)
	return problems
