extends SaveReaderTestCase

# Neu (PRD Barriere/Schwarzglut/Verderben 6.6, Etappe 5): verderbte Runen im Spielstand (Schema 28):
# `meta_progression.corrupted_runes` und `instance_id` in jedem Runenplatz. Ein Spielstand der
# Version 27 lädt unverändert; die Prüfung gegen den Inhalt verlangt zu jedem Stück seine Daten, und
# beim Laden räumt `StaffRuneCleanup` Stücke aus verschwundenen Stäben und Daten ohne Stück auf. Der
# Lehrlingsstab hat 1 Platz für Unterstützungs-Runen.

const STAFF_ID: String = "test-staff"

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


## Der reiche Spielstand mit Lehrlingsstab (Durchbohren 2 im Platz) im aktiven Raster.
func _save_with_ordinary_rune() -> SaveData:
	var save_data := SaveFixture.with_staff(SaveFixture.rich_save(), _content)
	var runes := save_data.meta_progression.staff_runes
	var rune_set := runes.get_set(STAFF_ID).with_support(0, SocketedRune.create(&"pierce", 2))
	return save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(runes.with_set(STAFF_ID, rune_set))
	)


## Dieser Spielstand mit einem verderbten Stück im Lager (bei Spalte 8, Zeile 0).
func _with_piece_in_storage(
	save_data: SaveData, rune_id: StringName, level: int, column: int = 8
) -> SaveData:
	var store := save_data.meta_progression.corrupted_runes
	var storage: Array[GridItemEntry] = save_data.storage_grid.duplicate()
	storage.append(
		GridItemEntry.create(
			store.next_instance_id(), CorruptedRuneItemDef.item_id_for(rune_id, level), column, 0, 0
		)
	)
	return save_data.with_storage_grid(storage).with_meta_progression(
		save_data.meta_progression.with_corrupted_runes(store.with_new_rune(rune_id, level))
	)


## Dieser Spielstand mit einem verderbten Stück im Platz des Lehrlingsstabs (Stab `staff_id`).
func _with_piece_in_staff(
	save_data: SaveData, rune_id: StringName, level: int, staff_id: String = STAFF_ID
) -> SaveData:
	var meta := save_data.meta_progression
	var store := meta.corrupted_runes
	var socketed := SocketedRune.create(rune_id, level, store.next_instance_id())
	var rune_set := meta.staff_runes.get_set(staff_id).with_skill(&"fireball").with_support(
		0, socketed
	)
	return save_data.with_meta_progression(
		meta.with_staff_runes(meta.staff_runes.with_set(staff_id, rune_set)).with_corrupted_runes(
			store.with_new_rune(rune_id, level, &"element_imprint", Element.Kind.FROST)
		)
	)


func test_the_schema_is_version_28() -> void:
	assert_eq(SaveData.SCHEMA_VERSION, 28)
	assert_eq(SaveFixture.rich_document()["schema_version"], 28)


func test_a_version_27_document_loads_unchanged() -> void:
	var current := assert_loaded(read_document(_save_with_ordinary_rune().to_dict(), _content))
	var old_document := current.to_dict()
	old_document["schema_version"] = 27
	old_document["meta_progression"].erase("corrupted_runes")
	for support: Dictionary in old_document["meta_progression"]["staff_runes"][STAFF_ID]["supports"]:
		support.erase("instance_id")

	var upgraded: Dictionary = SaveMigration.upgrade(old_document)
	var loaded := assert_loaded(read_document(SaveFixture.through_json(old_document), _content))

	assert_eq(upgraded["meta_progression"]["corrupted_runes"], {"runes": {}, "next_rune_number": 0})
	assert_eq(
		upgraded["meta_progression"]["staff_runes"][STAFF_ID]["supports"],
		[{"slot": 0, "rune": "pierce", "level": 2, "instance_id": ""}]
	)
	assert_eq(SaveMigration.upgrade(upgraded), upgraded, "idempotent")
	assert_eq(loaded.to_dict(), current.to_dict(), "kein Wert ändert sich")
	assert_eq(loaded.meta_progression.corrupted_runes.runes.size(), 0)


