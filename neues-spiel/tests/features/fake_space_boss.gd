class_name FakeSpaceBoss
extends MinimalTestBoss
## Ein Test-Boss mit eigenem Boden, Bereich und Kamera-Ausschnitt, der Treffer und einen Ort für die
## Figur meldet (PRD Boss4_Archivar, Abschnitt 6).

var arena_floor: ArenaFloor = null
var play_rect: Rect2 = Rect2()
var camera_rect: Rect2 = Rect2()
var hits: Array[MechanicHit] = []
var relocation: Vector2 = Vector2.INF
var contacts: Array[CircleHitbox] = []


func get_floor() -> ArenaFloor:
	return arena_floor


func get_play_rect(arena_size: Vector2) -> Rect2:
	return play_rect if play_rect.has_area() else super.get_play_rect(arena_size)


func get_camera_rect(arena_size: Vector2) -> Rect2:
	return camera_rect if camera_rect.has_area() else super.get_camera_rect(arena_size)


func get_contact_hitboxes() -> Array[CircleHitbox]:
	return contacts


func pull_mechanic_hits() -> Array[MechanicHit]:
	var pulled := hits
	hits = []
	return pulled


func pull_player_relocation() -> Vector2:
	var target := relocation
	relocation = Vector2.INF
	return target
