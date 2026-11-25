class_name ArenaFloorView
extends TileMapLayer
## Zeigt einen `ArenaFloor` mit den Kacheln des Tilesets (PRD Boss4_Archivar, Abschnitt 8.2). Welche
## Kachel zu welcher Zelle gehört, entscheidet `ArenaFloorTiles`.

## Der Atlas im TileSet.
const SOURCE_ID: int = 0


## Setzt alle Zellen. Eine Zelle ist so groß wie im Boden.
func show_floor(arena_floor: ArenaFloor, config: ArenaFloorTilesConfig) -> void:
	position = arena_floor.origin
	scale = Vector2.ONE * arena_floor.cell_size / tile_set.tile_size.x
	for y in arena_floor.size.y:
		for x in arena_floor.size.x:
			var cell := Vector2i(x, y)
			set_cell(cell, SOURCE_ID, ArenaFloorTiles.choose(arena_floor, cell, config))
