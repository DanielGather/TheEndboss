extends GutTest
## Gefundene Ausrüstung leuchtet am Boden in der Farbe ihrer Qualität (PRD Item-Affixe 4.7, Etappe
## 10): ein Schein (`LootGlow`, Shader) unter dem Bild. Normal leuchtet nicht (NOTES). Ein Stab hat
## keine Würfe, leuchtet aber mit seiner Qualität. Mit „Animationen reduzieren“ pulsiert der Schein
## nicht. Werte aus `dungeon_config.tres` (`item_drop.glow`), Farben aus `quality_config.tres`.

const DUNGEON_CONFIG_PATH: String = "res://src/config/dungeon/dungeon_config.tres"
const ICON_CONFIG_PATH: String = "res://src/config/item_icon_config.tres"

var _game_content: GameContent
var _config: ItemDropLootConfig
var _was_motion_reduced: bool = false


func before_all() -> void:
	_game_content = SaveFixture.load_content()
	_config = (load(DUNGEON_CONFIG_PATH) as DungeonConfig).item_drop


func before_each() -> void:
	_was_motion_reduced = InterfaceService.is_motion_reduced()


func after_each() -> void:
	_set_motion_reduced(_was_motion_reduced)


func _set_motion_reduced(is_reduced: bool) -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(is_reduced))


func _view() -> ItemDropsView:
	var view := ItemDropsView.new()
	view.icon_config = load(ICON_CONFIG_PATH) as ItemIconConfig
	view.config = _config
	view.game_content = _game_content
	return add_child_autofree(view) as ItemDropsView


## Ein Feld mit einem Fund dieses Items in dieser Qualität; gibt die Nummer des Fundes zurück.
func _drop(view: ItemDropsView, item_id: String, quality: ItemQuality.Tier) -> int:
	var field := ItemDropField.new()
	var affixes: ItemAffixes = null
	if not _game_content.get_item(item_id) is StaffItemDef:
		affixes = SaveFixture.hat_values()
	var gear := GearDrop.create(item_id, quality, "", affixes)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	field.spawn(Vector2(100.0, 100.0), RolledItemDrop.create_gear(gear), _config, rng)
	view.sync(field, Vector2(900.0, 900.0))
	return field.get_drops()[0].id


func _quality_color(quality: ItemQuality.Tier) -> Color:
	return _game_content.quality_config.get_tier_def(quality).color


func test_a_fine_piece_glows_in_the_colour_of_its_quality() -> void:
	var view := _view()

	var drop_id := _drop(view, "gear_head", ItemQuality.Tier.FINE)

	var glow := view.get_glow(drop_id)
	assert_not_null(glow, "Erlesen leuchtet")
	if glow == null:
		return
	assert_eq(glow.get_color(), _quality_color(ItemQuality.Tier.FINE))
	assert_true(glow.material is ShaderMaterial, "Shader statt Umfärben")
	assert_almost_eq(glow.get_radius_px(), _config.glow.radius_px, 0.001)
	assert_lt(glow.get_index(), view.get_display(drop_id).get_index(), "unter dem Bild")


func test_a_normal_piece_does_not_glow() -> void:
	var view := _view()

	var drop_id := _drop(view, "gear_head", ItemQuality.Tier.NORMAL)

	assert_null(view.get_glow(drop_id))
	assert_not_null(view.get_display(drop_id), "das Bild liegt trotzdem da")


func test_a_staff_glows_with_its_quality() -> void:
	var view := _view()

	var drop_id := _drop(view, "copper_staff", ItemQuality.Tier.GOOD)

	assert_not_null(view.get_glow(drop_id))
	assert_eq(view.get_glow(drop_id).get_color(), _quality_color(ItemQuality.Tier.GOOD))


func test_the_glow_follows_its_drop_and_leaves_with_it() -> void:
	var view := _view()
	var drop_id := _drop(view, "gear_head", ItemQuality.Tier.MASTERWORK)

	assert_eq(view.get_glow(drop_id).position, view.get_display(drop_id).position)

	view.sync(ItemDropField.new(), Vector2.ZERO)

	assert_null(view.get_glow(drop_id))


func test_the_glow_pulses_unless_motion_is_reduced() -> void:
	_set_motion_reduced(false)
	var pulsing := _view()
	var pulsing_id := _drop(pulsing, "gear_head", ItemQuality.Tier.ARTWORK)
	assert_eq(pulsing.get_glow(pulsing_id).get_pulse_amount(), _config.glow.pulse_amount)

	_set_motion_reduced(true)
	var calm := _view()
	var calm_id := _drop(calm, "gear_head", ItemQuality.Tier.ARTWORK)
	assert_eq(calm.get_glow(calm_id).get_pulse_amount(), 0.0)
