extends GutTest

# PRD_Sockel_Praegen 5.3, Etappe 3: Sockel-Punkte (frei, belegt in der Stufenfarbe, 1×2 verbunden)
# und die Sockel-Zeilen im Infokasten; ein Relikt, das nach einer Config-Änderung nicht mehr
# passt, steht mit Warnung da und zählt nicht als belegt.

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()


func _sockets_of(
	item_id: String, tier: ItemQuality.Tier, minted: Array[MintedRelic]
) -> ItemSockets:
	var relics := RelicHoldings.create_empty().with_sockets("item-1", minted)
	return ItemSockets.of("item-1", _content.get_item(item_id), tier, relics, _content)


func test_a_masterwork_ring_with_a_small_relic_shows_one_full_and_one_free_socket() -> void:
	var glut := MintedRelic.create("glutsplitter", PackedFloat32Array([0.7]))
	var sockets := _sockets_of(
		"copper_ring", ItemQuality.Tier.MASTERWORK, [glut] as Array[MintedRelic]
	)

	assert_eq(
		SocketPips.build_colors(sockets, _content),
		PackedColorArray([_content.relics.visual.rare_color, SocketPips.FREE])
	)
	assert_eq(SocketPips.build_links(sockets), PackedInt32Array())
	assert_eq(
		SocketPips.build_lines(sockets, _content),
		(
			[
				"Sockel: ◆ Glutsplitter (Feuerball +17 %) · ◇ frei",
				"Relikte wirken nur im Dungeon",
			]
			as Array[String]
		)
	)


func test_a_large_relic_fills_both_sockets_with_linked_pips() -> void:
	var eye := MintedRelic.create("seherauge", PackedFloat32Array())
	var sockets := _sockets_of("copper_ring", ItemQuality.Tier.ARTWORK, [eye] as Array[MintedRelic])

	assert_eq(SocketPips.build_links(sockets), PackedInt32Array([0]))
	assert_eq(sockets.get_free(), 0)
	assert_eq(SocketPips.build_lines(sockets, _content)[0], "Sockel: ◆◆ Seherauge (+1 Karte)")


func test_a_relic_that_no_longer_fits_is_marked() -> void:
	var eye := MintedRelic.create("seherauge", PackedFloat32Array())
	var sockets := _sockets_of("iron_hat", ItemQuality.Tier.NORMAL, [eye] as Array[MintedRelic])

	assert_eq(sockets.fits, [false] as Array[bool])
	assert_has(
		SocketPips.build_lines(sockets, _content),
		"⚠ Seherauge (+1 Karte) passt nicht mehr – umprägen"
	)


func test_a_hat_has_one_free_socket_and_a_frame_none() -> void:
	var none: Array[MintedRelic] = []

	assert_eq(_sockets_of("iron_hat", ItemQuality.Tier.NORMAL, none).count, 1)
	var frame_sockets := _sockets_of("copper_angle_frame", ItemQuality.Tier.NORMAL, none)
	assert_eq(SocketPips.build_colors(frame_sockets, _content), PackedColorArray())
	assert_eq(SocketPips.build_lines(frame_sockets, _content), [] as Array[String])
