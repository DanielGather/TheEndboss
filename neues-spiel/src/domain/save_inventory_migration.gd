class_name SaveInventoryMigration
extends RefCounted
## Der inhaltsabhängige Teil der Umstellung von Schema-Version 6 auf 7 (PRD Inventar 6): Das alte
## Mengen-Inventar wird zu Stapeln, und jeder Spielstand bekommt einmalig die Starter-Taschen. Die
## Dokument-Migration (`SaveMigration`) kennt den Inhalt nicht und hebt nur die Form an; diese
## Klasse arbeitet danach am typisierten `SaveData`.
##
## Reihenfolge: erst die Taschen ins Lager (`InventoryGrid.add_starter_bags`), dann das Material
## nach den Regeln von `ItemHoldings.with_material_added` (passende Taschen, dann Lager). Was nicht
## mehr hineinpasst, geht nicht still verloren, sondern wird mit Item und Menge geloggt.


## Der Spielstand mit den Starter-Taschen im Lager und dem alten Mengen-Inventar als Stapel.
## Mengen von 0 oder weniger werden ignoriert; ein unbekanntes Item oder eines, das kein Material
## ist, wird geloggt und übersprungen.
static func place_legacy_inventory(
	save_data: SaveData, legacy_inventory: Dictionary[String, int], game_content: GameContent
) -> SaveData:
	var holdings := save_data.holdings.with_storage_grid(
		InventoryGrid.add_starter_bags(save_data.storage_grid, game_content)
	)
	for item_id in legacy_inventory:
		var quantity := legacy_inventory[item_id]
		if quantity <= 0:
			continue
		var insertion := holdings.with_material_added(item_id, quantity, game_content)
		holdings = insertion.holdings
		if insertion.leftover_count > 0:
			push_error(
				(
					'SAVE_MIGRATION_ITEMS_LOST: %d von "%s" fanden beim Umstellen keinen Platz.'
					% [insertion.leftover_count, item_id]
				)
			)
	return save_data.with_holdings(holdings)
