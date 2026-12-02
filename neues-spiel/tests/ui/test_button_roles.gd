extends GutTest

# Neu (PRD UI-Überarbeitung, Etappe 2): Jede Ansicht hat eine Hauptaktion (`PrimaryButton`,
# Smaragd), zerstörende Aktionen sind `DangerButton`, alles andere bleibt ein ruhiger Knopf ohne
# Variante. Geprüft an den Szenen selbst (`SceneState`), ohne sie zu starten.

const PRIMARY_ACTIONS: Dictionary[String, Array] = {
	"res://src/ui/pause_menu.tscn": ["ResumeButton"],
	"res://src/ui/patch_notes_dialog.tscn": ["CloseButton"],
	"res://src/features/boss_arena/boss_detail_window.tscn": ["FightButton"],
	"res://src/features/boss_arena/boss_result_screen.tscn": ["RetryButton"],
	"res://src/features/boss_arena/boss_loot_card.tscn": ["ChooseButton"],
	"res://src/features/talents/talents_screen.tscn": ["ConfirmButton"],
	"res://src/features/jewelcrafting/artwork_crafted_popup.tscn": ["CloseButton"],
	"res://src/features/jewelcrafting/jewelcrafting_recipe_detail.tscn": ["CraftButton"],
	"res://src/features/smithing/smithing_recipe_detail.tscn": ["CraftButton"],
	"res://src/features/smelting/smelting_recipe_detail.tscn": ["CraftButton"],
	"res://src/features/inventory_grid/upgrade_panel.tscn": ["UpgradeButton"],
	"res://src/features/inventory_window/smelter_window_content.tscn": ["SmeltAllButton"],
	"res://src/features/inventory_window/forge_window_content.tscn": ["ForgeButton"],
	"res://src/features/inventory_window/jeweler_window_content.tscn": ["CraftButton"],
	"res://src/features/inventory_window/bag_window_content.tscn":
	["MergeAllButton", "CollectButton"],
	"res://src/features/dungeon/panel/dungeon_bar.tscn": ["EnterButton"],
	"res://src/features/dungeon/ui/dungeon_result_screen.tscn": ["NextTierButton", "RetryButton"],
	"res://src/features/dungeon/ui/endless_offer_overlay.tscn": ["ContinueButton"],
	"res://src/features/relic_imprint/relic_imprint_panel.tscn": ["ImprintButton"],
	"res://src/features/main/load_failure_dialog.tscn": ["StartOverButton"],
	"res://src/features/settings/settings_window.tscn": ["CloseButton"],
}

const DANGER_ACTIONS: Dictionary[String, Array] = {
	"res://src/features/inventory_grid/upgrade_panel.tscn":
	["DestroyButton", "ConfirmDestroyButton"],
	"res://src/features/profile/reset_progress_button.tscn": ["ResetButton", "ConfirmButton"],
	# PRD GUI-Untermenüs P13: Überprägen und Leeren zerstören ein Relikt.
	"res://src/features/relic_imprint/relic_imprint_panel.tscn": ["ConfirmButton"],
}

## Knöpfe, die ruhig bleiben sollen, obwohl sie früher grün waren.
const CALM_BUTTONS: Dictionary[String, Array] = {
	"res://src/features/dungeon/panel/dungeon_detail_window.tscn": ["RulesButton"],
	"res://src/features/inventory_grid/upgrade_panel.tscn": ["CancelDestroyButton"],
	"res://src/features/inventory_window/smelter_window_content.tscn":
	["FillButton", "EmptyButton", "SmeltOneButton"],
	"res://src/features/inventory_window/forge_window_content.tscn":
	["PickRecipeButton", "FillButton", "EmptyButton"],
	"res://src/features/inventory_window/jeweler_window_content.tscn":
	["PickRecipeButton", "FillButton", "EmptyButton"],
	"res://src/features/dungeon/ui/level_up_overlay.tscn": ["RerollButton"],
	"res://src/features/profile/reset_progress_button.tscn": ["CancelButton"],
	"res://src/features/settings/settings_window.tscn": ["MutedCheck"],
}


## Die Theme-Variante dieses Knotens, wie die Szene sie setzt (leer = keine).
func _variation_of(scene_path: String, node_name: String) -> String:
	var state := (load(scene_path) as PackedScene).get_state()
	for node_index in state.get_node_count():
		if state.get_node_name(node_index) != node_name:
			continue
		for property_index in state.get_node_property_count(node_index):
			if state.get_node_property_name(node_index, property_index) == &"theme_type_variation":
				return str(state.get_node_property_value(node_index, property_index))
		return ""
	fail_test("Kein Knoten %s in %s" % [node_name, scene_path])
	return ""


func _assert_variation(buttons: Dictionary[String, Array], expected: String) -> void:
	for scene_path in buttons:
		for node_name: String in buttons[scene_path]:
			assert_eq(
				_variation_of(scene_path, node_name), expected, "%s in %s" % [node_name, scene_path]
			)


func test_the_main_action_of_each_view_is_a_primary_button() -> void:
	_assert_variation(PRIMARY_ACTIONS, "PrimaryButton")


func test_destructive_actions_are_danger_buttons() -> void:
	_assert_variation(DANGER_ACTIONS, "DangerButton")


func test_other_buttons_stay_calm() -> void:
	_assert_variation(CALM_BUTTONS, "")
