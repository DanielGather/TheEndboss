class_name ChestsView
extends Node2D
## Die Truhen im Feld (PRD_Beute_Fortschrittskette 8.1a, wie `ItemDropsView`): je Truhe ein Bild
## (`ChestPickupConfig.texture`, ohne Bild ein Ersatz in der Farbe der Stufe), auf
## `display_size_px` Höhe. Lage sagt die Domain (`ChestField`), Abgleich je Frame über die Nummer.
## Beim Fallen steht „Truhe!“ in der Farbe der Stufe über dem Elite, eine abgelaufene Truhe meldet
## „Truhe verloren“.

var _config: ChestPickupConfig
var _numbers: DungeonDamageNumbers
var _displays: Dictionary[int, Node2D] = {}


func setup(config: ChestPickupConfig, numbers: DungeonDamageNumbers) -> void:
	_config = config
	_numbers = numbers


func sync(field: ChestField) -> void:
	var seen: Dictionary[int, bool] = {}
	for field_chest in field.get_chests():
		seen[field_chest.id] = true
		var display: Node2D = _displays.get(field_chest.id)
		if display == null:
			display = _create_display(field_chest)
		display.position = field_chest.get_display_position()
	for chest_id: int in _displays.keys():
		if not seen.has(chest_id):
			_displays[chest_id].queue_free()
			_displays.erase(chest_id)


## Eine Truhe ist gefallen: „Truhe!“ in der Farbe ihrer Stufe.
func show_drop(field_chest: FieldChest) -> void:
	_numbers.show_colored_hint(
		field_chest.get_display_position(),
		_config.drop_text,
		_config.get_glow_color(field_chest.chest.tier)
	)


## Eine Truhe ist abgelaufen.
func show_lost(field_chest: FieldChest) -> void:
	_numbers.show_hint(field_chest.get_display_position(), _config.lost_text)


## Die Anzeige der Truhe mit dieser Nummer, oder `null`.
func get_display(chest_id: int) -> Node2D:
	return _displays.get(chest_id)


func _create_display(field_chest: FieldChest) -> Node2D:
	var display: Node2D = null
	if _config.texture != null:
		var sprite := Sprite2D.new()
		sprite.texture = _config.texture
		sprite.scale = Vector2.ONE * _config.display_size_px / _config.texture.get_height()
		display = sprite
	else:
		var fallback := ChestFallbackShape.new()
		fallback.setup(_config.display_size_px, _config.get_glow_color(field_chest.chest.tier))
		display = fallback
	add_child(display)
	_displays[field_chest.id] = display
	return display
