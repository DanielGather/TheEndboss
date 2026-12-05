extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 6.2, Etappe 14): Ein Runenwort wird bekannt, wenn es zum
# ersten Mal in einem Stab entsteht (`RuneWordDiscovery.record_formed`), auch in einem Stab im
# Lager. Die Reihenfolge zählt; ein bekanntes Wort zählt nicht noch einmal.

const STAFF: String = "word-staff"

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _with_word_staff(save_data: SaveData, supports: Array[StringName]) -> SaveData:
	var addition := save_data.holdings.add_equipment_to_storage(
		"deathknight_rune_staff", STAFF, ErrorCodes.GRID_NO_SPACE, "", _content
	)
	var rune_set := StaffRuneSet.create(&"fireball")
	for slot_index in supports.size():
		rune_set = rune_set.with_support(slot_index, SocketedRune.create(supports[slot_index], 1))
	save_data = save_data.with_holdings((addition as HoldingsAddition).holdings)
	return save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(
			StaffRunes.create({STAFF: rune_set} as Dictionary[String, StaffRuneSet])
		)
	)


func test_a_word_formed_in_a_staff_becomes_known_once() -> void:
	var start := _with_word_staff(
		SaveData.create_new(_content), [&"multi_projectile", &"rapid_fire"] as Array[StringName]
	)
	assert_eq(start.meta_progression.known_rune_word_ids, PackedStringArray())

	var discovery := RuneWordDiscovery.record_formed(start, _content, null)

	assert_eq(discovery.new_word_ids, [&"barrage"] as Array[StringName])
	assert_eq(
		discovery.save_data.meta_progression.known_rune_word_ids, PackedStringArray(["barrage"])
	)
	var again := RuneWordDiscovery.record_formed(discovery.save_data, _content, null)
	assert_true(again.new_word_ids.is_empty(), "schon bekannt")
	assert_same(again.save_data, discovery.save_data, "ohne Neues derselbe Stand")


func test_the_wrong_order_discovers_nothing() -> void:
	var start := _with_word_staff(
		SaveData.create_new(_content), [&"rapid_fire", &"multi_projectile"] as Array[StringName]
	)

	var discovery := RuneWordDiscovery.record_formed(start, _content, null)

	assert_true(discovery.new_word_ids.is_empty())
	assert_same(discovery.save_data, start)


func test_two_words_in_one_staff_are_found_from_left_to_right() -> void:
	var start := _with_word_staff(
		SaveData.create_new(_content),
		[&"seeking", &"pierce", &"multi_projectile", &"rapid_fire"] as Array[StringName]
	)

	var discovery := RuneWordDiscovery.record_formed(start, _content, null)

	assert_eq(discovery.new_word_ids, [&"hunter", &"barrage"] as Array[StringName])


func test_find_unknown_keeps_the_order_of_the_catalog() -> void:
	var catalog := _content.runes.words
	var unknown := RuneWordDiscovery.find_unknown(PackedStringArray(["barrage"]), catalog)

	assert_eq(unknown.size(), catalog.words.size() - 1)
	assert_eq(unknown[0].id, catalog.words[1].id)
	assert_false(unknown.has(catalog.get_word(&"barrage")))


func test_the_runes_of_a_word_read_as_their_names() -> void:
	var word := _content.runes.words.get_word(&"barrage")
	var expected := (
		"%s → %s"
		% [
			_content.runes.get_support_rune(&"multi_projectile").display_name,
			_content.runes.get_support_rune(&"rapid_fire").display_name,
		]
	)

	assert_eq(RuneWordDiscovery.describe_runes(word, _content.runes, " → "), expected)
