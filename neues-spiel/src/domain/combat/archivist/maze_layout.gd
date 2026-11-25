class_name MazeLayout
extends RefCounted
## Ein Labyrinth aus Zellen (PRD Boss4_Archivar, Abschnitt 5.9): welche Wände zwischen ihnen stehen,
## Eingang links und Ausgang rechts. Reine Daten; `MazeGenerator` würfelt sie.

enum Wall { OPEN, GOLD, BLINK }

const DIRECTIONS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var size: Vector2i
var entrance: Vector2i
var exit: Vector2i

## Je Zelle die Wand rechts und die Wand darunter.
var _right: Dictionary[Vector2i, Wall] = {}
var _below: Dictionary[Vector2i, Wall] = {}


## Alle inneren Wände stehen.
static func create(maze_size: Vector2i, exit_row: int) -> MazeLayout:
	var layout := MazeLayout.new()
	layout.size = maze_size
	layout.entrance = Vector2i(0, floori(maze_size.y / 2.0))
	layout.exit = Vector2i(maze_size.x - 1, exit_row)
	for y in maze_size.y:
		for x in maze_size.x:
			if x < maze_size.x - 1:
				layout._right[Vector2i(x, y)] = Wall.GOLD
			if y < maze_size.y - 1:
				layout._below[Vector2i(x, y)] = Wall.GOLD
	return layout


func is_inside(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell)


## Die Wand zwischen einer Zelle und ihrer Nachbarin; außen Gold.
func get_wall(cell: Vector2i, direction: Vector2i) -> Wall:
	if not is_inside(cell + direction):
		return Wall.GOLD
	var first := cell if direction.x + direction.y > 0 else cell + direction
	return _below[first] if direction.x == 0 else _right[first]


func set_wall(cell: Vector2i, direction: Vector2i, wall: Wall) -> void:
	assert(is_inside(cell + direction), "Außenwände stehen fest.")
	var first := cell if direction.x + direction.y > 0 else cell + direction
	if direction.x == 0:
		_below[first] = wall
	else:
		_right[first] = wall


## Der kürzeste Weg ohne Blink vom Eingang zum Ausgang; leer = keiner.
func find_path() -> Array[Vector2i]:
	var came_from: Dictionary[Vector2i, Vector2i] = {entrance: entrance}
	var open: Array[Vector2i] = [entrance]
	while not open.is_empty() and not came_from.has(exit):
		var cell: Vector2i = open.pop_front()
		for direction in DIRECTIONS:
			var next := cell + direction
			if came_from.has(next) or get_wall(cell, direction) != Wall.OPEN:
				continue
			came_from[next] = cell
			open.append(next)
	var path: Array[Vector2i] = []
	if not came_from.has(exit):
		return path
	var step := exit
	while step != entrance:
		path.push_front(step)
		step = came_from[step]
	path.push_front(entrance)
	return path
