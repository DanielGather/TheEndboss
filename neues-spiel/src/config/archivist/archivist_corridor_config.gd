class_name ArchivistCorridorConfig
extends Resource
## Der Flucht-Korridor (PRD Boss4_Archivar, Abschnitt 5.8). Seine Dauer steht in der Timeline.

@export_group("Bereich")
## Länge und Höhe in Kacheln.
@export var size_tiles: Vector2i = Vector2i(184, 9)
## Oberkante des Bereichs unterhalb der Arena in Einheiten.
@export var top_y: float = 1400.0
## Tempo der Kamera in Einheiten pro Sekunde.
@export var scroll_speed: float = 280.0
## Wo die Figur steht: Abstand vom Anfang des Korridors in Einheiten.
@export var start_x: float = 500.0

@export_group("Archivar")
## Abstand vom rechten Bildrand in Einheiten.
@export var boss_margin: float = 130.0
## So weit schwebt er auf und ab (Einheiten).
@export var boss_sway: float = 120.0
## Dauer eines Auf und Ab in Sekunden.
@export var boss_sway_s: float = 5.0

@export_group("Übergang")
## Warnzeit, bevor der Boden bricht, in Sekunden.
@export var warning_s: float = 2.0
## Dauer des schwarzen Bildes in Sekunden.
@export var blackout_s: float = 0.6

@export_group("Leere")
## Breite der Leere am linken Bildrand in Einheiten.
@export var void_width: float = 80.0
## Anteil des maximalen Lebens, den sie je Sekunde kostet.
@export var void_hp_share_per_s: float = 0.4
## Abstand ihrer Schadenstakte in Sekunden.
@export var void_tick_s: float = 0.25

@export_group("Geschosse")
## Anteil des maximalen Lebens je Treffer.
@export var hit_hp_share: float = 0.15
## Unverwundbarkeit nach einem Treffer in Sekunden.
@export var hit_invulnerability_s: float = 0.8
## Die Muster in ihrer Reihenfolge.
@export var patterns: Array[CorridorPatternDef]


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("top_y", top_y))
	problems.append_array(ConfigChecks.find_positive_problems("scroll_speed", scroll_speed))
	problems.append_array(ConfigChecks.find_positive_problems("warning_s", warning_s))
	problems.append_array(ConfigChecks.find_non_negative_problems("blackout_s", blackout_s))
	problems.append_array(ConfigChecks.find_positive_problems("void_width", void_width))
	problems.append_array(ConfigChecks.find_positive_problems("void_tick_s", void_tick_s))
	problems.append_array(ConfigChecks.find_positive_problems("boss_margin", boss_margin))
	problems.append_array(ConfigChecks.find_non_negative_problems("boss_sway", boss_sway))
	problems.append_array(ConfigChecks.find_positive_problems("boss_sway_s", boss_sway_s))
	if start_x <= void_width:
		problems.append("start_x liegt in der Leere.")
	problems.append_array(
		ConfigChecks.find_range_problems("void_hp_share_per_s", void_hp_share_per_s, 0.0, 1.0)
	)
	problems.append_array(ConfigChecks.find_range_problems("hit_hp_share", hit_hp_share, 0.0, 1.0))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("hit_invulnerability_s", hit_invulnerability_s)
	)
	if size_tiles.x < 1 or size_tiles.y < 1:
		problems.append("size_tiles muss mindestens 1 × 1 sein (ist %s)." % size_tiles)
	if patterns.is_empty():
		problems.append("patterns ist leer.")
	for index in patterns.size():
		if patterns[index] == null:
			problems.append("patterns[%d] fehlt." % index)
			continue
		for problem in patterns[index].validate():
			problems.append("patterns[%d]: %s" % [index, problem])
	return problems
