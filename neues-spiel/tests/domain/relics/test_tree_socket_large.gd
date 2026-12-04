extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.6, Etappe 5): die große Fassung zwischen Festung und
# Schutzwall. Sie nimmt ein 1×2-Relikt auf (oder ein 1×1-Relikt), aber nie zwei Relikte; die
# anderen Fassungen nehmen weiter nur 1×1. Prägen, Umprägen und Leeren wie bei den anderen
# Fassungen, nur vergeben.

const RING: String = "ring-1"
const LARGE: String = "tree:festung_schutzwall"
const LARGE_NODE: String = "socket:festung_schutzwall"
const SMALL: String = "tree:fokus_sammler"
const SMALL_NODE: String = "socket:fokus_sammler"

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()


## Meisterwerk-Ring (2 Sockel) im Lager, 50 Kupferbarren, relic-0 Glutsplitter (1×1, Wurf 0,7),
## relic-1 ein 1×2-Relikt, relic-2 Glutsplitter (Wurf 0,2). Vergeben: beide Fassungen.
func _save(allocated: PackedStringArray = PackedStringArray([LARGE_NODE, SMALL_NODE])) -> SaveData:
	var base := SaveFixture.with_materials(
		SaveData.create_new(_content), {"ingot_copper": 50}, _content
	)
	var storage := base.holdings.storage_grid.duplicate()
	storage.append(SaveFixture.entry(RING, "copper_ring", 11, 11))
	storage.append(SaveFixture.entry("relic-0", "glutsplitter", 11, 0))
	storage.append(SaveFixture.entry("relic-1", _large_relic_id(), 9, 0))
	storage.append(SaveFixture.entry("relic-2", "glutsplitter", 11, 2))
	var relics := (
		RelicHoldings
		. create_empty()
		. with_new_relic("relic-0", PackedFloat32Array([0.7]))
		. with_new_relic("relic-1", _rolls_of(_large_relic_id()))
		. with_new_relic("relic-2", PackedFloat32Array([0.2]))
	)
	var qualities: Dictionary[String, int] = {RING: ItemQuality.Tier.MASTERWORK}
	return (
		base
		. with_storage_grid(storage)
		. with_quality_data(qualities, {} as Dictionary[String, String], base.quality_pity)
		. with_meta_progression(
			base.meta_progression.with_relics(relics).with_passive_nodes(allocated)
		)
	)


func _large_relic_id() -> String:
	for relic in _content.relics.relics:
		if relic.socket_cost() > 1:
			return relic.id
	return ""


func _rolls_of(relic_id: String) -> PackedFloat32Array:
	var rolls := PackedFloat32Array()
	for _roll_def in _content.relics.get_relic(relic_id).rolls:
		rolls.append(0.5)
	return rolls


func _imprint(save_data: SaveData, holder_id: String, relic_id: String, index := -1) -> Outcome:
	var plan := RelicImprint.plan_imprint(save_data, holder_id, relic_id, index, false, _content)
	if not plan.is_ok:
		return plan
	return RelicImprint.apply(save_data, plan as RelicImprintPlan, _content)


func _after(outcome: Outcome) -> SaveData:
	assert_true(outcome.is_ok, outcome.message)
	return (outcome as RelicImprintResult).save_data


func test_a_large_relic_fits_into_the_large_socket_and_into_no_other() -> void:
	var before := _save()

	var into_large := _after(_imprint(before, LARGE, "relic-1"))

	assert_eq(into_large.meta_progression.relics.get_sockets(LARGE).size(), 1)
	assert_eq(into_large.meta_progression.relics.get_sockets(LARGE)[0].relic_id, _large_relic_id())
	assert_eq(_imprint(before, SMALL, "relic-1").code, ErrorCodes.RELIC_TOO_LARGE_FOR_TREE_SOCKET)
	for socket in _content.passive_tree.sockets:
		var holder := TreeSockets.holder_id(socket.id)
		var save_data := _save(PackedStringArray(["socket:%s" % socket.id]))
		var outcome := _imprint(save_data, holder, "relic-1")
		assert_eq(outcome.is_ok, socket.accepts_large, String(socket.id))


func test_a_large_relic_in_the_large_socket_is_active_and_fits() -> void:
	var filled := _after(_imprint(_save(), LARGE, "relic-1"))

	var active := TreeSockets.collect_active(
		filled.meta_progression.relics, PackedStringArray([LARGE_NODE]), _content
	)

	assert_eq(active.size(), 1)
	assert_true(active[0].is_active())
	assert_eq(active[0].item_instance_id, LARGE)


func test_the_large_socket_takes_a_small_relic_but_never_two() -> void:
	var with_small := _after(_imprint(_save(), LARGE, "relic-0"))

	assert_eq(_imprint(with_small, LARGE, "relic-2").code, ErrorCodes.RELIC_IMPRINT_NO_SOCKET)
	assert_eq(_imprint(with_small, LARGE, "relic-1").code, ErrorCodes.RELIC_IMPRINT_NO_SOCKET)
	var sockets := TreeSockets.sockets_of(LARGE, with_small.meta_progression.relics, _content)
	assert_eq(sockets.get_free(), 0)


func test_overwriting_the_small_relic_with_a_large_one_works() -> void:
	var with_small := _after(_imprint(_save(), LARGE, "relic-0"))

	var overwritten := _after(_imprint(with_small, LARGE, "relic-1", 0))

	var sockets := overwritten.meta_progression.relics.get_sockets(LARGE)
	assert_eq(sockets.size(), 1)
	assert_eq(sockets[0].relic_id, _large_relic_id())


func test_a_large_relic_moves_from_an_item_into_the_large_socket_and_back() -> void:
	var on_ring := _after(_imprint(_save(), RING, "relic-1"))

	var to_tree := RelicImprint.plan_remint(on_ring, RING, 0, LARGE, false, _content)
	var in_tree := _after(RelicImprint.apply(on_ring, to_tree as RelicImprintPlan, _content))
	var to_small := RelicImprint.plan_remint(in_tree, LARGE, 0, SMALL, false, _content)

	assert_eq(in_tree.meta_progression.relics.get_sockets(LARGE).size(), 1)
	assert_eq(to_small.code, ErrorCodes.RELIC_TOO_LARGE_FOR_TREE_SOCKET)


func test_the_large_socket_must_be_allocated() -> void:
	var outcome := _imprint(_save(PackedStringArray([SMALL_NODE])), LARGE, "relic-1")

	assert_eq(outcome.code, ErrorCodes.PASSIVE_SOCKET_NOT_ALLOCATED)


func test_the_socket_counts() -> void:
	var tree_config := _content.passive_tree

	assert_eq(TreeSockets.socket_count_of(LARGE, tree_config), 2)
	assert_eq(TreeSockets.socket_count_of(SMALL, tree_config), 1)
	assert_eq(TreeSockets.socket_count_of("tree:nope", tree_config), 0)
	assert_eq(TreeSockets.socket_count_of(RING, tree_config), 0)


func test_a_save_with_a_large_relic_in_the_large_socket_loads() -> void:
	var filled := _after(_imprint(_save(), LARGE, "relic-1"))

	var check := SaveContentCheck.check(filled, _content)
	var reloaded := SaveData.from_dict(filled.to_dict(), _content)
	var released := RelicSocketCleanup.release_unfit(
		filled.holdings, filled.item_qualities, filled.meta_progression.relics, _content
	)

	assert_true(check.is_ok, check.message)
	assert_true(reloaded.is_ok, reloaded.message)
	assert_eq(released.get_sockets(LARGE).size(), 1, "passt, bleibt in der Fassung")
