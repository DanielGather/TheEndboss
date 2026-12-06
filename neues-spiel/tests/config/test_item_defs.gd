extends GutTest

# Portiert aus items.config.test.ts (TheIdle), 6 Tests, mit diesen Abweichungen (Regel 4):
# - "accepts the real config as shipped": lädt alle Item-.tres und ruft validate() auf.
# - "rejects a duplicate id": braucht die ganze Item-Liste, steht deshalb in test_game_content.gd.
# - "lets necklaces and rings occupy exactly one inventory cell": Hals- und Ringitems sind in der
#   Referenz Boss-Beute (Warlock-Halskette und -Ring), sie kamen mit den Boss-Items in Phase 4a.
# - "rejects an equipment item without an equipment_slot": das Feld heißt hier `equipment_slot` und
#   steht bei fehlender Angabe auf UNSET, validate() meldet es.
# - "rejects a resource item with an equipment_slot set": entfällt als Laufzeittest, weil
#   `StackableItemDef` weder Ausrüstungsart noch Form kennt. Ein Test sichert das ab.
# Dazu kommen Zusätze ohne TS-Vorlage (Pflichtfeld shape und stats, Werte der Referenz).

const ITEMS_DIRECTORY: String = "res://src/config/items"
const CLOSE_ENOUGH: float = 0.0001

# Erwartung aus ITEM_DEFS (items.config.ts) und EQUIPMENT_ITEM_DEFS (equipment.config.ts) in
# TheIdle. Die Holz- und Brett-Items entfallen mit den Idle-Modulen.
const EXPECTED_RESOURCES: Dictionary[String, Array] = {
	"raw_ore_copper": ["Kupfererz", "ore-copper"],
	"raw_ore_iron": ["Eisenerz", "ore-iron"],
	"raw_ore_mithril": ["Mithril-Erz", "ore-mithril"],
	"ingot_copper": ["Kupferbarren", "ingot-copper"],
	"ingot_iron": ["Eisenbarren", "ingot-iron"],
	"ingot_mithril": ["Mithril-Barren", "ingot-mithril"],
	"glow_coal": ["Glutkohle", "material-glow-coal"],
	"bone_dust": ["Knochen", "material-bone-dust"],
	"spirit_essence": ["Geisteressenz", "material-spirit-essence"],
	# PRD Barriere/Schwarzglut/Verderben 5 (neu, ohne TS-Vorlage).
	"black_ember": ["Schwarzglut", "material-black-ember"],
	"essence_small": ["Kleine Essenz", "material-essence-small"],
	"essence_medium": ["Mittlere Essenz", "material-essence-medium"],
	"essence_large": ["Große Essenz", "material-essence-large"],
	"essence_splendid": ["Prächtige Essenz", "material-essence-splendid"],
	"essence_superior": ["Überragende Essenz", "material-essence-superior"],
	"essence_glorious": ["Glorreiche Essenz", "material-essence-glorious"],
	# PRD Zauber, Auslöser, Runenwörter 6.2 (neu, ohne TS-Vorlage).
	"rune_tablet": ["Runentafel", "material-rune-tablet"],
}


func _load_equipment_by_id() -> Dictionary[String, GridEquipmentItemDef]:
	var equipment_by_id: Dictionary[String, GridEquipmentItemDef] = {}
	for loaded_item in ResourceScan.load_all_of_class(ITEMS_DIRECTORY, GridEquipmentItemDef):
		var equipment := loaded_item as GridEquipmentItemDef
		equipment_by_id[equipment.id] = equipment
	return equipment_by_id


func _build_equipment() -> GridEquipmentItemDef:
	var equipment := GridEquipmentItemDef.new()
	equipment.id = "test_hat"
	equipment.display_name = "Testhut"
	equipment.icon_ref = "equip-head"
	equipment.equipment_slot = GridEquipmentItemDef.EquipmentSlot.HEAD
	equipment.shape = ItemShape.from_rows(PackedStringArray(["XX", "XX"]))
	equipment.stats = StatBlock.with_values({Stats.StatKey.MAX_HP: 5.0})
	return equipment


func _build_stackable() -> StackableItemDef:
	var stackable := StackableItemDef.new()
	stackable.id = "test_ore"
	stackable.display_name = "Testerz"
	stackable.icon_ref = "ore-test"
	return stackable


func _assert_stats(
	equipment: GridEquipmentItemDef, expected: Dictionary[Stats.StatKey, float]
) -> void:
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		var expected_value: float = expected.get(stat_key, 0.0)
		assert_almost_eq(
			equipment.stats.get_value(stat_key),
			expected_value,
			CLOSE_ENOUGH,
			"%s %s" % [equipment.id, Stats.get_key_name(stat_key)]
		)


# items.config.test.ts


