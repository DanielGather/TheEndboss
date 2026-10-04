class_name SmithingDetailTestCase
extends GutTest
## Gemeinsame Hilfen der Tests des Schmiede-Details (siehe `test_smithing_recipe_detail.gd` und
## `test_smithing_recipe_detail_actions.gd`): das Detail bauen, ein Rezept zeigen, Knoten finden.

const DetailScene = preload("res://src/features/smithing/smithing_recipe_detail.tscn")

var game_content: GameContent
var detail: SmithingRecipeDetail


func before_all() -> void:
	game_content = load("res://src/config/game_content.tres") as GameContent


func before_each() -> void:
	detail = add_child_autofree(DetailScene.instantiate()) as SmithingRecipeDetail
	watch_signals(detail)


func _show(
	recipe_id: String,
	inventory: Dictionary[String, int],
	blocker: Outcome = Outcome.success(),
	owned_quantity: int = 0,
	content: GameContent = game_content
) -> void:
	detail.show_recipe(
		content.get_smithing_recipe(recipe_id), content, inventory, owned_quantity, blocker
	)


func _label(node_name: String) -> Label:
	return detail.get_node("%" + node_name) as Label


func _craft_button() -> Button:
	return detail.get_node("%CraftButton") as Button


func _header_label(node_name: String) -> Label:
	return detail.get_node("%Header").get_node("%" + node_name) as Label


func _shown_stat_lines() -> Array[String]:
	var lines: Array[String] = []
	for stat_label in detail.get_node("%StatList").get_children():
		lines.append((stat_label as Label).text)
	return lines
