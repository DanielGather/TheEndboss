extends GutTest

# Portiert aus RecipeDetailHeader.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): Kopf
# der Detail-Spalte mit großem Symbol, Name, einer Zeile "Zusatzinfo · benötigtes Level" (das Level
# rot, wenn es noch fehlt) und "Im Besitz: n". Die Zusatzinfo ist z. B. die Ausrüstungsart und fehlt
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
	extra_info: String = "", is_level_missing: bool = false, owned_quantity: int = 0
) -> void:
	header.show_header(
		game_content.get_item("ingot_copper"),
		extra_info,
		"Schmelz-Level 1",
		is_level_missing,
		owned_quantity
	)


func test_it_shows_name_level_and_owned_quantity() -> void:
	_show_copper_ingot("", false, 7)

	assert_eq(_label("NameLabel").text, "Kupferbarren")
	assert_eq(_label("LevelLabel").text, "Schmelz-Level 1")
	assert_eq(_label("OwnedLabel").text, "Im Besitz: 7")


func test_without_extra_info_there_is_no_separator() -> void:
	_show_copper_ingot("")

	assert_false(_label("ExtraInfoLabel").visible)


func test_extra_info_is_followed_by_a_dot_before_the_level() -> void:
	_show_copper_ingot("Kopf")

	assert_true(_label("ExtraInfoLabel").visible)
	assert_eq(_label("ExtraInfoLabel").text, "Kopf · ")


func test_a_missing_level_is_shown_in_red() -> void:
	_show_copper_ingot("", true)

	assert_eq(_label("LevelLabel").theme_type_variation, &"DangerLabel")


func test_a_reached_level_is_shown_dimmed_like_the_rest_of_the_line() -> void:
	_show_copper_ingot("", false)

	assert_eq(_label("LevelLabel").theme_type_variation, &"DimLabel")


func test_the_red_goes_away_when_the_level_is_reached() -> void:
	_show_copper_ingot("", true)
	_show_copper_ingot("", false)

	assert_eq(_label("LevelLabel").theme_type_variation, &"DimLabel")


func test_the_symbol_has_the_detail_size_of_the_config() -> void:
	_show_copper_ingot()

	# RECIPE_ICON_UI.detailSizePx = 84
	var recipe_icon := header.get_node("%RecipeIcon") as RecipeIcon
	assert_eq(recipe_icon.custom_minimum_size, Vector2(84, 84))
