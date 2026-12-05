extends SaveReaderTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 5.1, Etappe 9): Schema 33. Jeder Runensatz eines Stabs
# hat einen Bindungsplatz (`bound_skill`) und einen Auslöser-Platz (`trigger`). Ein Spielstand der
# Version 32 lädt mit beiden Plätzen leer; alle Runen bleiben, wo sie waren.

const STAFF: String = "test-staff"


func _version_32_document() -> Dictionary:
	var save_data := SaveFixture.with_staff(SaveFixture.rich_save(), SaveFixture.load_content())
	var rune_set := StaffRuneSet.create(&"fireball").with_support(
		0, SocketedRune.create(&"pierce", 2)
	)
	var meta := save_data.meta_progression.with_staff_runes(
		StaffRunes.create({STAFF: rune_set} as Dictionary[String, StaffRuneSet])
	)
	var document := save_data.with_meta_progression(meta).to_dict()
	for raw_set: Dictionary in document["meta_progression"]["staff_runes"].values():
		raw_set.erase("bound_skill")
		raw_set.erase("trigger")
	document["schema_version"] = 32
	return document


func test_the_schema_has_bound_and_trigger_slots_since_version_33() -> void:
	assert_gte(SaveData.SCHEMA_VERSION, 33)
	assert_eq(SaveFixture.rich_document()["schema_version"], SaveData.SCHEMA_VERSION)


func test_a_version_32_document_gets_empty_bound_and_trigger_slots() -> void:
	var old_document := _version_32_document()

	var upgraded: Dictionary = SaveMigration.upgrade(old_document)
	var upgraded_set: Dictionary = upgraded["meta_progression"]["staff_runes"][STAFF]

	assert_eq(upgraded["schema_version"], SaveData.SCHEMA_VERSION)
	assert_eq(upgraded_set["bound_skill"], "")
	assert_eq(upgraded_set["trigger"], {})


func test_a_version_32_document_loads_with_all_its_runes() -> void:
	var loaded := assert_loaded(read_document(SaveFixture.through_json(_version_32_document())))

	var rune_set := loaded.meta_progression.staff_runes.get_set(STAFF)
	assert_eq(rune_set.skill_rune_id, &"fireball")
	assert_eq(rune_set.get_support(0).rune_id, &"pierce")
	assert_eq(rune_set.bound_skill_rune_id, &"")
	assert_eq(rune_set.trigger_rune_id, &"")


func test_the_upgrade_leaves_the_old_document_alone() -> void:
	var old_document := _version_32_document()

	SaveMigration.upgrade(old_document)

	assert_eq(old_document["schema_version"], 32)
	assert_false(old_document["meta_progression"]["staff_runes"][STAFF].has("bound_skill"))


func test_a_boss_staff_with_bound_spell_trigger_and_a_trigger_stack_loads_through_the_file(
) -> void:
	var content := SaveFixture.load_content()
	var save_data := SaveFixture.rich_save()
	var addition := save_data.holdings.add_equipment_to_storage(
		"warlock_staff", "boss-staff", ErrorCodes.GRID_NO_SPACE, "", content
	)
	var holdings := SaveFixture.holdings_with(
		{"rune_trigger_cadence_2": 3}, content, (addition as HoldingsAddition).holdings
	)
	var rune_set := StaffRuneSet.create(&"fireball").with_bound_skill(&"pulse").with_trigger(
		&"trigger_crit", 1
	)
	save_data = save_data.with_holdings(holdings)
	save_data = save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(
			StaffRunes.create({"boss-staff": rune_set} as Dictionary[String, StaffRuneSet])
		)
	)

	var loaded := assert_loaded(read_document(SaveFixture.through_json(save_data.to_dict())))

	var loaded_set := loaded.meta_progression.staff_runes.get_set("boss-staff")
	assert_eq(loaded_set.skill_rune_id, &"fireball")
	assert_eq(loaded_set.bound_skill_rune_id, &"pulse")
	assert_eq(loaded_set.trigger_rune_id, &"trigger_crit")
	assert_eq(loaded.holdings.count_of("rune_trigger_cadence_2"), 3)


func test_a_current_document_keeps_its_bound_spell_and_trigger() -> void:
	var save_data := SaveFixture.rich_save()
	var rune_set := StaffRuneSet.create(&"fireball").with_bound_skill(&"pulse").with_trigger(
		&"trigger_crit", 3
	)
	var document := (
		save_data
		. with_meta_progression(
			save_data.meta_progression.with_staff_runes(
				StaffRunes.create({STAFF: rune_set} as Dictionary[String, StaffRuneSet])
			)
		)
		. to_dict()
	)

	var upgraded: Dictionary = SaveMigration.upgrade(document)

	assert_eq(upgraded["meta_progression"]["staff_runes"][STAFF]["bound_skill"], "pulse")
	assert_eq(
		upgraded["meta_progression"]["staff_runes"][STAFF]["trigger"],
		{"rune": "trigger_crit", "level": 3}
	)
