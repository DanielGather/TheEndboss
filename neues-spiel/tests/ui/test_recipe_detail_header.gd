extends GutTest

# Portiert aus RecipeDetailHeader.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): Kopf
# der Detail-Spalte mit großem Symbol, Name, einer Zeile "Zusatzinfo · Sperrgrund" (der Grund
# rot, nur bei einem gesperrten Rezept; die Stationen haben seit dem 06.12.2026 kein Level mehr)
# und "Im Besitz: n". Die Zusatzinfo ist z. B. die Ausrüstungsart und fehlt
# beim Schmelzen (`extraInfo={null}`).

const RecipeDetailHeaderScene = preload("res://src/ui/recipe_detail_header.tscn")

var game_content: GameContent
var header: RecipeDetailHeader


func before_all() -> void:
	game_content = load("res://src/config/game_content.tres") as GameContent


func before_each() -> void:
	header = add_child_autofree(RecipeDetailHeaderScene.instantiate()) as RecipeDetailHeader


func _label(node_name: String) -> Label:
	return header.get_node("%" + node_name) as Label


func _show_copper_ingot(
	extra_info: String = "", lock_text: String = "", owned_quantity: int = 0
) -> void:
	header.show_header(game_content.get_item("ingot_copper"), extra_info, lock_text, owned_quantity)


func _meta_row() -> Control:
	return header.get_node("%MetaRow") as Control


func test_it_shows_name_and_owned_quantity() -> void:
	_show_copper_ingot("", "", 7)

	assert_eq(_label("NameLabel").text, "Kupferbarren")
	assert_eq(_label("OwnedLabel").text, "Im Besitz: 7")


func test_a_free_recipe_without_extra_info_has_no_meta_line_at_all() -> void:
	_show_copper_ingot("")

	assert_false(_meta_row().visible, "keine leere Zeile zwischen Name und Besitz")
	assert_false(_label("ExtraInfoLabel").visible)
	assert_false(_label("LockLabel").visible)


func test_extra_info_alone_stands_without_a_separator() -> void:
	_show_copper_ingot("Kopf")

	assert_true(_meta_row().visible)
	assert_true(_label("ExtraInfoLabel").visible)
	assert_eq(_label("ExtraInfoLabel").text, "Kopf")
	assert_false(_label("LockLabel").visible)


func test_extra_info_is_followed_by_a_dot_before_the_lock_reason() -> void:
	_show_copper_ingot("Kopf", "Schaffe Krypta Stufe 1")

	assert_eq(_label("ExtraInfoLabel").text, "Kopf · ")
	assert_eq(_label("LockLabel").text, "Schaffe Krypta Stufe 1")


func test_a_locked_recipe_names_its_reason_in_red() -> void:
	_show_copper_ingot("", "Schaffe Krypta Stufe 1")

	assert_true(_meta_row().visible)
	assert_true(_label("LockLabel").visible)
	assert_eq(_label("LockLabel").text, "Schaffe Krypta Stufe 1")
	assert_eq(_label("LockLabel").theme_type_variation, &"DangerLabel")


func test_the_reason_goes_away_when_the_recipe_is_unlocked() -> void:
	_show_copper_ingot("", "Schaffe Krypta Stufe 1")
	_show_copper_ingot("", "")

	assert_false(_label("LockLabel").visible)
	assert_false(_meta_row().visible)


func test_the_symbol_has_the_detail_size_of_the_config() -> void:
	_show_copper_ingot()

	# RECIPE_ICON_UI.detailSizePx = 84
	var recipe_icon := header.get_node("%RecipeIcon") as RecipeIcon
	assert_eq(recipe_icon.custom_minimum_size, Vector2(84, 84))