func test_pieces_in_the_storage_and_in_a_staff_survive_the_json_round_trip() -> void:
	var save_data := _with_piece_in_storage(
		_with_piece_in_staff(
			SaveFixture.with_staff(SaveFixture.rich_save(), _content), &"burst", 4
		),
		&"pierce",
		3
	)

	var loaded := assert_loaded(
		read_document(SaveFixture.through_json(save_data.to_dict()), _content)
	)

	assert_eq(loaded.to_dict(), save_data.to_dict())
	var store := loaded.meta_progression.corrupted_runes
	assert_eq(store.get_rune("corrupted-rune-0").bonus_element, Element.Kind.FROST)
	assert_eq(store.get_rune("corrupted-rune-1").rune_id, &"pierce")
	var socketed := loaded.meta_progression.staff_runes.get_set(STAFF_ID).get_support(0)
	assert_eq(socketed.instance_id, "corrupted-rune-0")
	assert_eq(loaded.holdings.find_entry("corrupted-rune-1").item_id, "corrupted_rune_pierce_3")


func test_a_broken_block_of_corrupted_runes_is_a_structure_error() -> void:
	var document := SaveFixture.rich_document()
	document["meta_progression"]["corrupted_runes"] = {"runes": {}}

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_CORRUPTED_RUNES, "corrupted_runes"
	)


func test_a_slot_without_an_instance_id_text_is_a_structure_error() -> void:
	var document := _save_with_ordinary_rune().to_dict()
	document["meta_progression"]["staff_runes"][STAFF_ID]["supports"][0]["instance_id"] = 3

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STAFF_RUNES, "staff_runes")


func test_a_piece_in_the_storage_without_its_data_is_rejected() -> void:
	var document := _with_piece_in_storage(SaveFixture.rich_save(), &"pierce", 3).to_dict()
	document["meta_progression"]["corrupted_runes"]["runes"].clear()

	assert_rejected(
		read_document(document, _content),
		ErrorCodes.SAVE_CORRUPTED_RUNE_UNKNOWN_INSTANCE,
		"corrupted-rune-0"
	)


func test_data_that_does_not_match_the_piece_is_rejected() -> void:
	var document := _with_piece_in_storage(SaveFixture.rich_save(), &"pierce", 3).to_dict()
	document["meta_progression"]["corrupted_runes"]["runes"]["corrupted-rune-0"]["level"] = 2

	assert_rejected(
		read_document(document, _content),
		ErrorCodes.SAVE_CORRUPTED_RUNE_UNKNOWN_INSTANCE,
		"corrupted-rune-0"
	)


func test_an_unknown_bonus_or_a_wrong_element_is_rejected() -> void:
	# Neu (Etappe 6): Der Bonus muss in `RuneCorruptionConfig.bonuses` stehen, sein Element passen.
	var save_data := _with_piece_in_staff(
		SaveFixture.with_staff(SaveFixture.rich_save(), _content), &"burst", 4
	)
	var cases: Array[Dictionary] = [
		{"bonus": "imbued", "bonus_element": "frost"},
		{"bonus": "element_imprint", "bonus_element": "none"},
		{"bonus": "unleashed", "bonus_element": "fire"},
		{"bonus": "", "bonus_element": "fire"},
	]
	for broken: Dictionary in cases:
		var document := save_data.to_dict()
		document["meta_progression"]["corrupted_runes"]["runes"]["corrupted-rune-0"].merge(
			broken, true
		)
		assert_rejected(
			read_document(document, _content),
			ErrorCodes.SAVE_CORRUPTED_RUNE_UNKNOWN_BONUS,
			"corrupted-rune-0"
		)


func test_a_socketed_piece_without_its_data_is_rejected() -> void:
	var save_data := _with_piece_in_staff(
		SaveFixture.with_staff(SaveFixture.rich_save(), _content), &"burst", 4
	)
	var document := save_data.to_dict()
	document["meta_progression"]["corrupted_runes"]["runes"].clear()

	assert_rejected(
		read_document(document, _content),
		ErrorCodes.SAVE_CORRUPTED_RUNE_UNKNOWN_INSTANCE,
		"corrupted-rune-0"
	)


func test_one_piece_in_two_places_is_rejected() -> void:
	var save_data := _with_piece_in_staff(
		SaveFixture.with_staff(SaveFixture.rich_save(), _content), &"burst", 4
	)
	var storage: Array[GridItemEntry] = save_data.storage_grid.duplicate()
	storage.append(GridItemEntry.create("corrupted-rune-0", "corrupted_rune_burst_4", 8, 0, 0))

	assert_rejected(
		read_document(save_data.with_storage_grid(storage).to_dict(), _content),
		ErrorCodes.SAVE_CORRUPTED_RUNE_UNKNOWN_INSTANCE,
		"corrupted-rune-0"
	)


