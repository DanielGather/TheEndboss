extends GutTest

# Portiert aus bossLootClaim.test.ts (TheIdle), 5 Tests "planBossLootClaim", in der Reihenfolge der
# Referenz. Zusätze ohne TS-Vorlage stehen darunter.
#
# Unterschiede zur Referenz:
# - Die Beutetabellen und Formen kommen aus `GameContent` statt aus Importen.
# - "raw_log_normal" (Holz entfällt) wird zu "ingot_copper" als "irgendein Ressourcen-Item".
# - Das Ergebnis ist ein `BossLootClaimPlan` (Erfolg) oder ein `Outcome` mit dem Code.
# - Fehlercodes und Meldungen sind 1:1 die der Referenz; "kein Platz" ist der übersetzte
#   GRID_NO_SPACE (BOSS_LOOT_NO_STORAGE_SPACE).

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const WARLOCK: String = "warlock"

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _claim(
	storage_grid: Array[GridItemEntry],
	boss_id: String,
	item_id: String,
	instance_id: String,
	content: GameContent = null
) -> Outcome:
	var used_content := _game_content if content == null else content
	return BossLootClaim.plan_boss_loot_claim(
		storage_grid, boss_id, item_id, instance_id, used_content
	)


## Das Lager komplett mit Ringen (1 Zelle) füllen, Größe aus der Config.
func _ring_filled_storage() -> Array[GridItemEntry]:
	var storage_size := _game_content.inventory_grid_config.storage_grid_size
	var filled_storage: Array[GridItemEntry] = []
	for row in storage_size.y:
		for column in storage_size.x:
			filled_storage.append(
				GridItemEntry.create("filler-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	return filled_storage


func test_it_puts_the_chosen_item_with_the_given_instance_id_into_the_empty_storage() -> void:
	var outcome := _claim([], WARLOCK, "warlock_helm", "boss-loot-1")

	assert_true(outcome.is_ok, "erwartet Erfolg, bekam %s" % outcome.code)
	assert_eq(
		GridFixture.describe((outcome as BossLootClaimPlan).storage_grid),
		["boss-loot-1:warlock_helm@0,0/0"]
	)


func test_it_leaves_existing_items_alone_and_does_not_change_its_input() -> void:
	var existing: Array[GridItemEntry] = [
		GridItemEntry.create("crafted-0", "warlock_helm", 0, 0, 0)
	]

	var outcome := _claim(existing, WARLOCK, "warlock_ring", "boss-loot-2")

	assert_true(outcome.is_ok, "erwartet Erfolg, bekam %s" % outcome.code)
	var storage_grid := (outcome as BossLootClaimPlan).storage_grid
	assert_eq(storage_grid.size(), 2)
	assert_eq(GridFixture.describe(storage_grid).slice(0, 1), ["crafted-0:warlock_helm@0,0/0"])
	assert_eq(GridFixture.describe(existing), ["crafted-0:warlock_helm@0,0/0"])


func test_it_rejects_an_unknown_boss() -> void:
	var outcome := _claim([], "no_such_boss", "warlock_helm", "boss-loot-1")

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.BOSS_LOOT_UNKNOWN_BOSS)
	assert_eq(outcome.message, "Dieser Boss hat keine Beute.")


func test_it_rejects_an_item_that_does_not_belong_to_the_bosses_loot() -> void:
	var equipment_of_another_source := _claim([], WARLOCK, "iron_hat", "boss-loot-1")
	var resource_item := _claim([], WARLOCK, "ingot_copper", "boss-loot-1")

	assert_eq(equipment_of_another_source.code, ErrorCodes.BOSS_LOOT_ITEM_NOT_DROPPABLE)
	assert_eq(resource_item.code, ErrorCodes.BOSS_LOOT_ITEM_NOT_DROPPABLE)
	assert_eq(
		equipment_of_another_source.message, "Dieses Item gehört nicht zur Beute dieses Bosses."
	)


func test_it_reports_a_full_storage_instead_of_losing_the_item() -> void:
	var outcome := _claim(_ring_filled_storage(), WARLOCK, "warlock_helm", "boss-loot-1")

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.BOSS_LOOT_NO_STORAGE_SPACE)
	assert_eq(outcome.message, "Im Lager ist kein Platz mehr für dieses Item.")


# Zusätze: Fälle ohne TS-Vorlage


func test_it_checks_the_boss_before_the_item() -> void:
	var outcome := _claim([], "no_such_boss", "does_not_exist", "boss-loot-1")

	assert_eq(outcome.code, ErrorCodes.BOSS_LOOT_UNKNOWN_BOSS)


func test_an_item_with_a_drop_chance_of_0_can_still_be_claimed() -> void:
	# Ob es angeboten wurde, prüft niemand (siehe BossLootClaim), nur ob es zur Beute gehört.
	var content := ContentFixture.build_content()
	var loot_table := BossLootFixture.table(
		[BossLootFixture.drop("iron_hat", 0.0)] as Array[BossLootDrop], 1
	)
	loot_table.boss_id = "test_boss"
	content.boss_loot_tables = [loot_table] as Array[BossLootTable]

	var outcome := _claim([], "test_boss", "iron_hat", "boss-loot-1", content)

	assert_true(outcome.is_ok, "erwartet Erfolg, bekam %s" % outcome.code)


func test_the_chosen_item_goes_to_the_first_free_spot_without_overlapping() -> void:
	var first := _claim([], WARLOCK, "warlock_helm", "boss-loot-1") as BossLootClaimPlan
	var second := _claim(first.storage_grid, WARLOCK, "warlock_helm", "boss-loot-2")

	assert_true(second.is_ok, second.code)
	var storage_grid := (second as BossLootClaimPlan).storage_grid
	assert_eq(
		GridFixture.describe(storage_grid),
		["boss-loot-1:warlock_helm@0,0/0", "boss-loot-2:warlock_helm@2,0/0"]
	)
	var layout_check := InventoryGrid.validate_grid_layout(
		storage_grid,
		_game_content.inventory_grid_config.storage_grid_size,
		_game_content.get_equipment_shapes_by_item_id()
	)
	assert_true(layout_check.is_ok, layout_check.code)


func test_an_item_of_the_table_without_a_shape_is_a_data_error_not_a_full_storage() -> void:
	# Nach GameContent.validate() unmöglich; hier mit einem absichtlich kaputten Inhalt.
	var content := ContentFixture.build_content()
	var loot_table := BossLootFixture.table(
		[BossLootFixture.drop("iron_hat", 1.0)] as Array[BossLootDrop], 1
	)
	loot_table.boss_id = "test_boss"
	content.boss_loot_tables = [loot_table] as Array[BossLootTable]
	(content.items[2] as GridEquipmentItemDef).shape = null

	var outcome := _claim([], "test_boss", "iron_hat", "boss-loot-7", content)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.GRID_UNKNOWN_ITEM)
	assert_push_error('Item "iron_hat" (Instanz "boss-loot-7")')
