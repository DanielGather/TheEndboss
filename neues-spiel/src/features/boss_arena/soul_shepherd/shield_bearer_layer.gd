class_name ShieldBearerLayer
extends Node2D
## Alle Schildträger eines Kampfes (PRD Boss3_Seelenhirte, Abschnitt 9.8): je Schildträger der
## Domain eine `ShieldBearerView` aus einem Pool. Fängt einer einen Feuerball ab, spielt seine
## Ansicht `block`; stirbt er, spielt sie `death` und entfernt sich selbst (sie kommt nicht zurück
## in den Pool). Die Clips des Ritters werden einmal gebaut und geteilt. Sitzt im Ursprung der
## Arena.

var _look: ShieldBearerLook = null
var _art: SoulArt = null
var _health_bar_scene: PackedScene = null
var _frames: SpriteFrames = null
var _views: Dictionary[int, ShieldBearerView] = {}
var _pool: Array[ShieldBearerView] = []


func setup(look: ShieldBearerLook, art: SoulArt, health_bar_scene: PackedScene) -> void:
	_look = look
	_art = art
	_health_bar_scene = health_bar_scene
	_frames = SpriteFramesBuilder.build(look.get_clips(), look.frame_size)


## Hält die Ansichten den Schildträgern der Domain nach.
func sync(ability: ShieldBearerAbility, player_position: Vector2, boss_position: Vector2) -> void:
	for dead in ability.consume_deaths():
		if _views.has(dead.id):
			_views[dead.id].play_death()
			_views.erase(dead.id)
	var alive_ids: Dictionary[int, bool] = {}
	for bearer in ability.get_bearers():
		alive_ids[bearer.id] = true
		if not _views.has(bearer.id):
			_views[bearer.id] = _acquire_view()
		_views[bearer.id].show_bearer(bearer, player_position, boss_position)
	for bearer_id in ability.consume_blocks():
		if _views.has(bearer_id):
			_views[bearer_id].play_block(player_position)
	for bearer_id: int in _views.keys():
		if alive_ids.has(bearer_id):
			continue
		_release_view(bearer_id)


## Die Ansicht dieses Schildträgers (`null`, wenn es keine gibt).
func get_view(bearer_id: int) -> ShieldBearerView:
	return _views.get(bearer_id)


## Alle Ansichten zurück in den Pool (Tod des Bosses).
func clear() -> void:
	for bearer_id: int in _views.keys():
		_release_view(bearer_id)


func _release_view(bearer_id: int) -> void:
	_views[bearer_id].release()
	_pool.append(_views[bearer_id])
	_views.erase(bearer_id)


func _acquire_view() -> ShieldBearerView:
	if not _pool.is_empty():
		return _pool.pop_back()
	var view := ShieldBearerView.new()
	view.setup(_look, _frames, _art, _health_bar_scene)
	add_child(view)
	return view
