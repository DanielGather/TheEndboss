extends GameStateTestCase

# Neu (PRD Stäbe/Runen/Passivbaum 7.7, Etappe 6): Ein Relikt in einer vergebenen Fassung wirkt im
# Dungeon wie eines an einem Item im aktiven Raster. Gleiche Relikte wirken einmal, es zählt der
# beste Wurf, auch über Items und Fassungen hinweg. Eine zurückgenommene Fassung behält ihr Relikt.

const HOLDER: String = "tree:fokus_sammler"
const NODE: String = "socket:fokus_sammler"


func _start(socket_roll: float) -> void:
	var tree := PassiveTree.build(game_content.passive_tree)
	var nodes := tree.path_to(PackedStringArray(), NODE)
	var base := character_with_inventory({})
	var relics := RelicHoldings.create_empty().with_sockets(
		HOLDER,
		(
			[MintedRelic.create("glutsplitter", PackedFloat32Array([socket_roll]))]
			as Array[MintedRelic]
		)
	)
	start_with(
		base.with_meta_progression(
			base.meta_progression.with_kill_count(1000000).with_passive_nodes(nodes).with_relics(
				relics
			)
		)
	)


func test_a_relic_in_an_allocated_socket_is_active_in_the_dungeon() -> void:
	_start(0.7)

	var active := game_state.get_active_relics()

	assert_eq(active.get_active().size(), 1)
	assert_eq(active.get_active()[0].relic.id, "glutsplitter")
	assert_eq(active.get_active()[0].item_instance_id, HOLDER)


func test_refunding_the_socket_keeps_the_relic_but_switches_it_off() -> void:
	_start(0.7)

	var refund := game_state.refund_passive_node(NODE)

	assert_true(refund.is_ok, refund.message)
	assert_eq(game_state.get_active_relics().get_active().size(), 0)
	assert_eq(game_state.get_relics().get_sockets(HOLDER).size(), 1, "das Relikt bleibt")
	assert_true(game_state.allocate_passive_node(NODE).is_ok)
	assert_eq(
		game_state.get_active_relics().get_active().size(), 1, "wieder vergeben: wirkt wieder"
	)


func test_loading_keeps_the_relic_of_a_socket_that_is_not_allocated() -> void:
	_start(0.7)
	game_state.refund_passive_node(NODE)

	start_with(game_state.save_data)

	assert_eq(game_state.get_relics().get_sockets(HOLDER).size(), 1)
	assert_eq(game_state.get_relics().pending.size(), 0)
