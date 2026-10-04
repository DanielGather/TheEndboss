extends GutTest

# Neu, ohne TS-Vorlage: Die Autoloads stehen in project.godot und starten mit dem Projekt.

const SaveServiceScript = preload("res://src/autoloads/save_service.gd")


func test_the_save_service_is_registered_as_an_autoload() -> void:
	var registered_service := get_tree().root.get_node_or_null("SaveService") as SaveServiceScript

	assert_not_null(registered_service, "SaveService fehlt in [autoload] von project.godot")
	assert_true(registered_service is SaveServiceScript)
