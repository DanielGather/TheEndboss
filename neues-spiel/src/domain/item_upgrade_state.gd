class_name ItemUpgradeState
extends RefCounted
## Der Teil des Spielstands, den Verbessern liest und schreibt (ItemUpgradeState in itemUpgrade.ts:
## `Pick<CharacterSaveData, "inventory" | "activeGrid" | "storageGrid" | "itemUpgrades">`). Die
## Funktionen in `ItemUpgrade` verändern ihn nie, `apply_item_upgrade` gibt einen neuen zurück.

## Alles, was der Spieler besitzt (aktives Raster, Lager, Taschen); Material liegt als Stapel
## darin.
var holdings: ItemHoldings
## Stufe je Item-Instanz (Instanz-ID -> Stufe). Eine fehlende Instanz hat Stufe 0.
var item_upgrades: Dictionary[String, int] = {}


static func create(
	item_holdings: ItemHoldings, levels_by_instance_id: Dictionary[String, int]
) -> ItemUpgradeState:
	assert(item_holdings != null, "Der Upgrade-Zustand braucht den Besitz.")
	var state := ItemUpgradeState.new()
	state.holdings = item_holdings
	state.item_upgrades = levels_by_instance_id
	return state
