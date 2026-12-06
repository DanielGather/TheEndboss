extends GutTest

# Portiert aus RecipeList.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): linke Spalte
# der Rezept-Fenster, alle Rezepte mit Symbol und Name; ein Klick wählt das Rezept. Statt des
# Levels der Referenz sperrt die Freischaltung des Rezepts (Daniel, 06.12.2026): Die Liste bekommt
# je gesperrtem Rezept seinen Grund und zeigt ihn unter dem Namen. Rechts steht
# die Menge des Ergebnis-Items im Besitz (fehlend = 0), ein Rezept mit unbekanntem Ergebnis-Item
# wird übersprungen (`if (!outputItem) return null`). Die Liste zeigt nur, was sie bekommt.
#
# Echte Rezepte: Kupferbarren (frei), Eisenbarren (ab Krypta Stufe 1), Mithril-Barren (noch
# gesperrt); die Gründe hier sind die Texte, die das Fenster vom `GameState` bekäme.

const IRON_LOCK := "Schaffe Krypta Stufe 1"
const MITHRIL_LOCK := "Noch nicht verfügbar."

const RecipeListScene = preload("res://src/ui/recipe_list.tscn")

var game_content: GameContent
var recipe_list: RecipeList


func before_all() -> void:
	game_content = load("res://src/config/game_content.tres") as GameContent


func before_each() -> void:
	recipe_list = add_child_autofree(RecipeListScene.instantiate()) as RecipeList
	watch_signals(recipe_list)


func _recipes() -> Array[RecipeDef]:
	var recipes: Array[RecipeDef] = []
	recipes.append_array(game_content.smelting_recipes)
	return recipes


## Die Gründe eines neuen Charakters: Eisen und Mithril gesperrt.
func _new_character_locks() -> Dictionary[String, String]:
	return {"smelt_ingot_iron": IRON_LOCK, "smelt_ingot_mithril": MITHRIL_LOCK}


func _show(
	lock_texts: Dictionary[String, String] = _new_character_locks(),
	owned_quantities: Dictionary[String, int] = {},
	selected_recipe_id: String = ""
) -> void:
	recipe_list.show_recipes(
		_recipes(), game_content, lock_texts, owned_quantities, selected_recipe_id
	)


func _lock_label(index: int) -> Label:
	return _entry(index).get_node("%LockLabel") as Label


func _entry(index: int) -> RecipeListEntry:
	return recipe_list.get_child(index) as RecipeListEntry


func _entry_text(index: int, node_name: String) -> String:
	return (_entry(index).get_node("%" + node_name) as Label).text


func test_there_is_one_entry_per_recipe_in_the_order_of_the_content() -> void:
	_show()

	assert_eq(recipe_list.get_child_count(), 3)
	assert_eq(_entry_text(0, "NameLabel"), "Kupferbarren")
	assert_eq(_entry_text(1, "NameLabel"), "Eisenbarren")
	assert_eq(_entry_text(2, "NameLabel"), "Mithril-Barren")


func test_a_locked_recipe_names_its_reason_and_a_free_one_shows_no_second_line() -> void:
	_show()

	assert_false(_lock_label(0).visible, "Kupfer ist frei: keine leere Zeile")
	assert_true(_lock_label(1).visible)
	assert_eq(_lock_label(1).text, IRON_LOCK)
	assert_true(_lock_label(2).visible)
	assert_eq(_lock_label(2).text, MITHRIL_LOCK)


func test_locked_recipes_are_faded() -> void:
	_show()

	assert_eq(_entry(0).modulate.a, 1.0, "Kupfer ist frei")
	assert_lt(_entry(1).modulate.a, 1.0, "Eisen ist gesperrt")
	assert_lt(_entry(2).modulate.a, 1.0, "Mithril ist gesperrt")


func test_a_recipe_without_a_reason_is_not_locked() -> void:
	_show({"smelt_ingot_mithril": MITHRIL_LOCK})

	assert_eq(_entry(1).modulate.a, 1.0)
	assert_false(_lock_label(1).visible)
	assert_lt(_entry(2).modulate.a, 1.0)


func test_the_owned_quantity_is_the_one_of_the_output_item() -> void:
	var owned_quantities: Dictionary[String, int] = {"ingot_copper": 4, "ingot_mithril": 1}

	_show(_new_character_locks(), owned_quantities)

	assert_eq(_entry_text(0, "OwnedLabel"), "×4")
	assert_eq(_entry_text(1, "OwnedLabel"), "×0", "fehlend heißt 0")
	assert_eq(_entry_text(2, "OwnedLabel"), "×1")


func test_only_the_selected_recipe_is_marked() -> void:
	_show(_new_character_locks(), {}, "smelt_ingot_iron")

	assert_false((_entry(0).get_node("%Frame") as Button).button_pressed)
	assert_true((_entry(1).get_node("%Frame") as Button).button_pressed)
	assert_false((_entry(2).get_node("%Frame") as Button).button_pressed)


func test_no_selection_marks_nothing() -> void:
	_show(_new_character_locks(), {}, "")

	for index in 3:
		assert_false((_entry(index).get_node("%Frame") as Button).button_pressed)


func test_a_click_on_an_entry_reports_the_recipe() -> void:
	_show()

	(_entry(1).get_node("%Frame") as Button).pressed.emit()

	assert_signal_emitted_with_parameters(recipe_list, "recipe_selected", ["smelt_ingot_iron"])


func test_showing_the_list_again_keeps_the_entries() -> void:
	_show()
	var first_entry := _entry(0)

	_show({}, {"ingot_copper": 2})

	assert_same(_entry(0), first_entry, "derselbe Eintrag (der Fokus bleibt)")
	assert_eq(recipe_list.get_child_count(), 3)
	assert_eq(_entry_text(0, "OwnedLabel"), "×2")


func test_fewer_recipes_remove_the_extra_entries() -> void:
	_show()
	var one_recipe: Array[RecipeDef] = [game_content.get_smelting_recipe("smelt_ingot_iron")]

	recipe_list.show_recipes(one_recipe, game_content, {}, {}, "")
	await get_tree().process_frame

	assert_eq(recipe_list.get_child_count(), 1)
	assert_eq(_entry_text(0, "NameLabel"), "Eisenbarren")


func test_a_recipe_with_an_unknown_output_item_is_skipped() -> void:
	var broken_recipe := SmeltingRecipeDef.new()
	broken_recipe.id = "smelt_nothing"
	broken_recipe.output_item_id = "no_such_item"
	var recipes: Array[RecipeDef] = [
		broken_recipe, game_content.get_smelting_recipe("smelt_ingot_iron")
	]

	recipe_list.show_recipes(recipes, game_content, {}, {}, "")

	assert_eq(recipe_list.get_child_count(), 1)
	assert_eq(_entry_text(0, "NameLabel"), "Eisenbarren")


func test_a_click_marks_only_the_clicked_entry() -> void:
	_show(_new_character_locks(), {}, "smelt_ingot_copper")

	(_entry(1).get_node("%Frame") as Button).pressed.emit()

	assert_false((_entry(0).get_node("%Frame") as Button).button_pressed)
	assert_true((_entry(1).get_node("%Frame") as Button).button_pressed)


func test_the_width_comes_from_the_config() -> void:
	# `.recipe-list { width: 260px }`
	assert_eq(recipe_list.custom_minimum_size.x, 260.0)
