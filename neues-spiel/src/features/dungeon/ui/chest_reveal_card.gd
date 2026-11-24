class_name ChestRevealCard
extends VBoxContainer
## Eine Truhe im Ergebnisfenster (PRD_Beute_Fortschrittskette 8.3): das Bild groß, dahinter ein
## Leuchten in der Farbe ihrer Stufe, darunter ihr Inhalt (wie die Beuteliste), erst sichtbar, wenn
## sie geöffnet ist. Das Wackeln und Aufspringen hängt `append_reveal` an den Ablauf der Reihe.

var _image: TextureRect
var _contents: LootListView
var _is_open: bool = false
var _tier: ChestTier.Tier = ChestTier.Tier.BRONZE
var _feedback: LootFeedbackConfig


## Baut die Truhe auf. Ohne Bild bleibt nur das Leuchten in der Farbe der Stufe.
func setup(
	chest: RolledChest,
	config: ChestConfig,
	game_content: GameContent,
	item_icon_scene: PackedScene,
	entry_format: String
) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_BEGIN
	var stage := CenterContainer.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	var glow := TextureRect.new()
	glow.name = "Glow"
	glow.texture = GlowTexture.build(config.pickup.get_glow_color(chest.tier))
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.custom_minimum_size = Vector2.ONE * config.reveal.glow_radius_px * 2.0
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(glow)
	_image = TextureRect.new()
	_image.name = "Image"
	_image.texture = config.reveal.texture
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.custom_minimum_size = Vector2.ONE * config.reveal.image_size_px
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_image)
	_contents = LootListView.new()
	_contents.name = "Contents"
	_contents.item_icon_scene = item_icon_scene
	_contents.visible = false
	add_child(_contents)
	var rare_ids: Dictionary[String, bool] = {}
	for content in chest.contents:
		if content.is_rare:
			rare_ids[content.item_id] = true
	_feedback = game_content.loot_feedback
	_contents.show_loot(
		_to_loot(chest.contents),
		game_content,
		config.reveal.content_icon_size_px,
		entry_format,
		rare_ids,
		_feedback.rare_color
	)
	if chest.gold_amount > 0:
		_contents.add_gold(
			chest.gold_amount, config.gold.gold_ui, config.reveal.content_icon_size_px
		)
	_tier = chest.tier


## Hängt an `reveal` an: wackeln (`shake_s`, Gold `gold_shake_s`), aufspringen (`open_s`), öffnen.
func append_reveal(reveal: Tween, config: ChestRevealConfig) -> void:
	var shake_s := config.gold_shake_s if _tier == ChestTier.Tier.GOLD else config.shake_s
	reveal.tween_callback(_center_pivot)
	var swing_count := maxi(1, roundi(shake_s / config.shake_swing_s))
	for swing in swing_count:
		var angle := config.shake_angle_deg * (1.0 if swing % 2 == 0 else -1.0)
		reveal.tween_property(_image, "rotation_degrees", angle, shake_s / swing_count)
	reveal.tween_property(_image, "rotation_degrees", 0.0, config.shake_swing_s)
	reveal.tween_property(_image, "scale", Vector2.ONE * config.open_scale, config.open_s / 2.0)
	reveal.tween_property(_image, "scale", Vector2.ONE, config.open_s / 2.0)
	reveal.tween_callback(_open_audibly)


## Öffnet sofort: Bild in Ruhe, Inhalt sichtbar.
func open() -> void:
	_is_open = true
	_image.rotation_degrees = 0.0
	_image.scale = Vector2.ONE
	_contents.visible = true


func is_open() -> bool:
	return _is_open


## Die Zeilen des Inhalts (Menge und Name).
func get_content_texts() -> Array[String]:
	return _contents.get_texts()


## Das Aufspringen im Ablauf: hörbar (`CHEST_OPEN`), dann offen; seltener Inhalt blitzt mit dem
## Klang seltener Beute auf.
func _open_audibly() -> void:
	AudioService.play(SoundEvent.Id.CHEST_OPEN)
	open()
	if has_rare_content():
		AudioService.play(SoundEvent.Id.RARE_DROP)
		flash_rare_content()


## Hat die Truhe seltenen Inhalt?
func has_rare_content() -> bool:
	return not _contents.get_rare_rows().is_empty()


## Die seltenen Zeilen blitzen hell auf und werden in `rare_flash_s` wieder normal.
func flash_rare_content() -> void:
	for row in _contents.get_rare_rows():
		row.modulate = Color(2.0, 2.0, 2.0)
		var flash := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		flash.tween_property(row, "modulate", Color.WHITE, _feedback.rare_flash_s)


func _center_pivot() -> void:
	_image.pivot_offset = _image.size / 2.0


static func _to_loot(contents: Array[RolledItemDrop]) -> Dictionary[String, int]:
	var loot: Dictionary[String, int] = {}
	for content in contents:
		loot[content.item_id] = loot.get(content.item_id, 0) + content.quantity
	return loot
