extends GutTest

# Neu, ohne TS-Vorlage: `GameVersion` liest "Haupt.Neben.Fix" und vergleicht semantisch (nicht als
# Text), damit 0.1.10 neuer ist als 0.1.9.


func _version(version_text: String) -> GameVersion:
	return GameVersion.parse(version_text) as GameVersion


func test_a_valid_version_is_read_into_its_three_numbers() -> void:
	var version := _version("1.22.333")

	assert_not_null(version)
	assert_eq([version.major, version.minor, version.patch], [1, 22, 333])


func test_surrounding_blanks_are_ignored() -> void:
	assert_not_null(_version("  0.1.1\n"))


func test_ten_is_newer_than_nine_not_older_like_in_a_text_comparison() -> void:
	assert_eq(GameVersion.compare(_version("0.1.10"), _version("0.1.9")), 1)
	assert_eq(GameVersion.compare(_version("0.1.9"), _version("0.1.10")), -1)


func test_equal_versions_compare_as_zero() -> void:
	assert_eq(GameVersion.compare(_version("0.1.1"), _version("0.1.1")), 0)


func test_the_higher_part_decides_first() -> void:
	assert_eq(GameVersion.compare(_version("1.0.0"), _version("0.99.99")), 1)
	assert_eq(GameVersion.compare(_version("0.2.0"), _version("0.1.99")), 1)
	assert_eq(GameVersion.compare(_version("0.1.0"), _version("0.1.1")), -1)


func test_an_invalid_version_is_rejected_with_a_code() -> void:
	for invalid_text: String in [
		"",
		"unbekannt",
		"1",
		"1.2",
		"1.2.3.4",
		"a.b.c",
		"1.2.x",
		"1..3",
		"-1.2.3",
		"+1.2.3",
		"1.2.3-beta"
	]:
		var outcome := GameVersion.parse(invalid_text)

		assert_false(outcome.is_ok, '"%s"' % invalid_text)
		assert_eq(outcome.code, ErrorCodes.INVALID_GAME_VERSION, '"%s"' % invalid_text)
		assert_false(outcome is GameVersion, '"%s"' % invalid_text)
