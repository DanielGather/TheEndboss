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
# - Die Instanz-ID kommt nicht mehr von außen (in der Referenz `boss-loot-<uuid>` aus der Edge
#   Function), sondern aus dem Zähler `boss_loot_claim_count` im Zustand: `boss-loot-<n>`. Der Plan
#   bildet die ID, `apply_boss_loot_claim` erhöht den Zähler (Beschluss 27). Die Tests, die in der
#   Referenz eine ID mitgeben, prüfen deshalb die ID aus dem Zähler.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const WARLOCK: String = "warlock"

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _state(
	storage_grid: Array[GridItemEntry], boss_loot_claim_count: int = 0
) -> BossLootClaimState:
	return BossLootClaimState.create(ItemHoldings.create([], storage_grid), boss_loot_claim_count)


func _claim(
	state: BossLootClaimState, boss_id: String, item_id: String, content: GameContent = null
) -> Outcome:
	var used_content := _game_content if content == null else content
	return BossLootClaim.plan_boss_loot_claim(state, boss_id, item_id, used_content)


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


## Plan prüfen und ausführen; das Ergebnis ist der neue Zustand.
func _claimed(state: BossLootClaimState, boss_id: String, item_id: String) -> BossLootClaimState:
	var outcome := _claim(state, boss_id, item_id)
	assert_true(outcome.is_ok, "erwartet einen gültigen Plan, bekam %s" % outcome.code)
	return BossLootClaim.apply_boss_loot_claim(state, outcome as BossLootClaimPlan)


func test_it_puts_the_chosen_item_with_the_instance_id_of_the_counter_into_the_empty_storage(
) -> void:
	var outcome := _claim(_state([], 7), WARLOCK, "warlock_helm")

	assert_true(outcome.is_ok, "erwartet Erfolg, bekam %s" % outcome.code)
	assert_eq(
		GridFixture.describe((outcome as BossLootClaimPlan).holdings.storage_grid),
		["boss-loot-7:warlock_helm@0,0/0"]
	)


func test_it_leaves_existing_items_alone_and_does_not_change_its_input() -> void:
	var existing: Array[GridItemEntry] = [
		GridItemEntry.create("crafted-0", "warlock_helm", 0, 0, 0)
	]

	var outcome := _claim(_state(existing, 2), WARLOCK, "warlock_ring")

	assert_true(outcome.is_ok, "erwartet Erfolg, bekam %s" % outcome.code)
	var storage_grid := (outcome as BossLootClaimPlan).holdings.storage_grid
	assert_eq(storage_grid.size(), 2)
	assert_eq(GridFixture.describe(storage_grid).slice(0, 1), ["crafted-0:warlock_helm@0,0/0"])
	assert_eq(GridFixture.describe(existing), ["crafted-0:warlock_helm@0,0/0"])


func test_it_rejects_an_unknown_boss() -> void:
	var outcome := _claim(_state([]), "no_such_boss", "warlock_helm")

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.BOSS_LOOT_UNKNOWN_BOSS)
	assert_eq(outcome.message, "Dieser Boss hat keine Beute.")


func test_it_rejects_an_item_that_does_not_belong_to_the_bosses_loot() -> void:
	var equipment_of_another_source := _claim(_state([]), WARLOCK, "iron_hat")
	var resource_item := _claim(_state([]), WARLOCK, "ingot_copper")

	assert_eq(equipment_of_another_source.code, ErrorCodes.BOSS_LOOT_ITEM_NOT_DROPPABLE)
	assert_eq(resource_item.code, ErrorCodes.BOSS_LOOT_ITEM_NOT_DROPPABLE)
	assert_eq(
		equipment_of_another_source.message, "Dieses Item gehört nicht zur Beute dieses Bosses."
	)


func test_it_reports_a_full_storage_instead_of_losing_the_item() -> void:
	var outcome := _claim(_state(_ring_filled_storage()), WARLOCK, "warlock_helm")

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.BOSS_LOOT_NO_STORAGE_SPACE)
	assert_eq(outcome.message, "Im Lager ist kein Platz mehr für dieses Item.")


# Zusätze: Fälle ohne TS-Vorlage


func test_it_checks_the_boss_before_the_item() -> void:
	var outcome := _claim(_state([]), "no_such_boss", "does_not_exist")

	assert_eq(outcome.code, ErrorCodes.BOSS_LOOT_UNKNOWN_BOSS)


func test_an_item_with_a_drop_chance_of_0_can_still_be_claimed() -> void:
	# Ob es angeboten wurde, prüft niemand (siehe BossLootClaim), nur ob es zur Beute gehört.
	var content := ContentFixture.build_content()
	var loot_table := BossLootFixture.table(
		[BossLootFixture.drop("iron_hat", 0.0)] as Array[BossLootDrop], 1
	)
	loot_table.boss_id = "test_boss"
	content.boss_loot_tables = [loot_table] as Array[BossLootTable]

	var outcome := _claim(_state([]), "test_boss", "iron_hat", content)

	assert_true(outcome.is_ok, "erwartet Erfolg, bekam %s" % outcome.code)


