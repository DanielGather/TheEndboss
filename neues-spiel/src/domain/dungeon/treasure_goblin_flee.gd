class_name TreasureGoblinFlee
extends RefCounted
## Wohin der Schatz-Goblin flieht und wo er erscheint (PRD_Beute_Fortschrittskette 7.1 und 7.3): die
## Ecke des inneren Rechtecks (Arena minus `edge_margin_px`), die am weitesten von der Figur liegt,
## dazu ein Zufall bis `target_jitter_px` je Achse, damit er nicht vorhersehbar läuft, begrenzt auf
## das innere Rechteck (er sitzt nie in einer Ecke am Rand fest). Zwei Würfe (erst x, dann y), der
## reine Kern bekommt sie als Vektor. Die Arena reicht von `origin` bis `origin + world_size` (der
## Spielbereich, `PlayArea`; auf der unendlichen Karte läuft er mit der Figur).


static func pick_target(
	player_position: Vector2,
	world_size: Vector2,
	edge_margin_px: float,
	jitter_px: float,
	rng: RandomNumberGenerator,
	origin: Vector2 = Vector2.ZERO
) -> Vector2:
	var rolls := Vector2(rng.randf(), rng.randf())
	var local := pick_target_from_rolls(
		player_position - origin, world_size, edge_margin_px, jitter_px, rolls
	)
	return origin + local


## Der reine Kern: `rolls` je Achse von 0 bis 1 (0,5 = kein Versatz).
static func pick_target_from_rolls(
	player_position: Vector2,
	world_size: Vector2,
	edge_margin_px: float,
	jitter_px: float,
	rolls: Vector2
) -> Vector2:
	var low := Vector2(edge_margin_px, edge_margin_px).min(world_size / 2.0)
	var high := (world_size - Vector2(edge_margin_px, edge_margin_px)).max(world_size / 2.0)
	var corners: Array[Vector2] = [low, Vector2(high.x, low.y), Vector2(low.x, high.y), high]
	var farthest := corners[0]
	for corner in corners:
		if (
			corner.distance_squared_to(player_position)
			> farthest.distance_squared_to(player_position)
		):
			farthest = corner
	var offset := Vector2(rolls.x * 2.0 - 1.0, rolls.y * 2.0 - 1.0) * jitter_px
	return (farthest + offset).clamp(low, high)
