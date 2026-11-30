class_name DungeonArena
extends RefCounted
## Wo ein Dungeon-Lauf spielt und was die Kamera zeigt (PRD_Dungeon2_Friedhof 3.3): entweder die
## feste Arena (Boden in Größe von `world_size`, die Kamera zeigt sie ganz, wie bisher) oder die
## unendliche Karte (`DungeonDef.map`: Kachelboden und Deko, die Kamera folgt der Figur, der
## Spielbereich läuft mit). Hält den Spielbereich (`PlayArea`), den Horde, Blink und Magnete teilen,
## und den Ursprung der Tiefe: Auf der unendlichen Karte zählt die Tiefe (`z_index`) ab der
## Oberkante des Spielbereichs, damit sie im erlaubten Bereich von Godot bleibt. Aus der Welt
## herausgelöst, damit sie Platz behält; Zustand eines Laufs.

var play_area: PlayArea = null

var _config: DungeonConfig
var _camera: DungeonCamera
var _floor: ColorRect
var _map_view: InfiniteMapView = null
var _view_size: Vector2 = Vector2.ZERO


## Boden, Rand und Kamera der festen Arena (bis ein Dungeon mit Karte gewählt wird).
static func create(
	config: DungeonConfig, camera: DungeonCamera, floor_rect: ColorRect, letterbox_fill: ColorRect
) -> DungeonArena:
	var arena := DungeonArena.new()
	arena._config = config
	arena._camera = camera
	arena._floor = floor_rect
	floor_rect.position = Vector2.ZERO
	floor_rect.size = config.world_size
	floor_rect.color = config.background_color
	letterbox_fill.color = config.letterbox_color
	camera.position = config.world_size / 2.0
	arena.play_area = PlayArea.fixed(config.world_size)
	return arena


## Stellt die Arena auf diesen Dungeon ein: mit Karte läuft der Spielbereich mit der Figur
## (`player_position`), der Boden weicht der Karte. Gibt den Spielbereich zurück.
func prepare(dungeon: DungeonDef, player_position: Vector2, run_seed: int) -> PlayArea:
	if dungeon.map == null:
		return play_area
	var map := dungeon.map
	play_area = PlayArea.following(_config.world_size, player_position, map.recycle_margin_px)
	_floor.visible = false
	_map_view = InfiniteMapView.new()
	_map_view.setup(map, run_seed)
	_floor.get_parent().add_child(_map_view)
	_floor.get_parent().move_child(_map_view, 0)
	follow(player_position)
	return play_area


## Passt den Spielbereich in eine Fläche dieser Größe ein (die Kamera folgt nur auf der Karte).
func fit_camera_to(view_size: Vector2) -> void:
	_view_size = view_size
	_camera.fit_to(view_size, _config.world_size)
	if _map_view != null:
		follow(_camera.position)


## Ein Bild: Auf der Karte rücken Spielbereich und Kamera zur Figur, die Karte lädt nach.
func follow(player_position: Vector2) -> void:
	if _map_view == null:
		return
	play_area.follow(player_position)
	_camera.position = player_position
	var visible_size := _view_size / _camera.zoom.x if _camera.zoom.x > 0.0 else _config.world_size
	visible_size = visible_size.max(_config.world_size)
	_map_view.show_area(
		Rect2(player_position - visible_size / 2.0, visible_size), get_depth_origin_y()
	)


## Ab welcher Höhe die Tiefe zählt: 0 in der festen Arena, sonst die Oberkante des Spielbereichs.
func get_depth_origin_y() -> float:
	return play_area.rect.position.y if play_area.follows_player else 0.0


## Die Tiefe eines Fußpunkts als `z_index` (dieselbe Skala für Figur, Gegner und Deko).
func get_z_index(foot_y: float) -> int:
	return clampi(
		roundi(foot_y - get_depth_origin_y()), -EnemyView.MAX_Z_INDEX, EnemyView.MAX_Z_INDEX
	)


## Die Ansicht der Karte (`null` in der festen Arena; für Tests).
func get_map_view() -> InfiniteMapView:
	return _map_view
