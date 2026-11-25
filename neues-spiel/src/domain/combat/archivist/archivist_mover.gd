class_name ArchivistMover
extends RefCounted
## Die Bewegung des Archivars (PRD Boss4_Archivar, Abschnitt 5.11): Er hält Abstand zur Figur und
## bleibt in der Mitte der Arena. Zu nah weicht er in die Ecke seines Bereichs aus, die am weitesten
## von der Figur entfernt ist; zu weit folgt er ihr bis an den Rand seines Bereichs.


## Ein Schritt der Bewegung.
static func tick(
	mover: BossMoverState,
	delta_ms: float,
	player_center: Vector2,
	arena_size: Vector2,
	config: ArchivistMovementConfig
) -> BossMoverState:
	var delta_s := delta_ms / 1000.0
	var area := get_area(arena_size, config)
	var target := _choose_target(mover.position, player_center, area, config)
	var offset := target - mover.position
	var wanted_speed := minf(config.speed, offset.length() / config.accel_s)
	var velocity := mover.velocity.move_toward(
		offset.normalized() * wanted_speed, config.speed / config.accel_s * delta_s
	)
	var moved := (mover.position + velocity * delta_s).clamp(area.position, area.end)
	return BossMoverState.create(moved, velocity, BossMoverState.Mode.WANDERING, target)


## Der Bereich in der Mitte der Arena, den er nicht verlässt.
static func get_area(arena_size: Vector2, config: ArchivistMovementConfig) -> Rect2:
	var size := arena_size * config.middle_share
	return Rect2((arena_size - size) / 2.0, size)


static func _choose_target(
	position: Vector2, player_center: Vector2, area: Rect2, config: ArchivistMovementConfig
) -> Vector2:
	var distance := position.distance_to(player_center)
	if distance > config.max_distance:
		return player_center.clamp(area.position, area.end)
	if distance >= config.min_distance:
		return position
	var corners: Array[Vector2] = [
		area.position,
		Vector2(area.end.x, area.position.y),
		area.end,
		Vector2(area.position.x, area.end.y),
	]
	var farthest := corners[0]
	for corner in corners:
		if corner.distance_to(player_center) > farthest.distance_to(player_center):
			farthest = corner
	return farthest