func test_all_item_files_are_valid() -> void:
	var stackables := ResourceScan.load_all_of_class(ITEMS_DIRECTORY, StackableItemDef)
	var equipment_items := ResourceScan.load_all_of_class(ITEMS_DIRECTORY, GridEquipmentItemDef)

	assert_gt(stackables.size(), 0, "Keine StackableItemDef-.tres unter %s" % ITEMS_DIRECTORY)
	assert_gt(
		equipment_items.size(), 0, "Keine GridEquipmentItemDef-.tres unter %s" % ITEMS_DIRECTORY
	)
	for item: Resource in stackables + equipment_items:
		assert_eq((item as ItemDef).validate(), [] as Array[String], item.resource_path)


## Die Kupferkette ist laut PRD Juwelier v2 bewusst 1x2 (senkrecht) und deshalb ausgenommen, mit ihr
## das neutrale Amulett, das ihre Form und ihr Bild übernimmt (PRD Item-Affixe 4.2).
func test_necklaces_and_rings_occupy_exactly_one_inventory_cell() -> void:
	var jewelry_slots := [
		GridEquipmentItemDef.EquipmentSlot.NECK, GridEquipmentItemDef.EquipmentSlot.RING
	]
	var found_slots: Array[int] = []
	for equipment: GridEquipmentItemDef in _load_equipment_by_id().values():
		if equipment.equipment_slot in jewelry_slots:
			found_slots.append(equipment.equipment_slot)
			if not equipment.id in ["copper_necklace", "gear_neck"]:
				assert_eq(equipment.shape.rows, PackedStringArray(["X"]), equipment.id)

	# Vier Halsketten (Warlock, Deathknight, Kupferkette, Amulett) und fünf Ringe (Warlock,
	# Deathknight, Kupferring, Siegelring, neutraler Ring); sonst liefe die Schleife oben ins Leere.
	found_slots.sort()
	var neck_slot := GridEquipmentItemDef.EquipmentSlot.NECK
	var ring_slot := GridEquipmentItemDef.EquipmentSlot.RING
	assert_eq(
		found_slots,
		(
			[
				neck_slot,
				neck_slot,
				neck_slot,
				neck_slot,
				ring_slot,
				ring_slot,
				ring_slot,
				ring_slot,
				ring_slot
			]
			as Array[int]
		)
	)


func test_equipment_without_an_equipment_slot_is_rejected() -> void:
	var equipment := _build_equipment()
	equipment.equipment_slot = GridEquipmentItemDef.EquipmentSlot.UNSET

	var problems := equipment.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "equipment_slot")


func test_a_resource_item_has_neither_equipment_slot_nor_shape() -> void:
	var stackable := _build_stackable()

	assert_false("equipment_slot" in stackable)
	assert_false("shape" in stackable)
	assert_false("stats" in stackable)


func test_an_empty_icon_ref_is_rejected() -> void:
	var stackable := _build_stackable()
	stackable.icon_ref = ""

	var problems := stackable.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "icon_ref")


# Zusätze


func test_valid_items_have_no_problems() -> void:
	assert_eq(_build_stackable().validate(), [] as Array[String])
	assert_eq(_build_equipment().validate(), [] as Array[String])


func test_an_item_without_id_or_display_name_is_rejected() -> void:
	var stackable := _build_stackable()
	stackable.id = ""
	stackable.display_name = ""

	var problems := stackable.validate()

	assert_eq(problems.size(), 2)
	assert_string_contains(problems[0], "id")
	assert_string_contains(problems[1], "display_name")


func test_equipment_without_shape_is_rejected() -> void:
	var equipment := _build_equipment()
	equipment.shape = null

	var problems := equipment.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "shape")


func test_equipment_with_an_invalid_shape_names_the_cause() -> void:
	var equipment := _build_equipment()
	equipment.shape = ItemShape.from_rows(PackedStringArray(["X", "XX"]))

	var problems := equipment.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "shape")
	assert_string_contains(problems[0], "unterschiedlich lang")


func test_equipment_without_stats_is_rejected() -> void:
	var equipment := _build_equipment()
	equipment.stats = null

	var problems := equipment.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "stats")


func test_equipment_with_non_finite_stats_is_rejected() -> void:
	var equipment := _build_equipment()
	equipment.stats.max_hp = INF

	var problems := equipment.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "stats")


func test_resource_items_have_the_values_of_the_reference_project() -> void:
	var found_ids: Array[String] = []
	for loaded_item in ResourceScan.load_all_of_class(ITEMS_DIRECTORY, StackableItemDef):
		var stackable := loaded_item as StackableItemDef
		found_ids.append(stackable.id)
		assert_true(EXPECTED_RESOURCES.has(stackable.id), "unerwartetes Item %s" % stackable.id)
		if not EXPECTED_RESOURCES.has(stackable.id):
			continue
		assert_eq(stackable.display_name, EXPECTED_RESOURCES[stackable.id][0], stackable.id)
		assert_eq(stackable.icon_ref, EXPECTED_RESOURCES[stackable.id][1], stackable.id)

	found_ids.sort()
	assert_eq(
		found_ids,
		[
			"black_ember",
			"bone_dust",
			"essence_glorious",
			"essence_large",
			"essence_medium",
			"essence_small",
			"essence_splendid",
			"essence_superior",
			"glow_coal",
			"ingot_copper",
			"ingot_iron",
			"ingot_mithril",
			"raw_ore_copper",
			"raw_ore_iron",
			"raw_ore_mithril",
			"rune_tablet",
			"spirit_essence"
		]
	)


