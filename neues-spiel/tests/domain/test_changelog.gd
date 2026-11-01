extends GutTest

# Neu, ohne TS-Vorlage: `Changelog.parse` liest den Text von `CHANGELOG.md`. Format: pro Version
# `## <Version> – <Datum>`, darunter Stichpunkte mit `- `; alles andere wird ignoriert; eine leere
# oder kaputte Datei ergibt einen leeren Changelog.

const SAMPLE: String = """# Patchnotes

## 0.1.1 – 02.11.2026
- Neu: Bestzeiten in der Boss-Auswahl
- Geändert: Schild-Phasen bei 75/50/25 %
- Behoben: Absturz beim Aufgeben im Dungeon

## 0.1.0 – 01.11.2026
- Erste Testversion
"""


func _versions_of(entries: Array[ChangelogEntry]) -> Array[String]:
	var versions: Array[String] = []
	for entry in entries:
		versions.append(entry.version)
	return versions


func test_several_versions_are_read_in_the_order_of_the_file() -> void:
	var changelog := Changelog.parse(SAMPLE)

	assert_eq(_versions_of(changelog.get_entries()), ["0.1.1", "0.1.0"] as Array[String])


func test_an_entry_has_version_date_and_bullet_points_without_the_dash() -> void:
	var entry := Changelog.parse(SAMPLE).get_entries()[0]

	assert_eq(entry.version, "0.1.1")
	assert_eq(entry.date_text, "02.11.2026")
	assert_eq(
		entry.lines,
		(
			[
				"Neu: Bestzeiten in der Boss-Auswahl",
				"Geändert: Schild-Phasen bei 75/50/25 %",
				"Behoben: Absturz beim Aufgeben im Dungeon",
			]
			as Array[String]
		)
	)


func test_foreign_lines_are_ignored() -> void:
	var text := """# Patchnotes
Ein Satz vor allem.
- Ein Stichpunkt ohne Version

## 0.1.1 – 02.11.2026
Hier steht Fließtext.
- Der echte Punkt
* Ein Stern ist kein Stichpunkt
### Eine Unterüberschrift

## kaputt – 03.11.2026
- Gehört zu keiner gültigen Version

## 0.1.0 – 01.11.2026
- Erste Testversion
"""

	var entries := Changelog.parse(text).get_entries()

	assert_eq(_versions_of(entries), ["0.1.1", "0.1.0"] as Array[String])
	assert_eq(entries[0].lines, ["Der echte Punkt"] as Array[String])


func test_windows_line_endings_are_read_like_unix_ones() -> void:
	var entries := Changelog.parse(SAMPLE.replace("\n", "\r\n")).get_entries()

	assert_eq(entries.size(), 2)
	assert_eq(entries[1].lines, ["Erste Testversion"] as Array[String])
	assert_eq(entries[1].date_text, "01.11.2026")


func test_an_empty_or_broken_text_gives_an_empty_changelog() -> void:
	for broken_text: String in ["", "   \n\n", "kein changelog", "## ", "##", "- nur ein punkt"]:
		assert_eq(Changelog.parse(broken_text).get_entries().size(), 0, '"%s"' % broken_text)


func test_a_version_without_bullet_points_is_still_an_entry() -> void:
	var entries := Changelog.parse("## 0.1.1 – 02.11.2026\n").get_entries()

	assert_eq(entries.size(), 1)
	assert_eq(entries[0].lines.size(), 0)


func test_a_plain_hyphen_works_as_the_separator_too() -> void:
	var entries := Changelog.parse("## 0.1.1 - 02.11.2026\n- Punkt\n").get_entries()

	assert_eq(entries.size(), 1)
	assert_eq(entries[0].date_text, "02.11.2026")


func test_entries_newer_than_a_version_come_newest_first() -> void:
	var text := """## 0.1.0 – 01.11.2026
- a

## 0.1.2 – 03.11.2026
- c

## 0.1.1 – 02.11.2026
- b
"""

	var newer := Changelog.parse(text).get_entries_newer_than("0.1.0")

	assert_eq(
		_versions_of(newer), ["0.1.2", "0.1.1"] as Array[String], "auch bei falscher Reihenfolge"
	)


func test_the_given_version_itself_is_not_newer() -> void:
	assert_eq(Changelog.parse(SAMPLE).get_entries_newer_than("0.1.1").size(), 0)


func test_versions_compare_semantically_not_as_text() -> void:
	var text := "## 0.1.10 – 10.11.2026\n- zehn\n\n## 0.1.9 – 09.11.2026\n- neun\n"

	var newer := Changelog.parse(text).get_entries_newer_than("0.1.9")

	assert_eq(_versions_of(newer), ["0.1.10"] as Array[String])


func test_the_upper_bound_cuts_off_entries_newer_than_the_current_version() -> void:
	var text := "## 0.1.3 – 4\n- d\n\n## 0.1.2 – 3\n- c\n\n## 0.1.1 – 2\n- b\n"

	var newer := Changelog.parse(text).get_entries_newer_than("0.1.0", "0.1.2")

	assert_eq(_versions_of(newer), ["0.1.2", "0.1.1"] as Array[String])


func test_an_invalid_version_gives_no_entries() -> void:
	var changelog := Changelog.parse(SAMPLE)

	assert_eq(changelog.get_entries_newer_than("unbekannt").size(), 0)
	assert_eq(changelog.get_entries_newer_than("0.1.0", "unbekannt").size(), 0)


func test_an_entry_can_be_found_by_its_version() -> void:
	var changelog := Changelog.parse(SAMPLE)

	assert_eq(changelog.find_entry("0.1.0").lines, ["Erste Testversion"] as Array[String])
	assert_null(changelog.find_entry("9.9.9"))
