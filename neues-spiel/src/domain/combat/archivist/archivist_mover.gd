class_name ArchivistMover
extends RefCounted
## Die Bewegung des Archivars (PRD Boss4_Archivar, Abschnitt 5.11): Er hält Abstand zur Figur und
## bleibt in der Mitte der Arena. Zu nah weicht er in die Ecke seines Bereichs aus, die am weitesten
## von der Figur entfernt ist; zu weit folgt er ihr bis an den Rand seines Bereichs.
## Eine Runenfolge räumt er: Er gleitet seitlich neben ihr Raster und wartet dort.


## Ein Schritt der Bewegung.
static func tick(
	mover: BossMoverState,
	delta_ms: float,
	player_center: Vector2,
	arena_size: Vector2,
	config: ArchivistMovementConfig
) -> BossMoverState:
	var area := get_area(arena_size, config)
	var target := _choose_target(mover.position, player_center, area, config)
	# Neben dem Raster steht er außerhalb seines Bereichs: Er gleitet zurück, statt zu springen.
	var bounds := area.expand(mover.position)
	return _steer(mover, delta_ms, target, config.speed, config.accel_s, bounds)


## Ein Schritt zu einem festen Ort.
static func move_to(
	mover: BossMoverState, delta_ms: float, target: Vector2, config: ArchivistMovementConfig
) -> BossMoverState:
	var bounds := Rect2(mover.position, Vector2.ZERO).expand(target)
	return _steer(mover, delta_ms, target, config.speed, config.accel_s, bounds)


## Ein Schritt neben das Raster einer Runenfolge, auf die nähere Seite.
static func leave_grid(
	mover: BossMoverState, delta_ms: float, grid: Rect2, config: ArchivistMovementConfig
) -> BossMoverState:
	var is_left := mover.position.x < grid.get_center().x
	var target := Vector2(grid.end.x + config.rune_clearance, mover.position.y)
	if is_left:
		target.x = grid.position.x - config.rune_clearance
	var bounds := Rect2(mover.position, Vector2.ZERO).expand(target)
	return _steer(mover, delta_ms, target, config.rune_exit_speed, config.accel_s, bounds)


## Der Bereich in der Mitte der Arena, den er nicht verlässt.
static func get_area(arena_size: Vector2, config: ArchivistMovementConfig) -> Rect2:
	var size := arena_size * config.middle_share
	return Rect2((arena_size - size) / 2.0, size)


static func _steer(
	mover: BossMoverState,
	delta_ms: float,
	target: Vector2,
	speed: float,
	accel_s: float,
	bounds: Rect2
) -> BossMoverState:
	var delta_s := delta_ms / 1000.0
	var offset := target - mover.position
	var wanted_speed := minf(speed, offset.length() / accel_s)
	var velocity := mover.velocity.move_toward(
		offset.normalized() * wanted_speed, speed / accel_s * delta_s
	)
	var moved := (mover.position + velocity * delta_s).clamp(bounds.position, bounds.end)
	return BossMoverState.create(moved, velocity, BossMoverState.Mode.WANDERING, target)


static func _choose_target(
	position: Vector2, player_center: Vector2, area: Rect2, config: ArchivistMovementConfig
) -> Vector2:
	var distance := position.distance_to(player_center)
	if distance > config.max_distance:
		return player_center.clamp(area.position, area.end)
	if distance >= config.min_distance:
		return position.clamp(area.position, area.end)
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