func test_an_instance_id_above_the_counter_is_rejected() -> void:
	var document := _with_piece_in_storage(SaveFixture.rich_save(), &"pierce", 3).to_dict()
	document["meta_progression"]["corrupted_runes"]["next_rune_number"] = 0

	assert_rejected(
		read_document(document, _content),
		ErrorCodes.SAVE_CORRUPTED_RUNE_UNKNOWN_INSTANCE,
		"corrupted-rune-0"
	)


func test_a_piece_of_a_vanished_staff_returns_to_the_storage_with_its_data() -> void:
	var save_data := _with_piece_in_staff(SaveFixture.rich_save(), &"burst", 4, "gone")

	var cleaned := StaffRuneCleanup.clean(save_data, _content)

	assert_false(cleaned.meta_progression.staff_runes.has_runes("gone"))
	assert_eq(cleaned.holdings.find_entry("corrupted-rune-0").item_id, "corrupted_rune_burst_4")
	assert_not_null(cleaned.meta_progression.corrupted_runes.get_rune("corrupted-rune-0"))
	assert_loaded(read_document(cleaned.to_dict(), _content))


func test_a_piece_without_room_is_lost_with_its_data() -> void:
	var with_piece := _with_piece_in_staff(SaveData.create_new(_content), &"burst", 4, "gone")
	var save_data := SaveFixture.with_no_room(with_piece, _content)

	var cleaned := StaffRuneCleanup.clean(save_data, _content)

	assert_false(cleaned.holdings.has_instance("corrupted-rune-0"))
	assert_null(cleaned.meta_progression.corrupted_runes.get_rune("corrupted-rune-0"))
	assert_loaded(read_document(cleaned.to_dict(), _content))


func test_data_without_a_piece_is_dropped_when_loading() -> void:
	var save_data := SaveFixture.rich_save()
	save_data = save_data.with_meta_progression(
		save_data.meta_progression.with_corrupted_runes(
			CorruptedRunes.create_empty().with_new_rune(&"pierce", 3)
		)
	)

	var loaded := assert_loaded(read_document(save_data.to_dict(), _content))

	assert_eq(loaded.meta_progression.corrupted_runes.runes.size(), 0)
	assert_eq(loaded.meta_progression.corrupted_runes.next_rune_number, 1, "der Zähler bleibt")


func test_every_change_of_the_meta_progression_keeps_the_pieces() -> void:
	var store := CorruptedRunes.create_empty().with_new_rune(&"pierce", 3)
	var meta := MetaProgressionState.create_empty().with_corrupted_runes(store)

	assert_same(meta.with_kill_count(5).corrupted_runes, store)
	assert_same(meta.with_relics(RelicHoldings.create_empty()).corrupted_runes, store)
	assert_same(meta.with_staff_runes(StaffRunes.create_empty()).corrupted_runes, store)


func test_both_resets_drop_the_pieces_with_the_inventory() -> void:
	var store := CorruptedRunes.create_empty().with_new_rune(&"pierce", 3)
	var meta := MetaProgressionState.create_empty().with_corrupted_runes(store)
	var config := _content.meta_progression.reset

	assert_eq(MetaProgressionReset.on_soft_reset(meta, config).corrupted_runes.runes.size(), 0)
	assert_eq(MetaProgressionReset.on_hard_reset(meta, config).corrupted_runes.runes.size(), 0)


func test_a_piece_in_the_ore_bag_survives_saving_and_loading() -> void:
	var save_data := SaveFixture.rich_save()
	var bag_id := "starter-bag-0-bag_ore"
	var bag_entries: Array[GridItemEntry] = save_data.holdings.get_bag_entries(bag_id).duplicate()
	bag_entries.append(GridItemEntry.create("corrupted-rune-0", "corrupted_rune_pierce_3", 1, 0, 0))
	save_data = save_data.with_holdings(save_data.holdings.with_bag_entries(bag_id, bag_entries))
	save_data = save_data.with_meta_progression(
		save_data.meta_progression.with_corrupted_runes(
			CorruptedRunes.create_empty().with_new_rune(&"pierce", 3)
		)
	)

	var loaded := assert_loaded(
		read_document(SaveFixture.through_json(save_data.to_dict()), _content)
	)

	assert_eq(loaded.holdings.find_container_id("corrupted-rune-0"), bag_id)
	assert_not_null(loaded.meta_progression.corrupted_runes.get_rune("corrupted-rune-0"))
