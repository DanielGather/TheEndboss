extends SaveReaderTestCase

# Neu, ohne TS-Vorlage (TheIdle hat keine Spielstand-Migrationen im Spiel): `SaveMigration` steht
# vor dem `SaveDictReader`. Die Kette von Version 1 bis 34 ist seit dem 06.12.2026 entfernt (alle
# Spielstände wurden zurückgesetzt): Ein Dokument vor Version 35 bleibt, wie es ist, und wird
# abgelehnt. Ab 35 gibt es wieder Stufen (35 → 36: `gear` als Lager mit vier Feldern). Dazu
# Rundreisen des aktuellen Formats (Juwelier, Spiegelung).


func test_the_jewelcrafting_progress_survives_saving_and_loading() -> void:
	var original := SaveFixture.rich_save().with_skills(
		SkillSet.create_initial().with_progress(
			Skills.SkillType.JEWELCRAFTING, SkillProgress.create(3, 150)
		)
	)

	var reloaded := assert_loaded(read_document(SaveFixture.through_json(original.to_dict())))

	assert_eq(reloaded.skills.jewelcrafting.level, 3)
	assert_eq(reloaded.skills.jewelcrafting.xp, 150)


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
	assert_eq(upgraded["schema_version"], 36)
	assert_eq(
		upgraded["meta_progression"]["gear"],
		{"pieces": {"crafted-0": piece}, "pending": [], "next_number": 0, "starter_granted": 0}
	)
	var loaded := assert_loaded(read_document(SaveFixture.through_json(old_document)))
	assert_not_null(loaded.meta_progression.gear.get_affixes("crafted-0"))


func test_version_35_without_readable_gear_only_gets_the_new_version() -> void:
	var old_document := SaveFixture.rich_document()
	old_document["schema_version"] = 35
	old_document["meta_progression"]["gear"] = []

	var upgraded := SaveMigration.upgrade(old_document)

	assert_eq(upgraded["schema_version"], 36)
	assert_eq(upgraded["meta_progression"]["gear"], [])


func test_an_unknown_version_stays_unchanged_and_is_rejected() -> void:
	var future_document := SaveFixture.rich_document()
	future_document["schema_version"] = 99
	var copy := future_document.duplicate(true)

	assert_eq(SaveMigration.upgrade(future_document), copy)
	assert_rejected(read_structure(future_document), ErrorCodes.UNKNOWN_SAVE_SCHEMA_VERSION, "99")
	assert_rejected(read_document(future_document), ErrorCodes.UNKNOWN_SAVE_SCHEMA_VERSION, "99")
