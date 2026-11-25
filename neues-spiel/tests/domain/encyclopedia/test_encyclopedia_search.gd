extends GutTest

# Neu (Enzyklopädie, Etappe 4): die Suche über alle Abschnitte.


func _entry(heading: String, line: String) -> EncyclopediaSearch.Entry:
	var section := InfoSection.create(heading, InfoSection.Category.SHOP)
	section.add(InfoLine.create(line))
	return EncyclopediaSearch.Entry.create(2, -1, section)


func _find(query: String, max_hits: int = 10) -> Array[EncyclopediaSearch.Hit]:
	var entries: Array[EncyclopediaSearch.Entry] = [
		_entry("Taschen", "Der Erzbeutel fasst Erz."), _entry("Erz schmelzen", "Barren")
	]
	return EncyclopediaSearch.find(entries, query, max_hits)


func test_headings_come_before_lines() -> void:
	var hits := _find("  eRZ ")

	assert_eq(hits.size(), 2)
	assert_eq(hits[0].entry.section.heading, "Erz schmelzen")
	assert_eq(hits[0].line_text, "")
	assert_eq(hits[1].line_text, "Der Erzbeutel fasst Erz.")


func test_there_are_at_most_so_many_hits() -> void:
	assert_eq(_find("erz", 1).size(), 1)


func test_nothing_matches_an_empty_or_unknown_text() -> void:
	assert_eq(_find(" ").size(), 0)
	assert_eq(_find("drache").size(), 0)
