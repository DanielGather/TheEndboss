extends GutTest

# Portiert aus RecipeList.tsx (TheIdle, ein Listeneintrag), ohne TS-Test (die Referenz hat keinen
# dafür): Symbol, Name und rechts "×Menge" im Besitz (bei 0 gedämpft). Ein gesperrtes
# Rezept nennt unter dem Namen seinen Grund (statt "Lvl N": Die Stationen haben seit dem 06.12.2026
# kein Level mehr) und ist abgeblendet (`opacity: 0.55`, hier
# `RecipeUiConfig.locked_entry_opacity`), das gewählte hat den "gedrückten" Rahmen. Ein Klick meldet
# die Rezept-ID. Der Eintrag zeigt nur, was er bekommt: Er kennt weder den `GameState` noch den
# Inhalt.

const RecipeListEntryScene = preload("res://src/ui/recipe_list_entry.tscn")
const LOCK_TEXT := "Schaffe Krypta Stufe 1"

var game_content: GameContent
var entry: RecipeListEntry


func before_all() -> void:
	game_content = load("res://src/config/game_content.tres") as GameContent


func before_each() -> void:
	entry = add_child_autofree(RecipeListEntryScene.instantiate()) as RecipeListEntry
	watch_signals(entry)


func _show(
	recipe_id: String, is_locked: bool = false, owned_quantity: int = 0, is_selected: bool = false
) -> void:
	var recipe := game_content.get_smelting_recipe(recipe_id)
	var output_item := game_content.get_item(recipe.output_item_id)
	var lock_text := LOCK_TEXT if is_locked else ""
	entry.show_recipe(recipe, output_item, lock_text, owned_quantity, is_selected)


func _label(node_name: String) -> Label:
	return entry.get_node("%" + node_name) as Label


func test_it_shows_name_and_owned_quantity_and_no_second_line_for_a_free_recipe() -> void:
	_show("smelt_ingot_iron", false, 3)

	assert_eq(_label("NameLabel").text, "Eisenbarren")
	assert_false(_label("LockLabel").visible)
	assert_eq(_label("OwnedLabel").text, "×3")


func test_a_locked_recipe_names_its_reason_under_the_name() -> void:
	_show("smelt_ingot_iron", true)

	assert_true(_label("LockLabel").visible)
	assert_eq(_label("LockLabel").text, LOCK_TEXT)


func test_none_owned_is_shown_dimmed() -> void:
	_show("smelt_ingot_copper", false, 0)

	assert_eq(_label("OwnedLabel").text, "×0")
	assert_eq(_label("OwnedLabel").theme_type_variation, &"DimLabel")


func test_some_owned_is_shown_in_the_normal_color() -> void:
	_show("smelt_ingot_copper", false, 2)

	assert_eq(_label("OwnedLabel").theme_type_variation, &"")


func test_the_dimming_goes_away_when_something_is_owned_later() -> void:
	_show("smelt_ingot_copper", false, 0)
	_show("smelt_ingot_copper", false, 5)

	assert_eq(_label("OwnedLabel").theme_type_variation, &"")


func test_a_locked_recipe_is_faded_by_the_configured_opacity() -> void:
	_show("smelt_ingot_mithril", true)

	# `.recipe-list__entry--locked { opacity: 0.55 }`
	assert_almost_eq(entry.modulate.a, 0.55, 0.0001)


func test_an_unlocked_recipe_is_fully_visible() -> void:
	_show("smelt_ingot_copper", false)

	assert_eq(entry.modulate.a, 1.0)


func test_the_fade_and_the_reason_are_undone_when_the_recipe_is_unlocked() -> void:
	_show("smelt_ingot_mithril", true)
	_show("smelt_ingot_mithril", false)

	assert_eq(entry.modulate.a, 1.0)
	assert_false(_label("LockLabel").visible)


func test_the_chosen_recipe_is_marked() -> void:
	_show("smelt_ingot_copper", false, 0, true)

	assert_true((entry.get_node("%Frame") as Button).button_pressed)


func test_a_recipe_that_is_not_chosen_is_not_marked() -> void:
	_show("smelt_ingot_copper", false, 0, true)
	_show("smelt_ingot_copper", false, 0, false)

	assert_false((entry.get_node("%Frame") as Button).button_pressed)


func test_a_click_reports_the_recipe_id() -> void:
	_show("smelt_ingot_iron")

	(entry.get_node("%Frame") as Button).pressed.emit()

	assert_signal_emitted_with_parameters(entry, "recipe_chosen", ["smelt_ingot_iron"])


func test_the_icon_shows_the_output_item() -> void:
	_show("smelt_ingot_copper")

	var recipe_icon := entry.get_node("%RecipeIcon") as RecipeIcon
	var picture := recipe_icon.get_node("%Icon").get_node("%Picture") as TextureRect
	assert_eq(picture.texture.resource_path, "res://assets/items/copper_ingot.png")


func test_the_content_does_not_swallow_clicks_meant_for_the_button() -> void:
	for node_name: String in ["NameLabel", "LockLabel", "OwnedLabel"]:
		assert_eq(_label(node_name).mouse_filter, Control.MOUSE_FILTER_IGNORE, node_name)
	assert_eq((entry.get_node("%Content") as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE)
