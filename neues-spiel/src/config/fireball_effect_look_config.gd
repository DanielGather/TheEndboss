class_name FireballEffectLookConfig
extends Resource
## Der Feuerball aus Godot-Effekten statt aus dem Sprite (Wunsch von Daniel, 14.11.2026): ein heller
## Kern mit flackerndem, additivem Glühen, eine Funkenspur aus `CPUParticles2D` und beim Einschlag
## ein Lichtblitz mit Funkenstoß. Alles wächst mit der Größe des Feuerballs
## (`FireballFlight.visual_scale`: Sonnenfeuer, Glutkern, Splitter); Sonnenfeuer bekommt dazu einen
## Strahlenkranz. Ob diese Darstellung oder das Sprite gilt, sagt `FireballSpriteConfig`.

@export_group("Kern und Glühen")
## Radius des hellen Kerns in Einheiten (größer als 0). Beispiel: 8.
@export var core_radius: float = 8.0
## Farbe des Kerns.
@export var core_color: Color = Color(1.0, 0.96, 0.8, 1.0)
## Radius des Glühens um den Kern in Einheiten (größer als 0). Beispiel: 28.
@export var glow_radius: float = 28.0
## Farbe des Glühens (Alpha = Deckkraft des Glühens insgesamt).
@export var glow_color: Color = Color(1.0, 0.45, 0.1, 0.85)
## Schichten des weichen Glühens (mindestens 1; mehr = weicher). Beispiel: 6.
@export var glow_layers: int = 6
## Wie stark das Glühen flackert, als Anteil seines Radius (0 bis 1). Beispiel: 0,12.
@export var flicker_amount: float = 0.12
## Wie schnell es flackert, in Schwingungen je Sekunde (mindestens 0). Beispiel: 3.
@export var flicker_per_s: float = 3.0

@export_group("Funkenspur")
## Funken der Spur gleichzeitig (mindestens 1). Beispiel: 42.
@export var trail_amount: int = 42
## So viele Sekunden lebt ein Funke (größer als 0). Beispiel: 0,35.
@export var trail_lifetime_s: float = 0.35
## Farbe eines Funken am Anfang.
@export var trail_start_color: Color = Color(1.0, 0.75, 0.3, 1.0)
## Farbe eines Funken am Ende (meist durchsichtig).
@export var trail_end_color: Color = Color(0.9, 0.15, 0.0, 0.0)
## Kleinste und größte Größe eines Funken in Einheiten (größer als 0). Beispiel: 3 und 7.
@export var trail_size_min: float = 3.0
## Siehe `trail_size_min`.
@export var trail_size_max: float = 7.0
## Wie weit die Funken von der Flugrichtung streuen, in Grad (0 bis 180). Beispiel: 18.
@export var trail_spread_deg: float = 18.0
## Tempo, mit dem die Funken nach hinten wegfliegen, in Einheiten je Sekunde (mindestens 0).
@export var trail_speed: float = 60.0

@export_group("Sonnenfeuer")
## Strahlen des Kranzes um ein Sonnenfeuer (mindestens 0; 0 = kein Kranz). Beispiel: 10.
@export var sunfire_ray_count: int = 10
## Länge eines Strahls als Vielfaches des Glüh-Radius (größer als 0). Beispiel: 1,6.
@export var sunfire_ray_length: float = 1.6
## Breite eines Strahls in Einheiten (größer als 0). Beispiel: 5.
@export var sunfire_ray_width: float = 5.0
## Farbe der Strahlen.
@export var sunfire_ray_color: Color = Color(1.0, 0.8, 0.35, 0.55)
## Wie schnell sich der Kranz dreht, in Grad je Sekunde. Beispiel: 90.
@export var sunfire_spin_deg_per_s: float = 90.0

@export_group("Einschlag")
## Funken beim Einschlag (mindestens 1). Beispiel: 26.
@export var impact_particle_count: int = 26
## So viele Sekunden dauert der Einschlag (größer als 0). Beispiel: 0,4.
@export var impact_lifetime_s: float = 0.4
## Tempo der Funken nach außen, in Einheiten je Sekunde (größer als 0). Beispiel: 240.
@export var impact_speed: float = 240.0
## Größter Radius des Lichtblitzes in Einheiten (größer als 0). Beispiel: 46.
@export var impact_flash_radius: float = 46.0
## Farbe von Blitz und Funken.
@export var impact_color: Color = Color(1.0, 0.65, 0.2, 1.0)


## Eine Kopie in der Tönung eines anderen Elements (PRD Elemente und Zustände 7, vorläufig bis zur
## eigenen `ElementLook`): Jede Farbe bekommt den Farbton von `tint` und ihre Sättigung mal die von
## `tint`; Helligkeit und Deckkraft bleiben, damit Kern, Glühen und Spur so hell bleiben wie beim
## Feuer. Das Original bleibt unverändert.
func tinted(tint: Color) -> FireballEffectLookConfig:
	var copy := duplicate() as FireballEffectLookConfig
	for color_name: String in [
		"core_color",
		"glow_color",
		"trail_start_color",
		"trail_end_color",
		"sunfire_ray_color",
		"impact_color",
	]:
		copy.set(color_name, tint_color(get(color_name), tint))
	return copy


## Eine Farbe im Farbton von `tint` (siehe `tinted`).
static func tint_color(color: Color, tint: Color) -> Color:
	return Color.from_hsv(tint.h, color.s * tint.s, color.v, color.a)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for value_name: String in [
		"core_radius",
		"glow_radius",
		"trail_lifetime_s",
		"trail_size_min",
		"trail_size_max",
		"sunfire_ray_length",
		"sunfire_ray_width",
		"impact_lifetime_s",
		"impact_speed",
		"impact_flash_radius",
	]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	for value_name: String in ["flicker_per_s", "trail_speed"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_non_negative_problems(value_name, value))
	problems.append_array(
		ConfigChecks.find_range_problems("flicker_amount", flicker_amount, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("trail_spread_deg", trail_spread_deg, 0.0, 180.0)
	)
	if trail_size_max < trail_size_min:
		problems.append("trail_size_max darf nicht unter trail_size_min liegen.")
	for count_name: String in ["glow_layers", "trail_amount", "impact_particle_count"]:
		var count: int = get(count_name)
		if count < 1:
			problems.append("%s muss mindestens 1 sein (ist %d)." % [count_name, count])
	if sunfire_ray_count < 0:
		problems.append("sunfire_ray_count darf nicht negativ sein (ist %d)." % sunfire_ray_count)
	return problems
