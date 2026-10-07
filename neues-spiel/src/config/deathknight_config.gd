class_name DeathknightConfig
extends Resource
## Alle Zahlen des Deathknight, des zweiten Boss. Er ist vorerst ein Kreis, der sich nicht bewegt
## und nichts tut: Leben, Heilung bei Fehlschuss und Körper stehen hier, seine Fähigkeiten und seine
## Optik kommen später (jede Mechanik bekommt dann eine eigene Gruppe oder Sub-Resource). Neu, ohne
## Vorbild in TheIdle. Schaden, Krit und Abklingzeit der Spielfigur stehen nicht hier (Regel 9).

@export_group("Leben")
## Volles Leben des Boss.
@export var max_hp: float = 100.0

@export_group("Heilung")
## Heilung bei jedem Fehlschuss (ein Feuerball verlässt die Arena, ohne zu treffen), in Prozent des
## vollen Lebens. 0 = keine Heilung. Gleicher Wert wie beim Warlock (`miss_heal_percent_of_max_hp`).
@export var miss_heal_percent_of_max_hp: float = 2.0

@export_group("Hitbox")
## Radius des Kollisionskreises in Arena-Einheiten: Er gilt für Kontaktschaden und Treffer des
## Feuerballs. Unabhängig vom sichtbaren Radius.
@export var hitbox_radius: float = 60.0

@export_group("Körper")
## Radius des sichtbaren Kreises in Arena-Einheiten (Optik, unabhängig von der Hitbox).
@export var body_radius: float = 60.0
## Füllfarbe des Kreises.
@export var body_color: Color = Color8(0x4a, 0x2f, 0x6b)
## Farbe des Randes.
@export var outline_color: Color = Color8(0xb8, 0x9b, 0xe0)
## Breite des Randes in Arena-Einheiten (0 = kein Rand).
@export var outline_width: float = 4.0

@export_group("Lebensleiste")
## Größe, Lage und Farben der Leiste über dem Boss. Der Abstand nach oben ist die Höhe von der
## Körpermitte bis zur Unterkante der Leiste.
@export var health_bar: HealthBarConfig

@export_group("Debug")
## Farbe des Hitbox-Kreises im Debug-Overlay (Action `debug_toggle`, nur im Debug-Build).
@export var debug_hitbox_color: Color = Color8(0xff, 0x40, 0x40)
## Breite der Linie des Hitbox-Kreises in Arena-Einheiten.
@export var debug_line_width: float = 2.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(max_hp) or max_hp <= 0.0:
		problems.append("max_hp muss endlich und größer als 0 sein (ist %s)." % max_hp)
	if (
		not is_finite(miss_heal_percent_of_max_hp)
		or miss_heal_percent_of_max_hp < 0.0
		or miss_heal_percent_of_max_hp > 100.0
	):
		problems.append(
			(
				"miss_heal_percent_of_max_hp muss zwischen 0 und 100 liegen (ist %s)."
				% miss_heal_percent_of_max_hp
			)
		)
	if not is_finite(hitbox_radius) or hitbox_radius <= 0.0:
		problems.append(
			"hitbox_radius muss endlich und größer als 0 sein (ist %s)." % hitbox_radius
		)
	if not is_finite(body_radius) or body_radius <= 0.0:
		problems.append("body_radius muss endlich und größer als 0 sein (ist %s)." % body_radius)
	if not is_finite(outline_width) or outline_width < 0.0:
		problems.append(
			"outline_width muss endlich und mindestens 0 sein (ist %s)." % outline_width
		)
	if not is_finite(debug_line_width) or debug_line_width <= 0.0:
		problems.append(
			"debug_line_width muss endlich und größer als 0 sein (ist %s)." % debug_line_width
		)
	if health_bar == null:
		problems.append("health_bar fehlt.")
	else:
		for problem in health_bar.validate():
			problems.append("health_bar: %s" % problem)
	return problems
