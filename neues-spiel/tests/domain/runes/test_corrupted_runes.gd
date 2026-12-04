extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.6, Etappe 5): verderbte Runen als Einzelstücke –
# `CorruptedRune` (ein Stück mit seinen gewürfelten Daten) und `CorruptedRunes` (alle Stücke unter
# ihrer Instanz-ID, mit dem Zähler der Instanz-IDs).


func test_a_corrupted_rune_keeps_what_was_rolled() -> void:
	var rune := CorruptedRune.create(
		"corrupted-rune-0", &"pierce", 4, &"imbued", Element.Kind.FROST
	)

	assert_eq(rune.instance_id, "corrupted-rune-0")
	assert_eq(rune.rune_id, &"pierce")
	assert_eq(rune.level, 4)
	assert_eq(rune.bonus_id, &"imbued")
	assert_eq(rune.bonus_element, Element.Kind.FROST)
	assert_true(rune.has_bonus())


func test_without_a_bonus_the_rune_is_only_corrupted() -> void:
	var rune := CorruptedRune.create("corrupted-rune-1", &"pierce", 3)

	assert_false(rune.has_bonus())
	assert_eq(rune.bonus_id, &"")
	assert_eq(rune.bonus_element, Element.Kind.NONE)


func test_invalid_values_are_refused() -> void:
	assert_null(CorruptedRune.create("", &"pierce", 3), "ohne Instanz-ID")
	assert_null(CorruptedRune.create("corrupted-rune-0", &"", 3), "ohne Rune")
	assert_null(CorruptedRune.create("corrupted-rune-0", &"pierce", 0), "Stufe unter 1")


func test_a_new_rune_takes_the_next_instance_id_and_moves_the_counter() -> void:
	var empty := CorruptedRunes.create_empty()

	var one := empty.with_new_rune(&"pierce", 3)
	var two := one.with_new_rune(&"burst", 4, &"imbued", Element.Kind.FIRE)

	assert_eq(empty.next_instance_id(), "corrupted-rune-0")
	assert_eq(one.get_rune("corrupted-rune-0").rune_id, &"pierce")
	assert_eq(two.next_instance_id(), "corrupted-rune-2")
	assert_eq(two.get_rune("corrupted-rune-1").level, 4)
	assert_eq(two.get_rune("corrupted-rune-1").bonus_element, Element.Kind.FIRE)
	assert_true(empty.runes.is_empty(), "das Ausgangsobjekt bleibt unverändert")
	assert_null(two.get_rune("corrupted-rune-9"))


func test_a_removed_rune_is_gone_but_the_counter_stays() -> void:
	var store := CorruptedRunes.create_empty().with_new_rune(&"pierce", 3)

	var without := store.without_rune("corrupted-rune-0")

	assert_null(without.get_rune("corrupted-rune-0"))
	assert_eq(without.next_instance_id(), "corrupted-rune-1", "eine ID wird nie zweimal vergeben")
	assert_not_null(store.get_rune("corrupted-rune-0"))


func test_the_store_survives_the_json_round_trip() -> void:
	var store := CorruptedRunes.create_empty().with_new_rune(&"pierce", 3).with_new_rune(
		&"burst", 4, &"imbued", Element.Kind.LIGHTNING
	)

	var read := CorruptedRunes.from_dict(SaveFixture.through_json(store.to_dict()))

	assert_not_null(read)
	assert_eq(read.to_dict(), store.to_dict())
	assert_eq(read.next_rune_number, 2)
	assert_eq(read.get_rune("corrupted-rune-1").bonus_element, Element.Kind.LIGHTNING)
	assert_eq(read.get_rune("corrupted-rune-1").instance_id, "corrupted-rune-1")


func test_a_broken_document_is_refused() -> void:
	var valid := CorruptedRunes.create_empty().with_new_rune(&"pierce", 3).to_dict()
	assert_not_null(CorruptedRunes.from_dict(valid))
	assert_null(CorruptedRunes.from_dict([]))
	assert_null(CorruptedRunes.from_dict({"runes": {}}), "ohne Zähler")
	assert_null(CorruptedRunes.from_dict({"runes": {}, "next_rune_number": -1}))
	assert_null(CorruptedRunes.from_dict({"runes": [], "next_rune_number": 0}))
	for broken_field: String in ["rune", "level", "bonus", "bonus_element"]:
		var broken: Dictionary = valid.duplicate(true)
		broken["runes"]["corrupted-rune-0"][broken_field] = 1.5
		assert_null(CorruptedRunes.from_dict(broken), broken_field)
	var unknown_element: Dictionary = valid.duplicate(true)
	unknown_element["runes"]["corrupted-rune-0"]["bonus_element"] = "plasma"
	assert_null(CorruptedRunes.from_dict(unknown_element))
	var level_zero: Dictionary = valid.duplicate(true)
	level_zero["runes"]["corrupted-rune-0"]["level"] = 0
	assert_null(CorruptedRunes.from_dict(level_zero))
