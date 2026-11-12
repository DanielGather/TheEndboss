class_name SoulLook
extends Resource
## Die Optik der Opferseele (PRD Boss3_Seelenhirte, Abschnitte 8.3 und 9.3): das Ghostfire-Sprite
## türkis getönt mit Glühen und Schweif, eine eigene kleine Lebensleiste, die gestrichelte Ruf-Linie
## zum Boss, der Tod und die Ankunft beim Boss (Ring, Kamerawackeln). Nur Optik.

@export_group("Körper")
## Kantenlänge eines Bildes der Sheets (Pixel).
@export var frame_size: int = 100
## Schweben (Ghostfire_Flying 1–6).
@export var flying: SpriteClipDef
## Tod (Ghostfire_Death 1–6), einmal.
@export var death: SpriteClipDef
## Schädelmitte im Bild; dort hängt das Bild an der Position.
@export var anchor_px: Vector2 = Vector2(52.0, 45.0)
## Vergrößerung des Sprites.
@export var scale: float = 3.0
## Tönung des Sprites (`modulate`).
@export var tint: Color = Color("3fe0c5")

@export_group("Glühen und Schweif")
## Farbe des additiven Glühkreises hinter der Seele.
@export var glow_color: Color = Color("3fe0c5")
## Radius des Glühkreises in Einheiten.
@export var glow_radius: float = 40.0
## Deckkraft des Glühkreises (0 bis 1).
@export var glow_alpha: float = 0.45
## Partikel des Schweifs (0 = keiner).
@export var trail_amount: int = 12
## Lebensdauer eines Schweif-Partikels in Sekunden.
@export var trail_lifetime_s: float = 0.5
## Größe eines Schweif-Partikels in Einheiten.
@export var trail_size: float = 6.0

@export_group("Lebensleiste")
## Größe, Lage und Farben der kleinen Leiste über der Seele.
@export var health_bar: HealthBarConfig

@export_group("Ruf-Linie")
## Farbe der Linie von der Seele zum Boss.
@export var call_line_color: Color = Color("3fe0c5")
## Deckkraft der Linie (0 bis 1).
@export var call_line_alpha: float = 0.35
## Breite der Linie in Einheiten.
@export var call_line_width: float = 3.0
## Länge eines Strichs in Einheiten.
@export var dash_length: float = 12.0
## Lücke zwischen zwei Strichen in Einheiten.
@export var dash_gap: float = 8.0
## Tempo, mit dem die Striche zum Boss wandern (Einheiten pro Sekunde).
@export var call_line_scroll_speed: float = 40.0

@export_group("Tod")
## Funken beim Tod der Seele.
@export var death_burst_amount: int = 16
## Dauer des Funkenstoßes in Sekunden.
@export var death_burst_s: float = 0.4
## Tempo der Funken in Einheiten pro Sekunde.
@export var death_burst_speed: float = 120.0

@export_group("Ankunft")
## Farbe des hellen Rings, der sich auf den Boss zusammenzieht.
@export var arrival_ring_color: Color = Color("d6fff5")
## Startradius des Rings in Einheiten (er endet auf dem Radius der Boss-Hitbox).
@export var arrival_ring_start_radius: float = 160.0
## Breite des Rings in Einheiten.
@export var arrival_ring_width: float = 4.0
## Punkte, aus denen der Ring gebaut wird.
@export var circle_points: int = 32
## Dauer des Rings in Millisekunden.
@export var arrival_ring_ms: float = 250.0
## Kamerawackeln bei der Ankunft: Stärke in Pixeln.
@export var arrival_shake_px: float = 3.0
## Kamerawackeln bei der Ankunft: Dauer in Millisekunden.
@export var arrival_shake_ms: float = 200.0


## Die Clips der Seele unter ihrem Namen.
func get_clips() -> Dictionary[StringName, SpriteClipDef]:
	var clips: Dictionary[StringName, SpriteClipDef] = {}
	clips[&"flying"] = flying
	clips[&"death"] = death
	return clips


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var clips := get_clips()
	for clip_name in clips:
		if clips[clip_name] == null:
			problems.append("%s fehlt." % clip_name)
			continue
		for problem in clips[clip_name].validate(frame_size):
			problems.append("%s: %s" % [clip_name, problem])
	if health_bar == null:
		problems.append("health_bar fehlt.")
	else:
		for problem in health_bar.validate():
			problems.append("health_bar: %s" % problem)
	var alphas: Dictionary[String, float] = {
		"glow_alpha": glow_alpha, "call_line_alpha": call_line_alpha
	}
	for value_name in alphas:
		var value := alphas[value_name]
		if not is_finite(value) or value < 0.0 or value > 1.0:
			problems.append("%s muss zwischen 0 und 1 liegen (ist %s)." % [value_name, value])
	var positive_values: Dictionary[String, float] = {
		"scale": scale,
		"glow_radius": glow_radius,
		"trail_lifetime_s": trail_lifetime_s,
		"trail_size": trail_size,
		"call_line_width": call_line_width,
		"dash_length": dash_length,
		"death_burst_s": death_burst_s,
		"arrival_ring_start_radius": arrival_ring_start_radius,
		"arrival_ring_width": arrival_ring_width,
		"arrival_ring_ms": arrival_ring_ms,
	}
	for value_name in positive_values:
		var value := positive_values[value_name]
		if not is_finite(value) or value <= 0.0:
			problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [value_name, value])
	var non_negative_values: Dictionary[String, float] = {
		"dash_gap": dash_gap,
		"call_line_scroll_speed": call_line_scroll_speed,
		"death_burst_speed": death_burst_speed,
		"arrival_shake_px": arrival_shake_px,
		"arrival_shake_ms": arrival_shake_ms,
	}
	for value_name in non_negative_values:
		var value := non_negative_values[value_name]
		if not is_finite(value) or value < 0.0:
			problems.append("%s muss endlich und mindestens 0 sein (ist %s)." % [value_name, value])
	if trail_amount < 0 or death_burst_amount < 0:
		problems.append("trail_amount und death_burst_amount müssen mindestens 0 sein.")
	if circle_points < 8:
		problems.append("circle_points muss mindestens 8 sein (ist %d)." % circle_points)
	return problems
