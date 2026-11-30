extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 7.7, Etappe 6): Relikte in den Fassungen des Passivbaums. In eine
# vergebene Fassung prägt der Juwelier ein 1×1-Relikt, mit denselben Kosten und Regeln wie auf ein
# Item. Gespeichert unter dem Halter "tree:<fassung>". Eine zurückgenommene Fassung behält ihr
# Relikt, es wirkt aber nicht.

const RING: String = "ring-1"
const SOCKET: String = "tree:fokus_sammler"
const SOCKET_NODE: String = "socket:fokus_sammler"

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()


## Meisterwerk-Ring (2 Sockel) im Lager, 50 Kupferbarren, relic-0 Glutsplitter (1×1, Wurf 0,7),
## relic-1 ein 1×2-Relikt, relic-2 Glutsplitter (Wurf 0,2). `allocated` sind die vergebenen Knoten.
func _save(allocated: PackedStringArray = PackedStringArray([SOCKET_NODE])) -> SaveData:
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


## Das erste Relikt des Katalogs, das zwei Sockel belegt.
func _large_relic_id() -> String:
	for relic in _content.relics.relics:
		if relic.socket_cost() > 1:
			return relic.id
	return ""


func _rolls_of(relic_id: String) -> PackedFloat32Array:
	var rolls := PackedFloat32Array()
	for roll_def in _content.relics.get_relic(relic_id).rolls:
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


func test_the_holder_names_the_socket_and_its_node() -> void:
	assert_eq(TreeSockets.holder_id(&"fokus_sammler"), SOCKET)
	assert_true(TreeSockets.is_holder(SOCKET))
	assert_false(TreeSockets.is_holder(RING))
	assert_eq(TreeSockets.node_id_of(SOCKET), SOCKET_NODE)


func test_a_small_relic_goes_into_an_allocated_socket_for_the_usual_cost() -> void:
	var before := _save()
	var item_plan := RelicImprint.plan_imprint(before, RING, "relic-0", -1, false, _content)

	var plan := RelicImprint.plan_imprint(before, SOCKET, "relic-0", -1, false, _content)
	var after := _after(_imprint(before, SOCKET, "relic-0"))

	var sockets := after.meta_progression.relics.get_sockets(SOCKET)
	assert_eq(sockets.size(), 1)
	assert_eq(sockets[0].relic_id, "glutsplitter")
	assert_almost_eq(sockets[0].rolls_t[0], 0.7, 0.0001, "der Wurf zieht mit")
	assert_null(after.holdings.find_entry("relic-0"), "das Relikt verschwindet aus dem Lager")
	# Dieselben Kosten und dieselbe Juwelier-EP wie beim Prägen auf ein Item.
	assert_eq((plan as RelicImprintPlan).xp, (item_plan as RelicImprintPlan).xp)
	assert_eq(
		after.holdings.get_quantities()["ingot_copper"],
		_after(_imprint(before, RING, "relic-0")).holdings.get_quantities()["ingot_copper"]
	)


func test_a_socket_that_is_not_allocated_takes_nothing() -> void:
	var outcome := _imprint(_save(PackedStringArray()), SOCKET, "relic-0")

	assert_eq(outcome.code, ErrorCodes.PASSIVE_SOCKET_NOT_ALLOCATED)


func test_a_large_relic_does_not_fit_into_a_tree_socket() -> void:
	var outcome := _imprint(_save(), SOCKET, "relic-1")

	assert_eq(outcome.code, ErrorCodes.RELIC_TOO_LARGE_FOR_TREE_SOCKET)


func test_an_unknown_tree_socket_is_refused() -> void:
	var outcome := _imprint(_save(), "tree:nope", "relic-0")

	assert_eq(outcome.code, ErrorCodes.RELIC_IMPRINT_UNKNOWN_ITEM)


func test_a_filled_socket_needs_overwriting() -> void:
	var filled := _after(_imprint(_save(), SOCKET, "relic-0"))

	assert_eq(_imprint(filled, SOCKET, "relic-2").code, ErrorCodes.RELIC_IMPRINT_NO_SOCKET)
	var overwritten := _after(_imprint(filled, SOCKET, "relic-2", 0))
	var sockets := overwritten.meta_progression.relics.get_sockets(SOCKET)
	assert_eq(sockets.size(), 1)
	assert_almost_eq(sockets[0].rolls_t[0], 0.2, 0.0001, "das alte ist zerstört")


