class_name BossArenaSpace
extends RefCounted
## Wo sich die Figur in der Boss-Arena bewegen darf und was die Kamera zeigt (PRD Boss4_Archivar,
## Abschnitt 6), aus `BossArena` ausgelagert, damit die Arena Platz behält. Ohne Boss und bei Bossen
## ohne eigenen Boden ist es das ganze Rechteck der `ArenaConfig`.

var _boss: BossCharacter = null
var _arena_size: Vector2
var _view_size: Vector2 = Vector2.ZERO


static func create(boss: BossCharacter, arena_size: Vector2) -> BossArenaSpace:
	var space := BossArenaSpace.new()
	space._boss = boss
	space._arena_size = arena_size
	return space


func get_play_rect() -> Rect2:
	if _boss == null:
		return Rect2(Vector2.ZERO, _arena_size)
	return _boss.get_play_rect(_arena_size)


func get_camera_rect() -> Rect2:
	if _boss == null:
		return Rect2(Vector2.ZERO, _arena_size)
	return _boss.get_camera_rect(_arena_size)


## Die Figur geht einen Schritt und gleitet am Boden des Boss entlang. Schränkt der Boss ihre
## Bewegung ein (Knochengefängnis) und stand sie vor dem Schritt im Kreis, bleibt ihre Hitbox darin.
## Wer draußen ist (hinausgeblinkt), wird nicht zurückgeholt: Blink ist nicht eingeschränkt.
func move_player(
	player: PlayerCharacter, delta_ms: float, movement_input: Vector2, move_speed: float
) -> void:
	var hitbox_before := player.get_hitbox()
	player.advance_in(delta_ms, movement_input, move_speed, get_play_rect())
	if _boss == null:
		return
	var arena_floor := _boss.get_floor()
	if arena_floor != null:
		var center := player.get_hitbox().center
		player.position += arena_floor.resolve_move(hitbox_before, center) - center
	var constraint := _boss.get_player_constraint()
	if constraint == null or not constraint.contains(hitbox_before.center):
		return
	var hitbox := player.get_hitbox()
	player.position += constraint.clamp_center(hitbox) - hitbox.center


## Wo die Mitte der Figur nach einem Blink liegen darf.
func get_blink_bounds(player: PlayerCharacter) -> Rect2:
	return ArenaGeometry.get_walkable_rect_in(player.get_hitbox().radius, get_play_rect())


## Wo ein Blink zu `target` (Körpermitte) endet: Wände des Bodens halten ihn auf.
func resolve_blink(player: PlayerCharacter, target: Vector2) -> Vector2:
	var arena_floor := _boss.get_floor() if _boss != null else null
	if arena_floor == null:
		return target
	var hitbox := player.get_hitbox()
	var offset := hitbox.center - player.position
	return arena_floor.resolve_blink(hitbox.center, target + offset, hitbox.radius) - offset


## Der Boss setzt die Figur an einen anderen Ort (Sturz).
func relocate_player(player: PlayerCharacter) -> void:
	var target := _boss.pull_player_relocation()
	if target.is_finite():
		player.position = target


## Merkt sich die Größe des Fensters und passt die Kamera ein.
func fit_camera_to(camera: Camera2D, view_size: Vector2) -> void:
	_view_size = view_size
	update_camera(camera)


## Die Kamera zeigt ohne Glätten den ganzen Bereich; ihr Wackeln (`offset`) bleibt.
func update_camera(camera: Camera2D) -> void:
	var camera_rect := get_camera_rect()
	camera.position = camera_rect.get_center()
	camera.zoom = Vector2.ONE * ArenaGeometry.compute_fit_zoom(_view_size, camera_rect.size)
