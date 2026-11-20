class_name ChestsView
extends Node2D
## Die Truhen im Feld (PRD_Beute_Fortschrittskette 8.1a, wie `ItemDropsView`): je Truhe ein Bild
## (`ChestPickupConfig.texture`, ohne Bild ein Ersatz in der Farbe der Stufe) auf
## `display_size_px` Höhe, darunter ein pulsierender Leuchtkreis in der Farbe der Stufe (additiv,
## unter den Gegnern), über Gold eine schmale Lichtsäule. Läuft eine Lebensdauer ab, blinkt die
## Truhe in den letzten `blink_last_s` immer schneller. Lage sagt die Domain (`ChestField`),
## Abgleich je Frame über die Nummer.
##
## Beim Fallen steht „Truhe!“ in der Farbe der Stufe über dem Elite; eine eingesammelte Truhe fliegt
## zum Zähler im HUD (`hud`), eine abgelaufene meldet „Truhe verloren“.

## Das HUD des Laufs (Ziel der eingesammelten Truhen). Ohne HUD fliegt nichts.
@export var hud: DungeonHud

var _config: ChestPickupConfig
var _numbers: DungeonDamageNumbers
var _displays: Dictionary[int, Node2D] = {}
var _glows: Dictionary[int, Sprite2D] = {}
var _glow_textures: Dictionary[ChestTier.Tier, Texture2D] = {}
var _additive: CanvasItemMaterial = CanvasItemMaterial.new()
var _time_ms: float = 0.0


func setup(config: ChestPickupConfig, numbers: DungeonDamageNumbers) -> void:
	_config = config
	_numbers = numbers
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for tier: ChestTier.Tier in ChestTier.Tier.values():
		_glow_textures[tier] = GlowTexture.build(config.get_glow_color(tier))


func _process(delta: float) -> void:
	advance(delta * 1000.0)


## Der Puls des Leuchtens (Optik, deshalb das echte Delta der Engine).
func advance(delta_ms: float) -> void:
	_time_ms += delta_ms
	var wave := (sin(_time_ms / _config.glow_pulse_period_ms * TAU) + 1.0) / 2.0
	for glow: Sprite2D in _glows.values():
		glow.modulate.a = lerpf(_config.glow_min_strength, 1.0, wave)


func sync(field: ChestField) -> void:
	var seen: Dictionary[int, bool] = {}
	for field_chest in field.get_chests():
		seen[field_chest.id] = true
		var display: Node2D = _displays.get(field_chest.id)
		if display == null:
			display = _create_display(field_chest)
		display.position = field_chest.get_display_position()
		display.visible = _is_blink_on(field_chest.get_remaining_s(_config.lifetime_s))
	for chest_id: int in _displays.keys():
		if not seen.has(chest_id):
			_displays[chest_id].queue_free()
			_displays.erase(chest_id)
			_glows.erase(chest_id)


## Eine Truhe ist gefallen: „Truhe!“ in der Farbe ihrer Stufe.
func show_drop(field_chest: FieldChest) -> void:
	AudioService.play(SoundEvent.Id.CHEST_DROP)
	_numbers.show_colored_hint(
		field_chest.get_display_position(),
		_config.drop_text,
		_config.get_glow_color(field_chest.chest.tier)
	)


## Eine Truhe ist eingesammelt: Ihr Bild fliegt in `collect_fly_s` zum Zähler oben und wird dabei
## kleiner. Das Ziel wird in jedem Schritt neu gelesen (der Zähler erscheint erst mit der ersten
## Truhe).
func show_collected(field_chest: FieldChest) -> void:
	AudioService.play(SoundEvent.Id.CHEST_COLLECT)
	if hud == null or _config.collect_fly_s <= 0.0:
		return
	var flyer := _create_image(field_chest.chest.tier)
	flyer.position = field_chest.get_display_position()
	add_child(flyer)
	var start := flyer.position
	var start_scale := flyer.scale
	var fly := create_tween()
	fly.tween_method(
		func(progress: float) -> void:
			flyer.position = start.lerp(_get_counter_position(), progress)
			flyer.scale = start_scale * lerpf(1.0, _config.collect_fly_end_scale, progress),
		0.0,
		1.0,
		_config.collect_fly_s
	)
	fly.tween_callback(flyer.queue_free)


## Eine Truhe ist abgelaufen.
func show_lost(field_chest: FieldChest) -> void:
	_numbers.show_hint(field_chest.get_display_position(), _config.lost_text)


## Die Anzeige der Truhe mit dieser Nummer (Leuchten, Säule und Bild als Kinder), oder `null`.
func get_display(chest_id: int) -> Node2D:
	return _displays.get(chest_id)


## Blinkt die Truhe gerade sichtbar? Erst in den letzten `blink_last_s` der Lebensdauer, dann immer
## schneller (ohne Lebensdauer ist `remaining_s` unendlich: immer sichtbar).
func _is_blink_on(remaining_s: float) -> bool:
	if remaining_s >= _config.blink_last_s or _config.blink_last_s <= 0.0:
		return true
	var period := lerpf(
		_config.blink_fastest_s, _config.blink_slowest_s, remaining_s / _config.blink_last_s
	)
	return int(remaining_s / period) % 2 == 0


func _create_display(field_chest: FieldChest) -> Node2D:
	var tier := field_chest.chest.tier
	var display := Node2D.new()
	var glow := Sprite2D.new()
	glow.name = "Glow"
	glow.texture = _glow_textures[tier]
	glow.scale = Vector2.ONE * GlowTexture.get_scale_for_radius(_config.glow_radius_px)
	glow.material = _additive
	glow.z_as_relative = false
	glow.z_index = -400
	display.add_child(glow)
	if tier == ChestTier.Tier.GOLD and _config.gold_light_beam:
		display.add_child(_create_beam())
	display.add_child(_create_image(tier))
	add_child(display)
	_displays[field_chest.id] = display
	_glows[field_chest.id] = glow
	return display


## Das Bild der Truhe auf `display_size_px` Höhe, ohne Bild der Ersatz in der Farbe der Stufe.
func _create_image(tier: ChestTier.Tier) -> Node2D:
	if _config.texture == null:
		var fallback := ChestFallbackShape.new()
		fallback.setup(_config.display_size_px, _config.get_glow_color(tier))
		return fallback
	var sprite := Sprite2D.new()
	sprite.name = "Image"
	sprite.texture = _config.texture
	sprite.scale = Vector2.ONE * _config.display_size_px / _config.texture.get_height()
	return sprite


## Die Lichtsäule über einer Gold-Truhe: unten in Goldfarbe mit `beam_alpha`, nach oben
## durchsichtig.
func _create_beam() -> Sprite2D:
	var bottom := _config.glow_gold
	bottom.a = _config.beam_alpha
	var top := bottom
	top.a = 0.0
	var gradient := Gradient.new()
	gradient.set_color(0, bottom)
	gradient.set_color(1, top)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 1.0)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = maxi(1, roundi(_config.beam_width_px))
	texture.height = maxi(1, roundi(_config.beam_height_px))
	var beam := Sprite2D.new()
	beam.name = "Beam"
	beam.texture = texture
	beam.material = _additive
	beam.offset = Vector2(0.0, -_config.beam_height_px / 2.0)
	return beam


## Die Mitte des Truhen-Zählers im HUD, umgerechnet in die Lage dieser Ansicht.
func _get_counter_position() -> Vector2:
	var counter := hud.get_chest_counter()
	var screen_position := counter.get_global_transform_with_canvas() * (counter.size / 2.0)
	return get_global_transform_with_canvas().affine_inverse() * screen_position
