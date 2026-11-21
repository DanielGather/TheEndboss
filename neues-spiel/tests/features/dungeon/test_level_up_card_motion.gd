extends GutTest

# Neu (PRD UI-Überarbeitung 5.7, Etappe 11): Level-up-Karten heben sich bei Hover und Fokus leicht
# an (`UiMotion.hover`, um ihre Mitte); das Einfliegen legendärer Karten entfällt mit „Animationen
# reduzieren“.

const OverlayScene = preload("res://src/features/dungeon/ui/level_up_overlay.tscn")
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _ui_config: DungeonUiConfig


func before_each() -> void:
	_ui_config = (
		(load("res://src/config/dungeon/dungeon_ui_config.tres") as DungeonUiConfig).duplicate()
	)


func after_each() -> void:
	get_tree().paused = false


func _build_overlay() -> LevelUpOverlay:
	var overlay := OverlayScene.instantiate() as LevelUpOverlay
	overlay.ui_config = _ui_config
	add_child_autofree(overlay)
	return overlay


func _option(option_id: String, rarity: UpgradeRarity.Rarity) -> AbilityUpgradeOption:
	var option := UpgradeRollFixture.option(option_id, rarity)
	option.label = "Name %s" % option_id
	return option


func _three_rarities() -> Array[AbilityUpgradeOption]:
	return [
		_option("legendary", UpgradeRarity.Rarity.LEGENDARY),
		_option("rare", UpgradeRarity.Rarity.RARE),
		_option("common", UpgradeRarity.Rarity.COMMON),
	]


func test_with_reduced_motion_the_legendary_card_is_there_at_once() -> void:
	# PRD UI-Überarbeitung (Etappe 11): "Animationen reduzieren" gilt auch für die Level-up-Karten.
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))
	var overlay := _build_overlay()

	overlay.show_choices(_three_rarities(), 5)

	assert_eq(overlay.get_cards()[0].modulate.a, 1.0)
	assert_eq(overlay.get_cards()[0].scale, Vector2.ONE)
	InterfaceService.setup(InterfaceService.interface_config)


func test_hovering_a_card_lifts_it() -> void:
	# PRD UI-Überarbeitung 5.7 (Etappe 11): Hover hebt die Karte leicht an.
	var overlay := _build_overlay()
	# Im Spiel ist der Baum beim Level-up pausiert (das Overlay läuft nur dann); hier läuft er.
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.show_choices(_three_rarities(), 5)
	var card := overlay.get_cards()[2]
	# Während der Eingabesperre ordnet das Overlay neu (Container setzen den Maßstab zurück); die
	# Karten sind dann ohnehin nicht wählbar.
	await wait_seconds(_ui_config.level_up_input_lock_ms / 1000.0 + 0.1)

	card.get_button().mouse_entered.emit()
	await wait_seconds(InterfaceService.get_motion().tile_hover_duration_s + 0.1)

	assert_almost_eq(card.scale.x, InterfaceService.get_motion().tile_hover_scale, 0.001)
	assert_eq(card.pivot_offset_ratio, Vector2(0.5, 0.5))
