class_name ItemDropsView
extends Node2D
## Die gedroppten Items am Boden (`acquireDisplay` und `update` in ItemDropController.ts in
## TheIdle): je Item ein `Sprite2D` mit seinem Bild aus der `ItemIconConfig` (über `icon_ref` des
## Items), mit `sprite_scale` der `ItemDropLootConfig`; ein Item ohne Bild bekommt den Ersatzkreis.
## Lage und Größe sagt die Domain (`ItemDropField`). Abgleich je Frame über die Nummer.

## Die Bilder der Items.
@export var icon_config: ItemIconConfig

## Größe, Ersatzkreis und Bewegung der Items (aus der `DungeonConfig` des Laufs, setzt die Welt).
var config: ItemDropLootConfig = null
## Die Items des Spiels (für `icon_ref`); setzt die Welt.
var game_content: GameContent = null

var _displays: Dictionary[int, Node2D] = {}
var _base_scales: Dictionary[int, float] = {}


func sync(field: ItemDropField, player_position: Vector2) -> void:
	var seen: Dictionary[int, bool] = {}
	for item in field.get_drops():
		seen[item.id] = true
		var display: Node2D = _displays.get(item.id)
		if display == null:
			display = _create_display(item.id, item.drop.item_id)
		display.position = item.pickup.get_display_position()
		var scale_factor := item.pickup.get_scale_factor(player_position, config.motion)
		display.scale = Vector2.ONE * _base_scales[item.id] * scale_factor
	for item_id: int in _displays.keys():
		if not seen.has(item_id):
			_displays[item_id].queue_free()
			_displays.erase(item_id)
			_base_scales.erase(item_id)


func get_display_count() -> int:
	return _displays.size()


## Die Anzeige des Items mit dieser Nummer (`Sprite2D` oder Ersatzkreis), oder `null`.
func get_display(item_id: int) -> Node2D:
	return _displays.get(item_id)


func _create_display(pickup_id: int, item_id: String) -> Node2D:
	var texture := _find_texture(item_id)
	var display: Node2D = null
	if texture != null:
		var sprite := Sprite2D.new()
		sprite.texture = texture
		display = sprite
		_base_scales[pickup_id] = config.sprite_scale
		if game_content.get_item(item_id) is GridEquipmentItemDef:
			var longer_edge := maxf(texture.get_width(), texture.get_height())
			_base_scales[pickup_id] = config.gear_sprite_size_px / longer_edge
	else:
		var circle := LootFallbackCircle.new()
		circle.setup(config.fallback_radius_px, config.fallback_color)
		display = circle
		_base_scales[pickup_id] = 1.0
	add_child(display)
	_displays[pickup_id] = display
	return display


func _find_texture(item_id: String) -> Texture2D:
	var item_def := game_content.get_item(item_id)
	if item_def == null:
		return null
	return icon_config.get_texture(item_def.icon_ref)
