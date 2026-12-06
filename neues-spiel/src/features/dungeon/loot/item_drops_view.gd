class_name ItemDropsView
extends Node2D
## Die gedroppten Items am Boden (`acquireDisplay` und `update` in ItemDropController.ts in
## TheIdle): je Item ein `Sprite2D` mit seinem Bild aus der `ItemIconConfig` (über `icon_ref` des
## Items), mit `sprite_scale` der `ItemDropLootConfig`; ein Item ohne Bild bekommt den Ersatzkreis.
## Lage und Größe sagt die Domain (`ItemDropField`). Abgleich je Frame über die Nummer.
## Gefundene Ausrüstung (auch ein Stab) ab der Qualität der `LootGlowConfig` liegt auf einem Schein
## in der Farbe ihrer Qualität (`LootGlow`, PRD Item-Affixe 4.7), unter dem Bild.

## Die Bilder der Items.
@export var icon_config: ItemIconConfig

## Größe, Ersatzkreis und Bewegung der Items (aus der `DungeonConfig` des Laufs, setzt die Welt).
var config: ItemDropLootConfig = null
## Die Items des Spiels (für `icon_ref`); setzt die Welt.
var game_content: GameContent = null

var _displays: Dictionary[int, Node2D] = {}
var _base_scales: Dictionary[int, float] = {}
var _glows: Dictionary[int, LootGlow] = {}


func sync(field: ItemDropField, player_position: Vector2) -> void:
	var seen: Dictionary[int, bool] = {}
	for item in field.get_drops():
		seen[item.id] = true
		var display: Node2D = _displays.get(item.id)
		if display == null:
			_create_glow(item.id, item.drop)
			display = _create_display(item.id, item.drop.item_id)
		display.position = item.pickup.get_display_position()
		var scale_factor := item.pickup.get_scale_factor(player_position, config.motion)
		display.scale = Vector2.ONE * _base_scales[item.id] * scale_factor
		if _glows.has(item.id):
			_glows[item.id].follow(display.position, scale_factor)
	for item_id: int in _displays.keys():
		if not seen.has(item_id):
			_displays[item_id].queue_free()
			_displays.erase(item_id)
			_base_scales.erase(item_id)
			if _glows.has(item_id):
				_glows[item_id].queue_free()
				_glows.erase(item_id)


func get_display_count() -> int:
	return _displays.size()


## Die Anzeige des Items mit dieser Nummer (`Sprite2D` oder Ersatzkreis), oder `null`.
func get_display(item_id: int) -> Node2D:
	return _displays.get(item_id)


## Der Schein unter dem Fund mit dieser Nummer, oder `null` (kein Fund, Normal, keine Ausrüstung).
func get_glow(item_id: int) -> LootGlow:
	return _glows.get(item_id)


## Ein Schein unter gefundener Ausrüstung ab der Qualität der Config, in ihrer Farbe. Vor dem Bild
## eingehängt, damit er darunter liegt.
func _create_glow(pickup_id: int, rolled_drop: RolledItemDrop) -> void:
	if rolled_drop.gear == null or config.glow == null:
		return
	if not config.glow.glows(rolled_drop.gear.quality):
		return
	var quality := game_content.quality_config.get_tier_def(rolled_drop.gear.quality)
	if quality == null:
		return
	var glow := LootGlow.new()
	glow.setup(quality.color, config.glow, InterfaceService.is_motion_reduced())
	add_child(glow)
	_glows[pickup_id] = glow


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
