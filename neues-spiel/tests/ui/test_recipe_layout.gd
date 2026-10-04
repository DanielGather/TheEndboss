extends GutTest

# Portiert aus RecipeLayout.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): der
# Zwei-Spalten-Aufbau der Rezept-Fenster, links die Liste, rechts die Detail-Spalte des gewählten
# Rezepts. Solange nichts gewählt ist, steht dort ein Hinweistext (`emptyText`).

const RecipeLayoutScene = preload("res://src/ui/recipe_layout.tscn")

var layout: RecipeLayout
var detail: Control


func before_each() -> void:
	detail = Control.new()
	layout = RecipeLayoutScene.instantiate() as RecipeLayout
	layout.detail = detail
	layout.add_child(detail)
	add_child_autofree(layout)


func _hint_panel() -> Control:
	return layout.get_node("%HintPanel") as Control


func test_without_a_chosen_recipe_the_hint_replaces_the_detail() -> void:
	layout.show_detail(false)

	assert_false(detail.visible)
	assert_true(_hint_panel().visible)


func test_with_a_chosen_recipe_the_detail_replaces_the_hint() -> void:
	layout.show_detail(true)

	assert_true(detail.visible)
	assert_false(_hint_panel().visible)


func test_it_can_switch_back_and_forth() -> void:
	layout.show_detail(true)
	layout.show_detail(false)

	assert_false(detail.visible)
	assert_true(_hint_panel().visible)


func test_the_hint_text_can_be_set() -> void:
	layout.empty_text = "Wähle links einen Barren aus."

	assert_eq((layout.get_node("%HintLabel") as Label).text, "Wähle links einen Barren aus.")


func test_the_hint_stays_behind_the_list_and_the_detail() -> void:
	# Die Szene setzt Liste und Detail als Kinder des Layouts; der Hinweis (Teil dieser Szene) gehört
	# ans Ende, sonst stünde er links vor der Liste.
	assert_eq(layout.get_child(layout.get_child_count() - 1), _hint_panel())
