class_name BossResultScreenTestCase
extends UiStateTestCase
## Gemeinsame Hilfen der Tests des Ergebnis-Bildschirms (`BossResultScreen`): der Bildschirm mit dem
## echten Autoload `GameState` (Fälschung für die Datei, siehe `UiStateTestCase`), ein Angebot mit
## Warlock-Helm und Warlock-Ring, ein Lager, das bis auf eine Zelle voll ist, und kurze Zugriffe auf
## die Knoten. Erwartete Werte von Hand: Der Helm hat die Form 2 x 2, der Ring 1 x 1 (`.tres`), das
## Lager ist 12 x 12.

const BossResultScreenScene = preload("res://src/features/boss_arena/boss_result_screen.tscn")
const WARLOCK: String = "warlock"


func build_screen() -> BossResultScreen:
	return add_child_autofree(BossResultScreenScene.instantiate()) as BossResultScreen


## Das Angebot, das ein Test dem Bildschirm gibt: Helm (2 x 2) und Ring (1 x 1).
func build_offer() -> BossLootOffer:
	var offered: Array[String] = ["warlock_helm", "warlock_ring"]
	return BossLootOffer.create(offered)


## Ein Lager, in dem nur die Zelle ganz unten rechts frei ist: Der Ring (1 Zelle) passt noch, der
## Helm (2 x 2) nicht.
func storage_with_one_free_cell() -> Array[GridItemEntry]:
	var storage_size := game_content.inventory_grid_config.storage_grid_size
	var filled: Array[GridItemEntry] = []
	for row in storage_size.y:
		for column in storage_size.x:
			var is_free_cell := column == storage_size.x - 1 and row == storage_size.y - 1
			if is_free_cell:
				continue
			filled.append(
				GridItemEntry.create("filler-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	return filled


func start_game_with_full_storage() -> void:
	var save_data := SaveData.create_new(game_content)
	# Die Füller tragen keine `boss-loot-`-ID und keine `crafted-`-ID: Der Zähler bleibt 0.
	start_game_with(save_data.with_storage_grid(storage_with_one_free_cell()))


func label_text(screen: BossResultScreen, node_name: String) -> String:
	return (screen.get_node("%" + node_name) as Label).text


func button_of(screen: BossResultScreen, node_name: String) -> Button:
	return screen.get_node("%" + node_name) as Button


func choice_of(screen: BossResultScreen) -> BossLootChoice:
	return screen.get_node("%LootChoice") as BossLootChoice


func card_buttons(screen: BossResultScreen) -> Array[Button]:
	var buttons: Array[Button] = []
	for card in choice_of(screen).get_node("%Cards").get_children():
		buttons.append(card.get_node("%ChooseButton") as Button)
	return buttons
