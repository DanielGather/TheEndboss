class_name CorridorBook
extends RefCounted
## Ein fallendes Buch im Flucht-Korridor des Archivars: erst nur sein Schatten, dann schlägt es auf.
## Zustand eines Echtzeit-Laufs.

## Wo es aufschlägt.
var center: Vector2
var radius: float
var fall_ms: float
var remaining_ms: float


static func create(target: Vector2, book_radius: float, fall_s: float) -> CorridorBook:
	var book := CorridorBook.new()
	book.center = target
	book.radius = book_radius
	book.fall_ms = fall_s * 1000.0
	book.remaining_ms = book.fall_ms
	return book


## Wie weit es gefallen ist (0 bis 1).
func get_progress() -> float:
	return 1.0 - clampf(remaining_ms / fall_ms, 0.0, 1.0)
