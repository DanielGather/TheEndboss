class_name CorridorShot
extends RefCounted
## Ein Geschoss im Flucht-Korridor des Archivars: eine Seite oder eine Rune. Zustand eines
## Echtzeit-Laufs.

var position: Vector2
## Einheiten pro Sekunde.
var velocity: Vector2
var radius: float
## Gehört es zu einer Runenspirale? Sonst ist es eine Seite.
var is_rune: bool


static func create(
	start: Vector2, shot_velocity: Vector2, shot_radius: float, rune: bool
) -> CorridorShot:
	var shot := CorridorShot.new()
	shot.position = start
	shot.velocity = shot_velocity
	shot.radius = shot_radius
	shot.is_rune = rune
	return shot
