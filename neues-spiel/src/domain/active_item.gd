class_name ActiveItem
extends RefCounted
## Eine Item-Instanz im aktiven Raster. Dasselbe Item darf mehrfach vorkommen, jede Instanz zählt
## einzeln.

var item_id: String
## Summe der Upgrade-Boni dieser Instanz in Prozent (0 = unverbessert, 15 = +15 %). Wirkt auf
## alle Werte des Items, siehe `StatCalculator.scale_item_stats`.
var upgrade_bonus_percent: float


static func create(item_id_of_instance: String, bonus_percent: float) -> ActiveItem:
	var active_item := ActiveItem.new()
	active_item.item_id = item_id_of_instance
	active_item.upgrade_bonus_percent = bonus_percent
	return active_item
