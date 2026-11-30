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


# Runenplätze eines Stabs (Wunsch von Daniel, 30.11.2026): große Punkte (Durchmesser = 40 % der
# Breite des Stabs), mittig auf dem Stab und an seinem unteren Ende übereinander; sie bleiben im
# Item. Zelle 44 px: Radius 8,8, Mitte der Spalte bei x = 22.


func _load_ui() -> InventoryGridUiConfig:
	return load("res://src/config/inventory_grid_ui_config.tres") as InventoryGridUiConfig


func _cells_of(item_id: String) -> Array[Vector2i]:
	return _content.get_item(item_id).get_shape().get_cells()


func test_a_rune_pip_takes_forty_percent_of_the_width_of_the_staff() -> void:
	var ui := _load_ui()

	assert_eq(ui.validate(), [] as Array[String])
	assert_almost_eq(SocketPips.get_rune_pip_radius(ui) * 2.0, ui.cell_size_px * 0.4, 0.0001)


func test_the_pips_of_an_upright_staff_sit_centered_at_its_bottom_inside_the_item() -> void:
	var ui := _load_ui()
	var cell_edge := float(ui.cell_size_px)
	var radius := SocketPips.get_rune_pip_radius(ui)
	# Der kürzeste Stab (3 Zellen) mit der höchsten Zahl an Punkten: 1 Fertigkeits-Rune und alle
	# Unterstützungs-Runen.
	var cells := _cells_of("novice_staff")
	var run := SocketPips.find_longest_run(cells)
	var count := 1 + _content.staff_config.max_support_slots

	var centers := SocketPips.get_run_centers(run, count, ui)

	assert_true(run["is_vertical"])
	var bounds := Rect2(Vector2.ZERO, Vector2(cell_edge, cell_edge * cells.size()))
	for index in centers.size():
		assert_almost_eq(centers[index].x, cell_edge * 0.5, 0.0001, "mittig")
		assert_true(bounds.grow(-radius).has_point(centers[index]), "im Item")
		if index > 0:
			assert_gte(centers[index].y - centers[index - 1].y, radius * 2.0, "ohne Überlappung")
	assert_almost_eq(
		centers[count - 1].y, bounds.size.y - ui.socket_pip_inset_px - radius, 0.0001, "unten"
	)


func test_the_pips_of_the_bone_scepter_sit_on_its_shaft() -> void:
	# T-Form: oben drei Zellen, darunter der Schaft in der mittleren Spalte.
	var ui := _load_ui()
	var run := SocketPips.find_longest_run(_cells_of("deathknight_staff"))

	var centers := SocketPips.get_run_centers(run, 3, ui)

	assert_eq(run["start"], Vector2i(1, 0))
	assert_eq(run["length"], 4)
	for center in centers:
		assert_almost_eq(center.x, ui.cell_size_px * 1.5, 0.0001, "mittlere Spalte")
		assert_gt(center.y, float(ui.cell_size_px), "unter dem Schädel")


func test_the_pips_of_a_staff_lying_on_its_side_sit_in_a_row_at_its_right_end() -> void:
	var ui := _load_ui()
	var lying: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
	var run := SocketPips.find_longest_run(lying)

	var centers := SocketPips.get_run_centers(run, 3, ui)

	assert_false(run["is_vertical"])
	for index in centers.size():
		assert_almost_eq(centers[index].y, ui.cell_size_px * 0.5, 0.0001)
		assert_lt(centers[index].x, ui.cell_size_px * 4.0)
		if index > 0:
			assert_gt(centers[index].x, centers[index - 1].x)


func test_socket_pips_stay_small_at_the_bottom_left_in_a_row() -> void:
	var centers := SocketPips.get_centers(Rect2(0.0, 0.0, 44.0, 44.0), 2, _load_ui())

	assert_almost_eq(centers[0].y, centers[1].y, 0.0001)
	assert_gt(centers[0].y, 22.0, "unten")
	assert_gt(centers[1].x, centers[0].x)
