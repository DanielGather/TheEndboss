extends GutTest

# PRD_Beute_Fortschrittskette 8.1a und 8.5, Optik der Truhe im Feld: dasselbe Bild für alle Stufen
# auf `display_size_px` Höhe, darunter ein pulsierender Leuchtkreis in der Farbe der Stufe, über
# Gold eine Lichtsäule. Läuft eine Lebensdauer ab, blinkt die Truhe am Ende. Eine eingesammelte
# fliegt zum Zähler im HUD. Ohne Bild ein Ersatz in der Farbe der Stufe.

const HudScene = preload("res://src/features/dungeon/ui/dungeon_hud.tscn")

var _config: ChestPickupConfig
var _field: ChestField
var _view: ChestsView


func before_each() -> void:
	var real := load("res://src/config/loot/chests.tres") as ChestConfig
	_config = real.pickup.duplicate(true) as ChestPickupConfig
	_field = ChestField.new()
	_view = ChestsView.new()
	add_child_autofree(_view)
	_view.setup(_config, DungeonDamageNumbers.create(_view, null))


func _spawn(tier: ChestTier.Tier) -> FieldChest:
	var chest := RolledChest.create(tier, [] as Array[RolledItemDrop])
	var field_chest := _field.spawn(
		Vector2(400.0, 400.0), chest, _config.motion, LootFixture.seeded(1)
	)
	_view.sync(_field)
	return field_chest


func test_the_image_has_its_display_height_and_a_glow_in_the_tier_color() -> void:
	var field_chest := _spawn(ChestTier.Tier.SILVER)
	var display := _view.get_display(field_chest.id)

	var image := display.get_node("Image") as Sprite2D
	assert_almost_eq(image.texture.get_height() * image.scale.y, _config.display_size_px, 0.01)
	var glow := display.get_node("Glow") as Sprite2D
	var center_color := (glow.texture as GradientTexture2D).gradient.get_color(0)
	assert_eq(center_color, _config.glow_silver)
	assert_false(glow.z_as_relative, "unter den Gegnern")


func test_only_gold_gets_a_light_beam() -> void:
	var gold := _spawn(ChestTier.Tier.GOLD)
	var bronze := _spawn(ChestTier.Tier.BRONZE)

	assert_not_null(_view.get_display(gold.id).get_node_or_null("Beam"))
	assert_null(_view.get_display(bronze.id).get_node_or_null("Beam"))


func test_the_glow_pulses() -> void:
	var field_chest := _spawn(ChestTier.Tier.BRONZE)
	var glow := _view.get_display(field_chest.id).get_node("Glow") as Sprite2D
	var strengths: Array[float] = []

	for step in 8:
		_view.advance(_config.glow_pulse_period_ms / 8.0)
		strengths.append(glow.modulate.a)

	assert_almost_eq(strengths.min(), _config.glow_min_strength, 0.05)
	assert_almost_eq(strengths.max(), 1.0, 0.05)


func test_with_a_lifetime_it_blinks_near_the_end() -> void:
	_config.lifetime_s = 6.0
	var field_chest := _spawn(ChestTier.Tier.BRONZE)
	var display := _view.get_display(field_chest.id)
	var hidden_frames := 0

	for frame in 340:
		_field.advance(16.0, Vector2(2000.0, 2000.0), 1.0, _config)
		_view.sync(_field)
		if frame < 50:
			assert_true(display.visible, "vor den letzten 5 s sichtbar")
		elif not display.visible:
			hidden_frames += 1

	assert_gt(hidden_frames, 20, "blinkt")


func test_a_collected_chest_flies_to_the_counter_and_disappears() -> void:
	var hud := HudScene.instantiate() as DungeonHud
	add_child_autofree(hud)
	_view.hud = hud
	var field_chest := _spawn(ChestTier.Tier.BRONZE)
	var before := _view.get_child_count()

	_view.show_collected(field_chest)

	assert_eq(_view.get_child_count(), before + 1, "das fliegende Bild")
	await wait_seconds(_config.collect_fly_s + 0.2)
	assert_eq(_view.get_child_count(), before)


func test_without_an_image_a_fallback_in_the_tier_color() -> void:
	_config.texture = null
	_view.setup(_config, DungeonDamageNumbers.create(_view, null))

	var field_chest := _spawn(ChestTier.Tier.GOLD)

	var shapes := _view.get_display(field_chest.id).find_children(
		"*", "ChestFallbackShape", true, false
	)
	assert_eq(shapes.size(), 1)