func test_a_relic_moves_between_an_item_and_a_tree_socket() -> void:
	var on_ring := _after(_imprint(_save(), RING, "relic-0"))

	var to_tree := RelicImprint.plan_remint(on_ring, RING, 0, SOCKET, false, _content)
	var in_tree := _after(RelicImprint.apply(on_ring, to_tree as RelicImprintPlan, _content))
	var back := RelicImprint.plan_remint(in_tree, SOCKET, 0, RING, false, _content)
	var on_ring_again := _after(RelicImprint.apply(in_tree, back as RelicImprintPlan, _content))

	assert_eq(in_tree.meta_progression.relics.get_sockets(SOCKET)[0].relic_id, "glutsplitter")
	assert_eq(in_tree.meta_progression.relics.get_sockets(RING).size(), 0)
	assert_eq(on_ring_again.meta_progression.relics.get_sockets(SOCKET).size(), 0)
	assert_almost_eq(
		on_ring_again.meta_progression.relics.get_sockets(RING)[0].rolls_t[0], 0.7, 0.0001
	)


func test_moving_into_a_socket_that_is_not_allocated_or_too_small_is_refused() -> void:
	var small_on_ring := _after(_imprint(_save(PackedStringArray()), RING, "relic-0"))
	var large_on_ring := _after(_imprint(_save(), RING, "relic-1"))

	assert_eq(
		RelicImprint.plan_remint(small_on_ring, RING, 0, SOCKET, false, _content).code,
		ErrorCodes.PASSIVE_SOCKET_NOT_ALLOCATED
	)
	assert_eq(
		RelicImprint.plan_remint(large_on_ring, RING, 0, SOCKET, false, _content).code,
		ErrorCodes.RELIC_TOO_LARGE_FOR_TREE_SOCKET
	)


func test_clearing_a_tree_socket_destroys_the_relic() -> void:
	var filled := _after(_imprint(_save(), SOCKET, "relic-0"))

	var cleared := _after(RelicImprint.clear_socket(filled, SOCKET, 0))

	assert_eq(cleared.meta_progression.relics.get_sockets(SOCKET).size(), 0)


func test_only_relics_in_allocated_sockets_are_active() -> void:
	var filled := _after(_imprint(_save(), SOCKET, "relic-0"))
	var relics := filled.meta_progression.relics

	var allocated := TreeSockets.collect_active(relics, PackedStringArray([SOCKET_NODE]), _content)
	var refunded := TreeSockets.collect_active(relics, PackedStringArray(), _content)

	assert_eq(allocated.size(), 1)
	assert_eq(allocated[0].relic.id, "glutsplitter")
	assert_true(allocated[0].is_active())
	assert_eq(allocated[0].item_instance_id, SOCKET)
	assert_eq(refunded.size(), 0, "zurückgenommen: das Relikt bleibt, wirkt aber nicht")
	assert_eq(relics.get_sockets(SOCKET).size(), 1)


func test_the_cleanup_keeps_relics_in_known_sockets_and_releases_those_of_unknown_ones() -> void:
	var known := RelicHoldings.create_empty().with_sockets(
		SOCKET,
		[MintedRelic.create("glutsplitter", PackedFloat32Array([0.7]))] as Array[MintedRelic]
	)
	var with_unknown := known.with_sockets(
		"tree:gone",
		[MintedRelic.create("glutsplitter", PackedFloat32Array([0.3]))] as Array[MintedRelic]
	)
	var holdings := ItemHoldings.create([], [])
	var qualities: Dictionary[String, int] = {}

	var kept := RelicSocketCleanup.release_unfit(holdings, qualities, known, _content)
	var released := RelicSocketCleanup.release_unfit(holdings, qualities, with_unknown, _content)

	assert_eq(kept, known, "nichts zu tun")
	assert_eq(released.get_sockets(SOCKET).size(), 1)
	assert_eq(released.get_sockets("tree:gone").size(), 0)
	assert_eq(released.pending.size(), 1, "kommt ins Lager, geht nicht verloren")


func test_a_save_with_a_relic_in_a_tree_socket_loads() -> void:
	var filled := _after(_imprint(_save(), SOCKET, "relic-0"))

	var check := SaveContentCheck.check(filled, _content)
	var reloaded := SaveData.from_dict(filled.to_dict(), _content)

	assert_true(check.is_ok, check.message)
	assert_true(reloaded.is_ok, reloaded.message)
