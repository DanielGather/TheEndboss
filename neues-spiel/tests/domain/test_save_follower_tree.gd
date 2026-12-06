extends SaveReaderTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 4.9, Etappe 7): Schema 32. Der äußere Ring hat den Cluster
# Gefolge mehr (der Weg zwischen Seelenhunger und Opfergabe führt jetzt durch ihn).


func test_the_schema_has_the_follower_tree_since_version_32() -> void:
	assert_gte(SaveData.SCHEMA_VERSION, 32)
	assert_eq(SaveFixture.rich_document()["schema_version"], SaveData.SCHEMA_VERSION)


func test_a_current_document_keeps_its_tree() -> void:
	var document := SaveFixture.rich_document()
	var nodes_before: Array = document["meta_progression"]["passive_nodes"].duplicate()

	var upgraded: Dictionary = SaveMigration.upgrade(document)

	assert_eq(upgraded["meta_progression"]["passive_nodes"], nodes_before)