func test_the_chosen_item_goes_to_the_first_free_spot_without_overlapping() -> void:
	var after_first := _claimed(_state([]), WARLOCK, "warlock_helm")
	var after_second := _claimed(after_first, WARLOCK, "warlock_helm")

	assert_eq(
		GridFixture.describe(after_second.holdings.storage_grid),
		["boss-loot-0:warlock_helm@0,0/0", "boss-loot-1:warlock_helm@2,0/0"]
	)
	var layout_check := InventoryGrid.validate_grid_layout(
		after_second.holdings.storage_grid,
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

	var outcome := _claim(_state([], 7), "test_boss", "iron_hat", content)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.GRID_UNKNOWN_ITEM)
	assert_push_error('Item "iron_hat" (Instanz "boss-loot-7")')


# Instanz-ID und Zähler (Beschluss 27)


func test_the_instance_id_is_boss_loot_followed_by_the_counter() -> void:
	var outcome := _claim(_state([], 12), WARLOCK, "warlock_ring")

	assert_eq((outcome as BossLootClaimPlan).instance_id, "boss-loot-12")
	assert_eq(BossLootClaim.INSTANCE_ID_PREFIX, "boss-loot-")


func test_two_claims_get_different_instance_ids() -> void:
	var after_first := _claimed(_state([]), WARLOCK, "warlock_ring")
	var second_plan := _claim(after_first, WARLOCK, "warlock_ring") as BossLootClaimPlan
	var first_id := after_first.holdings.storage_grid[0].instance_id

	assert_eq(first_id, "boss-loot-0")
	assert_eq(second_plan.instance_id, "boss-loot-1")
	assert_ne(first_id, second_plan.instance_id)


func test_applying_a_claim_raises_the_counter_by_one_and_takes_the_storage_of_the_plan() -> void:
	var state := _state([], 4)
	var plan := _claim(state, WARLOCK, "warlock_ring") as BossLootClaimPlan

	var claimed := BossLootClaim.apply_boss_loot_claim(state, plan)

	assert_eq(claimed.boss_loot_claim_count, 5)
	assert_same(claimed.holdings.storage_grid, plan.holdings.storage_grid)


func test_planning_and_applying_do_not_change_the_state_they_were_given() -> void:
	var state := _state([], 4)

	_claimed(state, WARLOCK, "warlock_ring")

	assert_eq(state.boss_loot_claim_count, 4)
	assert_eq(state.holdings.storage_grid.size(), 0)


func test_a_rejected_claim_does_not_use_up_an_instance_id() -> void:
	var state := _state(_ring_filled_storage(), 3)

	var rejected := _claim(state, WARLOCK, "warlock_helm")

	assert_eq(rejected.code, ErrorCodes.BOSS_LOOT_NO_STORAGE_SPACE)
	assert_eq(state.boss_loot_claim_count, 3, "nur apply zählt")


func test_a_claimed_id_never_equals_a_crafted_id_even_with_the_same_number() -> void:
	# Beide Zähler beginnen bei 0 und wachsen unabhängig: crafted-3 und boss-loot-3 sind
	# verschiedene Instanz-IDs und liegen nebeneinander im Lager.
	var crafted_state := CraftingState.create(
		SkillSet.create_initial(),
		SaveFixture.holdings_with({"ingot_copper": 10}, _game_content),
		AccountStats.create(3, 0.0, 0, 0, 0, 0)
	)
	# craft_copper_setting_frame braucht genau die 10 Kupferbarren: Danach liegt nur die Fassung da.
	var crafted_plan := JewelcraftingCraft.plan_jewelcrafting_craft(
		crafted_state, "craft_copper_setting_frame", _game_content
	)
	var crafted_holdings := (crafted_plan as JewelcraftingCraftPlan).holdings_after
	assert_eq(crafted_holdings.storage_grid[0].instance_id, "crafted-3")

	var claimed := _claimed(BossLootClaimState.create(crafted_holdings, 3), WARLOCK, "warlock_ring")

	assert_eq(claimed.holdings.storage_grid[1].instance_id, "boss-loot-3")
	assert_ne(
		claimed.holdings.storage_grid[0].instance_id, claimed.holdings.storage_grid[1].instance_id
	)
	var layout_check := InventoryGrid.validate_grid_layout(
		claimed.holdings.storage_grid,
		_game_content.inventory_grid_config.storage_grid_size,
		_game_content.get_equipment_shapes_by_item_id()
	)
	assert_true(layout_check.is_ok, layout_check.code)
