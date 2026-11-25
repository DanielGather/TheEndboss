class_name MazeGenerator
extends RefCounted
## Würfelt ein Labyrinth (PRD Boss4_Archivar, Abschnitt 5.9): zufällige Tiefensuche, dann fällt ein
## Teil der Wände weg, und durch einen Teil der übrigen kann man blinken. Reine Funktionen.


## Das erste Labyrinth, dessen Weg weder zu kurz noch zu lang ist; sonst das passendste.
static func generate(
	size: Vector2i, step_length: float, config: ArchivistMazeConfig, rng: RandomNumberGenerator
) -> MazeLayout:
	var best: MazeLayout = null
	var best_miss := INF
	for attempt in config.max_attempts:
		var layout := _generate_once(size, config, rng)
		var length := (layout.find_path().size() - 1) * step_length
		var miss := absf(length - clampf(length, config.min_path_length, config.max_path_length))
		if miss < best_miss:
			best = layout
			best_miss = miss
		if best_miss <= 0.0:
			break
	return best


static func _generate_once(
	size: Vector2i, config: ArchivistMazeConfig, rng: RandomNumberGenerator
) -> MazeLayout:
	var layout := MazeLayout.create(size, rng.randi_range(0, size.y - 1))
	_carve(layout, rng)
	var walls := _find_walls(layout, rng)
	var loops := roundi(walls.size() * config.loop_share)
	var blinks := roundi((walls.size() - loops) * config.blink_wall_share)
	for index in loops + blinks:
		var wall := MazeLayout.Wall.OPEN if index < loops else MazeLayout.Wall.BLINK
		layout.set_wall(walls[index][0], walls[index][1], wall)
	return layout


## Zufällige Tiefensuche: Jede Zelle ist danach auf genau einem Weg zu erreichen.
static func _carve(layout: MazeLayout, rng: RandomNumberGenerator) -> void:
	var seen: Dictionary[Vector2i, bool] = {layout.entrance: true}
	var stack: Array[Vector2i] = [layout.entrance]
	while not stack.is_empty():
		var cell := stack[-1]
		var choices: Array[Vector2i] = []
		for direction in MazeLayout.DIRECTIONS:
			if layout.is_inside(cell + direction) and not seen.has(cell + direction):
				choices.append(direction)
		if choices.is_empty():
			stack.pop_back()
			continue
		var direction := choices[rng.randi_range(0, choices.size() - 1)]
		layout.set_wall(cell, direction, MazeLayout.Wall.OPEN)
		seen[cell + direction] = true
		stack.append(cell + direction)


## Die stehenden inneren Wände in zufälliger Reihenfolge, je Zelle und Richtung.
static func _find_walls(layout: MazeLayout, rng: RandomNumberGenerator) -> Array[Array]:
	var walls: Array[Array] = []
	for y in layout.size.y:
		for x in layout.size.x:
			var cell := Vector2i(x, y)
			for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				if not layout.is_inside(cell + direction):
					continue
				if layout.get_wall(cell, direction) == MazeLayout.Wall.GOLD:
					var wall: Array[Vector2i] = [cell, direction]
					walls.insert(rng.randi_range(0, walls.size()), wall)
	return walls
