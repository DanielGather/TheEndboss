class_name ArchivistGameplayConfig
extends Resource
## Alle Spielwerte des Archivars, des vierten Bosses (PRD Boss4_Archivar, Abschnitt 12): je Mechanik
## eine eigene Resource. Die Optik steht in der `ArchivistVisualConfig`.

@export_group("Körper")
## Radius des Kollisionskreises (Feuerball und Kontakt) in Einheiten.
@export var hitbox_radius: float = 33.0
## Mitte des Kollisionskreises von der Körpermitte aus in Einheiten.
@export var hitbox_offset: Vector2 = Vector2(0.0, 12.0)
## Kantenlänge einer Kachel in Einheiten.
@export var tile_size: float = 48.0
## Breite und Höhe der Arena in Kacheln.
@export var arena_tiles: Vector2i = Vector2i(38, 21)

@export_group("Grundlagen")
## Leben, Skalierung und Phasengrenzen.
@export var life: ArchivistLifeConfig
## Phasendauern, Zeitlimits und Wut.
@export var timeline: ArchivistTimelineConfig
## Der Grundangriff „Runengeschoss“.
@export var bolt: ArchivistBoltConfig
## Die Bewegung.
@export var movement: ArchivistMovementConfig

@export_group("Mechaniken")
## Das Spiegelschild (Etappe 3).
@export var mirror_shield: ArchivistMirrorShieldConfig
## Die Runenfolge (Etappe 3).
@export var rune_sequence: ArchivistRuneSequenceConfig
## Zeichen merken (Etappe 5).
@export var sigil: ArchivistSigilConfig
## Die zerbrechende Arena (Etappe 5).
@export var floor_collapse: ArchivistFloorCollapseConfig
## Siegel brechen (Etappe 4).
@export var seals: ArchivistSealsConfig
## Der Flucht-Korridor (Etappe 6).
@export var corridor: ArchivistCorridorConfig
## Das Labyrinth (Etappe 6).
@export var maze: ArchivistMazeConfig
## Dunkelheit und Laternen (Etappe 7).
@export var darkness: ArchivistDarknessConfig

@export_group("Schaffbarkeit")
## Grenzen der Prüfung beim Kampfstart.
@export var feasibility: ArchivistFeasibilityConfig


## Prüft sich selbst und seine Teile (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("hitbox_radius", hitbox_radius))
	problems.append_array(ConfigChecks.find_positive_problems("tile_size", tile_size))
	if arena_tiles.x < 1 or arena_tiles.y < 1:
		problems.append("arena_tiles muss mindestens 1 × 1 sein (ist %s)." % arena_tiles)
	if not hitbox_offset.is_finite():
		problems.append("hitbox_offset muss endlich sein (ist %s)." % hitbox_offset)
	if floor_collapse != null and not _do_plates_fill_the_arena():
		problems.append("floor_collapse: Die Platten füllen die Arena nicht aus.")
	if corridor != null and timeline != null and not _is_corridor_long_enough():
		problems.append("corridor: Der Korridor endet vor seiner Zeit.")
	var parts: Dictionary[String, Resource] = {
		"life": life,
		"timeline": timeline,
		"bolt": bolt,
		"movement": movement,
		"mirror_shield": mirror_shield,
		"rune_sequence": rune_sequence,
		"sigil": sigil,
		"floor_collapse": floor_collapse,
		"seals": seals,
		"corridor": corridor,
		"maze": maze,
		"darkness": darkness,
		"feasibility": feasibility,
	}
	for part_name in parts:
		if parts[part_name] == null:
			problems.append("%s fehlt." % part_name)
			continue
		var part_problems: Array[String] = parts[part_name].call(&"validate")
		for problem in part_problems:
			problems.append("%s: %s" % [part_name, problem])
	return problems


## Läuft die Kamera die ganze Phase lang?
func _is_corridor_long_enough() -> bool:
	var view_width := arena_tiles.x * tile_size
	var way := corridor.scroll_speed * timeline.corridor_s
	return corridor.size_tiles.x * tile_size >= view_width + way


func _do_plates_fill_the_arena() -> bool:
	var plates := floor_collapse
	var width := plates.edge_plate_tiles * 2 + (plates.plate_grid.x - 2) * plates.plate_tiles
	return arena_tiles == Vector2i(width, plates.plate_grid.y * plates.plate_tiles)
