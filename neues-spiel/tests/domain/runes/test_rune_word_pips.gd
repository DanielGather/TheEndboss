extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 6.4, Etappe 15): Im Raster zeigen die Punkte am Stab
# (`SocketPips`) die Runenplätze; die Punkte eines Runenworts sind verbunden, die Linie in der Farbe
# des Worts. Punkt 0 ist die Fertigkeits-Rune, Punkt n + 1 der Unterstützungs-Platz n.

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _pips(supports: Array[StringName]) -> RuneWordPips:
	var staff := _content.get_item("iron_staff_volley") as StaffItemDef
	var rune_set := StaffRuneSet.create(&"fireball")
	for slot_index in supports.size():
		rune_set = rune_set.with_support(slot_index, SocketedRune.create(supports[slot_index], 1))
	return RuneWordPips.build(staff, ItemQuality.Tier.NORMAL, rune_set, _content, "staff-1")


func test_the_pips_of_a_word_are_linked_in_its_color() -> void:
	var pips := _pips([&"multi_projectile", &"rapid_fire"] as Array[StringName])

	assert_eq(pips.links, PackedInt32Array([1]))
	assert_eq(
		pips.link_colors, PackedColorArray([_content.runes.words.get_word(&"barrage").accent_color])
	)
	var staff := _content.get_item("iron_staff_volley") as StaffItemDef
	var rune_set := StaffRuneSet.create(&"fireball")
	rune_set = rune_set.with_support(0, SocketedRune.create(&"multi_projectile", 1))
	rune_set = rune_set.with_support(1, SocketedRune.create(&"rapid_fire", 1))
	assert_eq(
		pips.colors,
		RuneTexts.build_pip_colors(staff, ItemQuality.Tier.NORMAL, rune_set, _content, "staff-1")
	)


func test_the_reverse_order_links_no_pips() -> void:
	var pips := _pips([&"rapid_fire", &"multi_projectile"] as Array[StringName])

	assert_eq(pips.links, PackedInt32Array())
	assert_eq(pips.link_colors, PackedColorArray())


func test_a_staff_without_a_skill_rune_has_no_links() -> void:
	var staff := _content.get_item("iron_staff_volley") as StaffItemDef
	var pips := RuneWordPips.build(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(&""), _content, "staff-1"
	)

	assert_eq(pips.links, PackedInt32Array())
