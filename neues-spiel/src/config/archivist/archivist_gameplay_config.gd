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

@export_group("Stufen")
## Feinschliff je Stufe (Index 0 = Stufe 1).
@export var tier_tuning: Array[ArchivistTierTuning] = []

@export_group("Schaffbarkeit")
## Grenzen der Prüfung beim Kampfstart.
@export var feasibility: ArchivistFeasibilityConfig


## Prüft sich selbst und seine Teile (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("hitbox_radius", hitbox_radius))
	problems.append_array(ConfigChecks.find_positive_problems("tile_size", tile_size))
	if not hitbox_offset.is_finite():
		problems.append("hitbox_offset muss endlich sein (ist %s)." % hitbox_offset)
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
	for index in tier_tuning.size():
		parts["tier_tuning[%d]" % index] = tier_tuning[index]
	if tier_tuning.is_empty():
		problems.append("tier_tuning ist leer.")
	for part_name in parts:
		if parts[part_name] == null:
			problems.append("%s fehlt." % part_name)
			continue
		var part_problems: Array[String] = parts[part_name].call(&"validate")
		for problem in part_problems:
			problems.append("%s: %s" % [part_name, problem])
	return problems
