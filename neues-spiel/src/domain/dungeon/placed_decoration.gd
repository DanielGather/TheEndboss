class_name PlacedDecoration
extends RefCounted
## Ein Stück Deko auf der unendlichen Karte, wie `MapChunkPlanner` es platziert hat.

## Welche Art (Index in `InfiniteMapDef.decorations`).
var def_index: int = 0
## Der Fußpunkt in Weltkoordinaten.
var position: Vector2 = Vector2.ZERO
## Waagerecht gespiegelt?
var flipped: bool = false


static func create(index: int, foot: Vector2, is_flipped: bool) -> PlacedDecoration:
	var placed := PlacedDecoration.new()
	placed.def_index = index
	placed.position = foot
	placed.flipped = is_flipped
	return placed