func test_equipment_has_the_five_copper_pieces_with_slot_shape_and_icon_of_the_reference() -> void:
	var equipment_by_id := _load_equipment_by_id()
	var slot := GridEquipmentItemDef.EquipmentSlot

	for copper_id: String in [
		"copper_boots", "copper_gloves", "copper_legs", "iron_hat", "iron_shoulders"
	]:
		assert_has(equipment_by_id, copper_id)
	if not equipment_by_id.has("iron_hat") or equipment_by_id.size() < 5:
		return

	var expected: Array = [
		["iron_hat", "Kupferhut", "equip-head", slot.HEAD, ["XX", "XX"]],
		["iron_shoulders", "Kupferschultern", "equip-shoulders", slot.SHOULDERS, ["XXX"]],
		["copper_gloves", "Kupferhandschuhe", "equip-hands", slot.HANDS, ["XX", "XX"]],
		["copper_legs", "Kupferbeinschienen", "equip-legs", slot.LEGS, ["XX", "XX", "XX"]],
		["copper_boots", "Kupferstiefel", "equip-feet", slot.FEET, ["X.", "XX"]],
	]
	for expected_item: Array in expected:
		var equipment := equipment_by_id[expected_item[0]]
		assert_eq(equipment.display_name, expected_item[1], equipment.id)
		# Seit den Formbildern (PRD Stäbe/Runen/Passivbaum 8.2) hat jedes Teil sein eigenes Bild;
		# `expected_item[2]` nennt weiter das Symbol der Referenz.
		assert_eq(equipment.icon_ref, "equip-%s" % equipment.id, equipment.id)
		assert_eq(equipment.equipment_slot, expected_item[3], equipment.id)
		assert_eq(equipment.shape.rows, PackedStringArray(expected_item[4]), equipment.id)


func test_equipment_has_the_stats_of_the_reference_project() -> void:
	# Erwartung aus EQUIPMENT_ITEM_DEFS (equipment.config.ts). Der Kupferhut hat dort 5 Leben und
	# 0,05 Leben/s (die Kommentare nennen +10 und +0,25), siehe docs/migration/NOTES.md.
	# Die zehn Warlock-Teile prüft test_boss_item_defs.gd, die acht Deathknight-Teile
	# test_deathknight_item_defs.gd, die fünf Eisenteile test_iron_gear.gd.
	var equipment_by_id := _load_equipment_by_id()
	if equipment_by_id.size() != 58:
		fail_test("Erwartet 58 Ausrüstungs-Items, gefunden: %d" % equipment_by_id.size())
		return

	_assert_stats(
		equipment_by_id["iron_hat"], {Stats.StatKey.MAX_HP: 5.0, Stats.StatKey.HP_REGEN: 0.05}
	)
	_assert_stats(
		equipment_by_id["iron_shoulders"],
		{Stats.StatKey.MAX_HP: 15.0, Stats.StatKey.HP_REGEN: 0.15}
	)
	_assert_stats(equipment_by_id["copper_gloves"], {Stats.StatKey.MAX_HP: 50.0})
	_assert_stats(
		equipment_by_id["copper_legs"],
		{
			Stats.StatKey.MAX_HP: 15.0,
			Stats.StatKey.HP_REGEN: 0.1,
			Stats.StatKey.ATTACK_DAMAGE: 0.1,
		}
	)
	_assert_stats(
		equipment_by_id["copper_boots"],
		{Stats.StatKey.HP_REGEN: 0.15, Stats.StatKey.MOVE_SPEED: 50.0}
	)


func test_the_grid_label_is_the_short_name_only_for_small_items() -> void:
	# PRD Inventar 3.1: bis `short_label_max_cells` Felder der Kurzname, sonst der volle Name.
	var item := StackableItemDef.new()
	item.display_name = "Kupferring"
	item.short_name = "Ring"

	assert_eq(item.get_grid_label(1, 2), "Ring")
	assert_eq(item.get_grid_label(2, 2), "Ring")
	assert_eq(item.get_grid_label(3, 2), "Kupferring")


func test_the_grid_label_without_a_short_name_is_the_full_name() -> void:
	var item := StackableItemDef.new()
	item.display_name = "Kupferhut"

	assert_eq(item.get_grid_label(1, 2), "Kupferhut")
