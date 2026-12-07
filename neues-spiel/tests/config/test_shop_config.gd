extends GutTest

# Neu, ohne TS-Vorlage (PRD Gold 3.3, 3.5, Regel 8): Angebot des Shops und die Regel "keine
# Geldmaschine".

const CONFIG_DIRECTORY: String = "res://src/config/economy"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _content: GameContent


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent


func test_all_shop_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, ShopConfig)
	assert_eq(configs.size(), 1)
	for config in configs:
		assert_eq((config as ShopConfig).validate(), [] as Array[String], config.resource_path)
	var ui_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, ShopUiConfig)
	assert_eq(ui_configs.size(), 1)
	for config in ui_configs:
		assert_eq((config as ShopUiConfig).validate(), [] as Array[String], config.resource_path)
	assert_eq(_content.shop_config.find_content_problems(_content), [] as Array[String])


func test_the_offers_are_those_of_the_prd() -> void:
	var expected: Array = [
		["bag_ore", 1, 400, 2],
		["bag_jewelry_box", 1, 300, 2],
		["bag_leather_backpack", 1, 1500, 2],
		["startfunke", 1, 60, 0],
		["wuerfelmarke", 1, 80, 0],
		["bannsiegel", 1, 80, 0],
		# Knochenstaub nicht mehr (Item-Umbau Teil 2, Etappe 3): er fällt im Dungeon und ist der
		# Rohstoff des Qualitäts-Wurfs der Werkbank.
		# Neu (PRD Stäbe/Runen/Passivbaum 5.8): drei Unterstützungs-Runen der Stufe 1.
		["rune_pierce_1", 1, 120, 0],
		["rune_swift_projectiles_1", 1, 120, 0],
		["rune_heavy_ember_1", 1, 120, 0],
		# Neu (PRD Elemente und Zustände 7): die zwei Wechsel-Runen der Stufe 1.
		["rune_frost_conversion_1", 1, 120, 0],
		["rune_lightning_conversion_1", 1, 120, 0],
		# Neu (PRD Kettenblitz/Pulsschlag 6, Etappe 9): je eine Rune für Kette, Fläche und alle, dazu
		# die Fertigkeits-Runen (höchstens eine im Besitz).
		["rune_branching_1", 1, 120, 0],
		["rune_expansion_1", 1, 120, 0],
		["rune_blood_magic_1", 1, 120, 0],
		# Neu (PRD Zauber, Auslöser, Runenwörter, Etappe 3): die Begleiter-Runen, die nicht aus
		# Truhen fallen, und die Glutgeister (erst nach Stufe 5 im Friedhof).
		["rune_pack_1", 1, 120, 0],
		["rune_burnout_1", 1, 120, 0],
		# Neu (Etappe 4): die Fallen-Rune, die nicht aus Truhen fällt, und die Runenmine (PRD 4.7:
		# Händler, 600 Gold).
		["rune_chain_fuse_1", 1, 120, 0],
		# Neu (PRD Zauber, Auslöser, Runenwörter 5.3, Etappe 11): die fünf Auslöser-Runen, nur hier.
		["rune_trigger_crit_1", 1, 250, 0],
		["rune_trigger_kill_1", 1, 250, 0],
		["rune_trigger_blink_1", 1, 250, 0],
		["rune_trigger_cadence_1", 1, 250, 0],
		["rune_trigger_pain_1", 1, 250, 0],
		["skill_rune_chain_lightning", 1, 300, 1],
		["skill_rune_pulse", 1, 300, 1],
		["skill_rune_frost_lance", 1, 300, 1],
		["skill_rune_ember_beam", 1, 300, 1],
		["skill_rune_ember_spirits", 1, 300, 1],
		["skill_rune_rune_mine", 1, 600, 1],
	]

	var shown: Array = []
	for offer in _content.shop_config.offers:
		shown.append([offer.get_id(), offer.quantity, offer.price, offer.owned_limit])

	assert_eq(shown, expected)


func test_no_offer_sells_for_its_price() -> void:
	for offer in _content.shop_config.offers:
		if not _content.get_item(offer.item_id) is GridEquipmentItemDef:
			continue
		var best := ItemSaleValue.get_value(offer.item_id, ItemQuality.Tier.ARTWORK, _content)
		assert_lt(best * offer.quantity, offer.price, offer.get_id())
	assert_true(true, "keine Ware ist verkäuflich, oder sie kostet mehr")


func test_no_recipe_of_bought_materials_sells_for_its_cost() -> void:
	var price_by_item: Dictionary[String, float] = {}
	for offer in _content.shop_config.offers:
		if not offer.is_consumable():
			price_by_item[offer.item_id] = float(offer.price) / offer.quantity
	for recipe in _content.jewelcrafting_recipes:
		var cost := 0.0
		for recipe_input in recipe.inputs:
			cost += recipe_input.quantity * price_by_item.get(recipe_input.item_id, INF)
		# Strenger als der Erwartungswert: sogar ein Kunstwerk bringt weniger als die Zutaten.
		var best := ItemSaleValue.get_value(
			recipe.output_item_id, ItemQuality.Tier.ARTWORK, _content
		)
		assert_lt(float(best), cost, recipe.id)


func test_equipment_and_unknown_goods_are_refused() -> void:
	var config := ShopConfig.new()
	for bad_id: String in ["gear_head", "nope"]:
		var offer := ShopOfferDef.new()
		offer.item_id = bad_id
		config.offers.append(offer)
	var both := ShopOfferDef.new()
	both.item_id = "bag_ore"
	both.consumable_id = "nope"
	both.price = 0
	config.offers.append(both)

	var problems := " ".join(config.find_content_problems(_content) + config.validate())

	assert_string_contains(problems, '"gear_head" ist weder')
	assert_string_contains(problems, '"nope" ist kein Verbrauchsgut')
	assert_string_contains(problems, "Genau eins")
	assert_string_contains(problems, "price")


# Item-Umbau Teil 2, Etappe 3 (PRD Item-Umschmieden 5.2): Knochenstaub gibt es nur noch im Dungeon.
func test_the_shop_sells_no_bone_dust() -> void:
	for offer in _content.shop_config.offers:
		assert_ne(offer.item_id, "bone_dust")
