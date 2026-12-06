extends GutTest
## `GearContentCheck`: was die Ausrüstungs-Beute nur zusammen mit dem übrigen Inhalt prüfen kann.
## Der kleine Inhalt der `ContentFixture` hat ein Ausrüstungsteil (`gear_head`, Kopf) und einen
## Dungeon; der Test hängt ihm Affixe und eine Quelle an und macht sie gezielt kaputt.

const SLOT = GridEquipmentItemDef.EquipmentSlot


func _stat(id: StringName) -> StatGearAffixDef:
	var affix := StatGearAffixDef.new()
	affix.id = id
	affix.display_name = String(id)
	affix.description = "+{w}"
	for tier in range(1, GearAffixDef.TIER_COUNT + 1):
		affix.tier_min_values.append(2.0 + 2.0 * (GearAffixDef.TIER_COUNT - tier))
		affix.tier_max_values.append(5.0 + 2.0 * (GearAffixDef.TIER_COUNT - tier))
	return affix


func _entry(id: StringName) -> GearAffixPoolEntry:
	var entry := GearAffixPoolEntry.new()
	entry.affix_id = id
	return entry


func _affixes() -> GearAffixConfig:
	var config := GearAffixConfig.new()
	var pierce := CountGearAffixDef.new()
	pierce.id = &"pierce"
	pierce.display_name = "Durchschlag"
	pierce.description = "+{w} Durchschlag"
	pierce.description_plural = "+{w} Durchschläge"
	config.affixes = [_stat(&"life"), _stat(&"barrier"), _stat(&"regen"), pierce]
	for slot: GridEquipmentItemDef.EquipmentSlot in GearAffixConfig.GEAR_SLOTS:
		var pool := GearAffixPoolDef.new()
		pool.equipment_slot = slot
		pool.base_values = [_entry(&"life")]
		pool.affixes = [_entry(&"barrier"), _entry(&"regen"), _entry(&"pierce")]
		config.pools.append(pool)
	return config


func _gear(piece_id: String) -> GearDropConfig:
	var window := GearTierWindowDef.new()
	var source := GearSourceDef.new()
	source.windows = [window]
	var piece := GearPieceWeight.new()
	piece.item_id = piece_id
	var gear := GearDropConfig.new()
	gear.source = source
	gear.pieces = [piece]
	return gear


## Der kleine Inhalt mit Affixen und einer Ausrüstungs-Beute im ersten Dungeon.
func _content(piece_id: String = "gear_head") -> GameContent:
	var content := ContentFixture.build_content()
	content.gear_affixes = _affixes()
	content.dungeon.dungeons[0].loot = DungeonLootConfig.new()
	content.dungeon.dungeons[0].loot.gear = _gear(piece_id)
	return content


func _gear_problems(content: GameContent) -> Array[String]:
	return GearContentCheck.find_problems(content)


func test_a_content_without_affixes_and_without_sources_has_nothing_to_check() -> void:
	assert_eq(_gear_problems(ContentFixture.build_content()), [] as Array[String])


func test_a_valid_gear_drop_passes_and_the_whole_content_stays_valid() -> void:
	var content := _content()

	assert_eq(_gear_problems(content), [] as Array[String])
	assert_eq(content.validate(), [] as Array[String])


func test_problems_of_the_affix_config_are_reported_with_its_name() -> void:
	var content := _content()
	content.gear_affixes.base_value_factor = 0.0

	assert_has(
		_gear_problems(content),
		"gear_affixes: base_value_factor muss endlich und größer als 0 sein (ist 0.0)."
	)


func test_a_piece_must_be_armour_or_jewellery_that_exists() -> void:
	var dungeon_id := ContentFixture.build_content().dungeon.dungeons[0].id

	assert_has(
		_gear_problems(_content("ghost")),
		'Dungeon "%s": gear: "ghost" ist kein Ausrüstungsteil.' % dungeon_id
	)
	assert_has(
		_gear_problems(_content("raw_ore_copper")),
		'Dungeon "%s": gear: "raw_ore_copper" ist kein Ausrüstungsteil.' % dungeon_id
	)


func test_a_staff_drop_must_be_a_staff() -> void:
	var content := _content()
	var staff := GearStaffDropDef.new()
	staff.item_id = "gear_head"
	content.dungeon.dungeons[0].loot.gear.staffs = [staff]
	content.dungeon.dungeons[0].loot.gear.staff_share_percent = 10.0

	assert_has(
		_gear_problems(content),
		'Dungeon "%s": gear: "gear_head" ist kein Stab.' % content.dungeon.dungeons[0].id
	)


func test_a_gate_must_name_a_count_affix() -> void:
	var content := _content()
	var gate := GearCountAffixGate.new()
	gate.affix_id = &"life"
	content.dungeon.dungeons[0].loot.gear.source.count_affix_gates = [gate]

	assert_has(
		_gear_problems(content),
		'Dungeon "%s": gear: "life" ist kein Stückzahl-Affix.' % content.dungeon.dungeons[0].id
	)


func test_a_source_without_its_count_affix_must_still_leave_two_affixes() -> void:
	var content := _content()
	var head_pool := content.gear_affixes.get_pool(SLOT.HEAD)
	head_pool.affixes = [_entry(&"barrier"), _entry(&"pierce")]

	assert_has(
		_gear_problems(content),
		(
			(
				'Dungeon "%s": gear: Item-Art HEAD: Mit dem Grundwert "life" bleiben nur 1 Affixe '
				+ "(nötig sind 2)."
			)
			% content.dungeon.dungeons[0].id
		)
	)

	var gate := GearCountAffixGate.new()
	gate.affix_id = &"pierce"
	content.dungeon.dungeons[0].loot.gear.source.count_affix_gates = [gate]
	assert_eq(_gear_problems(content), [] as Array[String])


func test_a_source_without_affixes_in_the_content_is_reported() -> void:
	var content := _content()
	content.gear_affixes = null

	assert_has(
		_gear_problems(content),
		'Dungeon "%s": gear: gear_affixes fehlt im GameContent.' % content.dungeon.dungeons[0].id
	)


func _starter(item_id: String, base_affix_id: StringName) -> GearStarterPieceDef:
	var starter := GearStarterPieceDef.new()
	starter.item_id = item_id
	starter.base_affix_id = base_affix_id
	return starter


func test_a_starter_piece_must_be_gear_with_one_of_its_base_values() -> void:
	var content := _content()
	content.gear_affixes.starter_pieces = [
		_starter("gear_head", &"life"), _starter("raw_ore_copper", &"life"), null
	]
	content.gear_affixes.starter_pieces.append(_starter("gear_head", &"barrier"))

	var problems := _gear_problems(content)

	assert_has(
		problems, 'gear_affixes: Start-Teil "raw_ore_copper" ist weder Rüstung noch Schmuck.'
	)
	assert_has(
		problems,
		'gear_affixes: Start-Teil "gear_head": "barrier" ist kein Grundwert seiner Item-Art.'
	)
	assert_has(problems, "gear_affixes: starter_pieces[2] fehlt.")
	assert_eq(problems.size(), 3, str(problems))
