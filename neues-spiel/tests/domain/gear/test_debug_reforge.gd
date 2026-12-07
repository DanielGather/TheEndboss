extends GutTest

# Item-Umbau Teil 2, Etappe 7 (PRD Item-Umschmieden 8): Das Dev-Werkzeug „Werkbank kostenlos“ plant
# mit einem Besitz, in dem alles liegt, was der teuerste Schritt kostet. Aus `reforge_config.tres`
# und `essence_config.tres`: jede der sechs Essenzen einmal, 2 Kupfer- und 2 Eisenbarren, 8
# Geisteressenz (vierter Sockel), 3 Knochenstaub, 1 Schwarzglut.

var content: GameContent


func before_all() -> void:
	content = SaveFixture.load_content()


func test_the_needs_cover_the_most_expensive_step() -> void:
	var needs := DebugReforge.list_needs(content)

	assert_eq(needs.get("essence_small", 0), 1)
	assert_eq(needs.get("essence_glorious", 0), 1)
	assert_eq(needs.get("ingot_copper", 0), 2)
	assert_eq(needs.get("ingot_iron", 0), 2)
	assert_eq(needs.get("spirit_essence", 0), 8)
	assert_eq(needs.get("bone_dust", 0), 3)
	assert_eq(needs.get("black_ember", 0), 1)
	# Item-Umbau Teil 3, Etappe 2: je Schritt 1 Boss-Ressource.
	for resource_id: String in ["hell_spark", "frost_seal", "bound_soul", "forbidden_page"]:
		assert_eq(needs.get(resource_id, 0), 1, resource_id)


func test_empty_holdings_are_filled_and_existing_stock_is_not_doubled() -> void:
	var holdings := ItemHoldings.create_empty().with_material_added("spirit_essence", 20, content)

	var padded := DebugReforge.with_free_resources(holdings.holdings, content)

	assert_eq(padded.count_of("spirit_essence"), 20)
	for item_id in DebugReforge.list_needs(content):
		assert_gte(padded.count_of(item_id), DebugReforge.list_needs(content)[item_id], item_id)


func test_without_reforge_config_nothing_is_added() -> void:
	var changed := content.duplicate() as GameContent
	changed.reforge_config = null

	assert_eq(DebugReforge.list_needs(changed), {} as Dictionary[String, int])
