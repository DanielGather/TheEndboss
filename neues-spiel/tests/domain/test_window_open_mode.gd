extends GutTest

# Neu, ohne TS-Vorlage (PRD Inventar 3.4): die Öffnen-Art der Fenster und ihr gespeicherter
# Schlüssel.


func test_each_mode_has_its_own_key_and_survives_the_round_trip() -> void:
	for mode: WindowOpenMode.Mode in WindowOpenMode.Mode.values():
		var key := WindowOpenMode.to_key(mode)

		assert_ne(key, "")
		assert_eq(WindowOpenMode.from_key(key, WindowOpenMode.Mode.FLOATING), mode)


func test_the_keys_are_floating_and_sidebar() -> void:
	assert_eq(WindowOpenMode.to_key(WindowOpenMode.Mode.FLOATING), "floating")
	assert_eq(WindowOpenMode.to_key(WindowOpenMode.Mode.SIDEBAR), "sidebar")


func test_an_unknown_or_empty_key_gives_the_fallback() -> void:
	assert_eq(
		WindowOpenMode.from_key("nonsense", WindowOpenMode.Mode.SIDEBAR),
		WindowOpenMode.Mode.SIDEBAR
	)
	assert_eq(
		WindowOpenMode.from_key("", WindowOpenMode.Mode.FLOATING), WindowOpenMode.Mode.FLOATING
	)
