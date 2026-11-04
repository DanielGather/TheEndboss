extends GutTest

# Neu, ohne TS-Vorlage: Die Spielversion kommt aus `project.godot` (`application/config/version`)
# und wird nur im Adapter gelesen (Regel 3).


func test_the_version_is_the_one_of_the_project() -> void:
	assert_eq(BuildInfoAdapter.get_version(), "0.1.3")


func test_the_version_is_never_empty() -> void:
	assert_false(BuildInfoAdapter.get_version().is_empty())
