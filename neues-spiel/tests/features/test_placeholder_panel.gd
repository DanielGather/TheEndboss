extends GutTest

# Neu, ohne TS-Vorlage: Ein Feature der Navigation ohne eigenes Panel zeigt einen Platzhalter, der
# seinen Namen nennt und "kommt später" sagt (ab 6a sind nur noch Boss und Dungeon ohne Panel).

const PlaceholderPanelScene = preload("res://src/features/main/placeholder_panel.tscn")


func test_it_names_the_feature_and_says_it_comes_later() -> void:
	var panel := add_child_autofree(PlaceholderPanelScene.instantiate()) as PlaceholderPanel

	panel.show_feature("Schmiede")

	var titled_panel := panel.get_node("%TitledPanel") as TitledPanel
	assert_eq((titled_panel.get_node("%TitleLabel") as Label).text, "SCHMIEDE")
	assert_eq((panel.get_node("%MessageLabel") as Label).text, "Kommt später.")


func test_showing_another_feature_replaces_the_title() -> void:
	var panel := add_child_autofree(PlaceholderPanelScene.instantiate()) as PlaceholderPanel
	panel.show_feature("Schmiede")

	panel.show_feature("Boss")

	var titled_panel := panel.get_node("%TitledPanel") as TitledPanel
	assert_eq((titled_panel.get_node("%TitleLabel") as Label).text, "BOSS")
