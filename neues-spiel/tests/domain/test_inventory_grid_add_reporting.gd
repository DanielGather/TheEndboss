extends GutTest

# Neu, ohne TS-Vorlage: In TheIdle geben `addItemToGrid` und seine Aufrufer bei "kein Platz" und bei
# "keine Form" dasselbe `null` zurück; `planSmithingCraft` und `planBossLootClaim` machen daraus
# SMITHING_STORAGE_FULL bzw. BOSS_LOOT_NO_STORAGE_SPACE. `add_item_with_full_failure` ist diese
# Übersetzung an einer Stelle. Beschluss (Daniel, Phase 4a): GRID_NO_SPACE wird in den Code des
# Aufrufers übersetzt; GRID_UNKNOWN_ITEM kann nach `GameContent.validate()` nicht auftreten und wird
# darum mit Kontext geloggt und als Fehlschlag gemeldet, nicht verschluckt.

const FULL_CODE: String = "TEST_STORAGE_FULL"
const FULL_MESSAGE: String = "Das Lager ist voll"


func _add(entries: Array[GridItemEntry], item_id: String, instance_id: String = "new-1") -> Outcome:
	return InventoryGrid.add_item_with_full_failure(
		entries,
		GridFixture.SMALL_GRID,
		GridFixture.shapes(),
		item_id,
		instance_id,
		FULL_CODE,
		FULL_MESSAGE
	)


## Im 3 x 3-Raster belegen das Quadrat (links oben) und ein senkrechter Balken (rechts) 7 Zellen.
## Die 2 freien Zellen unten links reichen für kein Quadrat und keinen Balken.
func _grid_without_room() -> Array[GridItemEntry]:
	var entries: Array[GridItemEntry] = [
		GridFixture.entry("a", "square", 0, 0), GridFixture.entry("b", "bar", 2, 0, 1)
	]
	return entries


func test_it_adds_the_item_at_the_first_free_spot_like_add_item_to_grid() -> void:
	var entries: Array[GridItemEntry] = [GridFixture.entry("a", "square", 0, 0)]

	var outcome := _add(entries, "bar", "new-1")

	assert_true(outcome.is_ok, "erwartet Erfolg, bekam %s" % outcome.code)
	assert_eq(
		GridFixture.describe((outcome as GridAddition).entries),
		["a:square@0,0/0", "new-1:bar@0,2/0"]
	)


func test_a_grid_without_room_fails_with_the_callers_code_and_message() -> void:
	var outcome := _add(_grid_without_room(), "square")

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, FULL_CODE)
	assert_eq(outcome.message, FULL_MESSAGE)


func test_a_grid_without_room_does_not_leak_the_internal_grid_code() -> void:
	var outcome := _add(_grid_without_room(), "bar")

	assert_ne(outcome.code, ErrorCodes.GRID_NO_SPACE)


func test_an_item_without_a_shape_fails_with_grid_unknown_item() -> void:
	var entries: Array[GridItemEntry] = []

	var outcome := _add(entries, "ghost", "ghost-7")

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.GRID_UNKNOWN_ITEM)
	assert_push_error("GRID_UNKNOWN_ITEM")


func test_an_item_without_a_shape_logs_the_item_and_the_instance() -> void:
	var entries: Array[GridItemEntry] = []

	_add(entries, "ghost", "ghost-7")

	assert_push_error('Item "ghost" (Instanz "ghost-7")')
