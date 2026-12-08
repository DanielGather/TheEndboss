extends SaveReaderTestCase

# Neu, ohne TS-Vorlage (TheIdle hat keine Spielstand-Migrationen im Spiel): `SaveMigration` steht
# vor dem `SaveDictReader`. Die Kette von Version 1 bis 34 ist seit dem 06.12.2026 entfernt (alle
# Spielstände wurden zurückgesetzt): Ein Dokument vor Version 35 bleibt, wie es ist, und wird
# abgelehnt. Ab 35 gibt es wieder Stufen (35 → 36: `gear` als Lager mit vier Feldern; 36 → 37:
# die Felder von Verbessern, Veredeln, Stations-Level und Qualitäts-Mitleid fallen weg; 37 → 38:
# jedes Stück bekommt `corrupted`, PRD Item-Umschmieden 6.3; 38 → 39: die Zähler der Meilensteine,
# `test_save_migration_milestones.gd`). Dazu Rundreisen des aktuellen Formats (Spiegelung).


func test_a_mirrored_item_stays_mirrored_after_saving_and_loading() -> void:
	var original := SaveFixture.rich_save()
	original.active_grid[0] = SaveFixture.entry("crafted-0", "gear_head", 0, 0, 1, true)

	var reloaded := assert_loaded(read_document(SaveFixture.through_json(original.to_dict())))

	assert_true(reloaded.active_grid[0].is_mirrored)
	assert_eq(reloaded.active_grid[0].rotation_quarter_turns, 1)


func test_a_grid_entry_without_a_boolean_for_mirrored_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["active_grid"][0]["mirrored"] = 1

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "mirrored")


func test_a_current_document_survives_the_round_trip_unchanged() -> void:
	var original := SaveFixture.rich_save()

	var reloaded := assert_loaded(read_document(SaveFixture.through_json(original.to_dict())))

	assert_eq(reloaded.to_dict(), original.to_dict())
	assert_eq(original.to_dict()["schema_version"], 39)
	for removed_key: String in ["skills", "item_upgrades", "quality_pity"]:
		assert_false(original.to_dict().has(removed_key), removed_key)
	assert_false(original.to_dict()["meta_progression"].has("item_refinements"))


func test_a_document_of_the_current_version_stays_as_it_is() -> void:
	var document := SaveFixture.rich_document()
	var copy := document.duplicate(true)

	assert_eq(SaveMigration.upgrade(document), copy)
	assert_eq(document, copy, "das übergebene Dokument bleibt unverändert")


func test_an_older_version_stays_unchanged_and_is_rejected() -> void:
	# Vor Version 35 gibt es keine Stufen mehr: Auch die Version direkt davor und die allererste
	# werden nicht angehoben.
	for old_version: int in [SaveMigration.OLDEST_UPGRADABLE_VERSION - 1, 1]:
		var old_document := SaveFixture.rich_document()
		old_document["schema_version"] = old_version
		var copy := old_document.duplicate(true)

		assert_eq(SaveMigration.upgrade(old_document), copy, "Version %d" % old_version)
		assert_rejected(
			read_structure(old_document), ErrorCodes.UNKNOWN_SAVE_SCHEMA_VERSION, str(old_version)
		)
		assert_rejected(
			read_document(SaveFixture.through_json(old_document)),
			ErrorCodes.UNKNOWN_SAVE_SCHEMA_VERSION,
			str(old_version)
		)


func test_version_35_moves_the_gear_into_a_store_with_four_fields() -> void:
	var piece := {
		"base": {"affix": "life", "tier": 6, "t": 0.5},
		"affixes": [],
		"sockets": 1,
		"origin": "crypt",
	}
	var old_document := SaveFixture.rich_document()
	old_document["schema_version"] = 35
	old_document["meta_progression"]["gear"] = {"crafted-0": piece}
	var copy := old_document.duplicate(true)

	var upgraded := SaveMigration.upgrade(old_document)

	assert_eq(old_document, copy, "das übergebene Dokument bleibt unverändert")
	assert_eq(upgraded["schema_version"], 39, "alle Stufen nacheinander")
	var corrupted_piece := piece.duplicate(true)
	corrupted_piece["corrupted"] = false
	assert_eq(
		upgraded["meta_progression"]["gear"],
		{
			"pieces": {"crafted-0": corrupted_piece},
			"pending": [],
			"next_number": 0,
			"starter_granted": 0,
		}
	)
	var loaded := assert_loaded(read_document(SaveFixture.through_json(old_document)))
	assert_not_null(loaded.meta_progression.gear.get_affixes("crafted-0"))


func test_version_35_without_readable_gear_only_gets_the_new_version() -> void:
	var old_document := SaveFixture.rich_document()
	old_document["schema_version"] = 35
	old_document["meta_progression"]["gear"] = []

	var upgraded := SaveMigration.upgrade(old_document)

	assert_eq(upgraded["schema_version"], 39)
	assert_eq(upgraded["meta_progression"]["gear"], [])


## Ein Dokument der Version 36: das aktuelle, dazu die vier Felder, die Version 37 nicht mehr kennt.
func _document_of_version_36() -> Dictionary:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 36
	document["skills"] = {
		"SMELTING": {"level": 3, "xp": 150},
		"SMITHING": {"level": 2, "xp": 70},
		"JEWELCRAFTING": {"level": 1, "xp": 0},
	}
	document["item_upgrades"] = {"boss-loot-0": 1}
	document["quality_pity"] = {"JEWELCRAFTING": 4}
	document["meta_progression"]["item_refinements"] = {
		"crafted-0": {"stats": {"MAX_HP": 0.1}, "extra_sockets": 1}
	}
	return document


