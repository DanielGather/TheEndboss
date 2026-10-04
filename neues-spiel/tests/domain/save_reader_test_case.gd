class_name SaveReaderTestCase
extends GutTest
## Gemeinsame Hilfen der Tests, die Spielstand-Dokumente lesen (`SaveDictReader`,
## `SaveData.from_dict`).
## Ein Test holt sich ein gültiges Dokument (`SaveFixture.rich_document()`), macht genau einen Teil
## kaputt und prüft Code und Meldung der Ablehnung.


## Liest das Dokument mit dem Leser der Struktur (ohne Inhalt).
func read_structure(document: Variant) -> Outcome:
	return SaveDictReader.read(document)


## Das Dokument wird abgelehnt: mit diesem Code, und die Meldung nennt `message_part`.
func assert_rejected(outcome: Outcome, expected_code: String, message_part: String) -> void:
	assert_false(outcome.is_ok, "erwartet eine Ablehnung (%s)" % expected_code)
	assert_false(outcome is LoadedSave, "ein abgelehntes Dokument liefert keinen Spielstand")
	assert_eq(outcome.code, expected_code, outcome.message)
	assert_string_contains(outcome.message, message_part)


## Das Dokument wird gelesen und liefert einen Spielstand.
func assert_loaded(outcome: Outcome) -> SaveData:
	assert_true(outcome.is_ok, "erwartet Erfolg, bekam %s: %s" % [outcome.code, outcome.message])
	if not outcome is LoadedSave:
		return SaveData.create_new(SaveFixture.load_content())
	return (outcome as LoadedSave).save_data


## Liest das Dokument mit `SaveData.from_dict` (Struktur, Inhalt, Raster-Reparatur). Ohne Angabe
## gilt der echte Inhalt.
func read_document(document: Variant, content: GameContent = null) -> Outcome:
	var used_content := SaveFixture.load_content() if content == null else content
	return SaveData.from_dict(document, used_content)