func test_version_36_loses_the_fields_of_the_removed_systems() -> void:
	var old_document := _document_of_version_36()
	var copy := old_document.duplicate(true)

	var upgraded := SaveMigration.upgrade(old_document)

	assert_eq(old_document, copy, "das übergebene Dokument bleibt unverändert")
	assert_eq(upgraded, SaveFixture.rich_document(), "sonst bleibt jedes Feld, wie es war")
	assert_eq(upgraded["schema_version"], 39)


func test_version_36_loads_after_the_step() -> void:
	var loaded := assert_loaded(read_document(SaveFixture.through_json(_document_of_version_36())))

	assert_eq(loaded.to_dict(), SaveFixture.rich_save().to_dict())


func test_version_36_without_the_removed_fields_only_gets_the_new_version() -> void:
	var old_document := SaveFixture.rich_document()
	old_document["schema_version"] = 36
	var copy := old_document.duplicate(true)

	var upgraded := SaveMigration.upgrade(old_document)

	assert_eq(old_document, copy, "das übergebene Dokument bleibt unverändert")
	assert_eq(upgraded, SaveFixture.rich_document())
	assert_loaded(read_document(SaveFixture.through_json(old_document)))


func test_version_36_without_readable_meta_progression_only_loses_the_top_level_fields() -> void:
	var old_document := _document_of_version_36()
	old_document["meta_progression"] = []

	var upgraded := SaveMigration.upgrade(old_document)

	assert_eq(upgraded["schema_version"], 39)
	assert_false(upgraded.has("skills"))
	assert_eq(upgraded["meta_progression"], [])


func test_version_35_passes_through_both_steps() -> void:
	var old_document := _document_of_version_36()
	old_document["schema_version"] = 35
	old_document["meta_progression"]["gear"] = {}
	var expected := SaveFixture.rich_document()
	expected["meta_progression"]["gear"] = {
		"pieces": {}, "pending": [], "next_number": 0, "starter_granted": 0
	}

	var upgraded := SaveMigration.upgrade(old_document)

	assert_eq(upgraded, expected)
	assert_loaded(read_document(SaveFixture.through_json(old_document)))


func test_an_unknown_version_stays_unchanged_and_is_rejected() -> void:
	var future_document := SaveFixture.rich_document()
	future_document["schema_version"] = 99
	var copy := future_document.duplicate(true)

	assert_eq(SaveMigration.upgrade(future_document), copy)
	assert_rejected(read_structure(future_document), ErrorCodes.UNKNOWN_SAVE_SCHEMA_VERSION, "99")
	assert_rejected(read_document(future_document), ErrorCodes.UNKNOWN_SAVE_SCHEMA_VERSION, "99")


## Ein Dokument der Version 37 (Teil 1 des Item-Umbaus) mit einem Stück im Raster und einem
## wartenden Fund: beide ohne `corrupted`.
func _document_of_version_37() -> Dictionary:
	var piece := {
		"base": {"affix": "life", "tier": 6, "t": 0.5},
		"affixes": [{"affix": "life_regen", "tier": 5, "t": 0.25}],
		"sockets": 1,
		"origin": "crypt",
	}
	var document := SaveFixture.rich_document()
	document["schema_version"] = 37
	document["meta_progression"]["gear"] = {
		"pieces": {"crafted-0": piece},
		"pending":
		[
			{"item": "gear_head", "quality": 0, "effect": "", "affixes": piece, "starter": false},
			{"item": "copper_staff", "quality": 0, "effect": "", "affixes": {}, "starter": false},
		],
		"next_number": 3,
		"starter_granted": 2,
	}
	return document


func test_version_37_marks_every_piece_and_waiting_find_as_not_corrupted() -> void:
	var old_document := _document_of_version_37()
	var copy := old_document.duplicate(true)

	var upgraded := SaveMigration.upgrade(old_document)

	assert_eq(old_document, copy, "das übergebene Dokument bleibt unverändert")
	assert_eq(upgraded["schema_version"], 39)
	var gear: Dictionary = upgraded["meta_progression"]["gear"]
	assert_eq(gear["pieces"]["crafted-0"]["corrupted"], false)
	assert_eq(gear["pending"][0]["affixes"]["corrupted"], false)
	assert_eq(gear["pending"][1]["affixes"], {}, "ein Fund ohne Werte bleibt leer")
	assert_eq([gear["next_number"], gear["starter_granted"]], [3, 2])


func test_a_save_of_part_one_loads_without_loss() -> void:
	# PRD Item-Umschmieden, Akzeptanzkriterium 10.
	var loaded := assert_loaded(read_document(SaveFixture.through_json(_document_of_version_37())))

	var piece := loaded.meta_progression.gear.get_affixes("crafted-0")
	assert_false(piece.is_corrupted)
	assert_eq(piece.affixes.size(), 1)
	assert_eq([piece.affixes[0].affix_id, piece.affixes[0].tier], [&"life_regen", 5])
	assert_eq([piece.socket_count, piece.origin_id], [1, "crypt"])
	assert_eq(loaded.meta_progression.gear.pending.size(), 2)
	assert_false(loaded.meta_progression.gear.pending[0].affixes.is_corrupted)


func test_version_37_without_readable_gear_only_gets_the_new_version() -> void:
	var old_document := SaveFixture.rich_document()
	old_document["schema_version"] = 37
	old_document["meta_progression"]["gear"] = {"pieces": [], "pending": "x"}

	var upgraded := SaveMigration.upgrade(old_document)

	assert_eq(upgraded["schema_version"], 39)
	assert_eq(upgraded["meta_progression"]["gear"], {"pieces": [], "pending": "x"})
