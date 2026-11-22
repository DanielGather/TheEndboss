class_name ActiveItem
extends RefCounted
## Eine Item-Instanz im aktiven Raster. Dasselbe Item darf mehrfach vorkommen, jede Instanz zählt
## einzeln.

var item_id: String
## Summe der Upgrade-Boni dieser Instanz in Prozent (0 = unverbessert, 15 = +15 %). Wirkt auf
## alle Werte des Items, siehe `StatCalculator.scale_item_stats`.
var upgrade_bonus_percent: float
## Bonus der Rahmen je Wert (0,25 = +25 %), siehe `FrameBonusCalc`; `null` = keiner. Wirkt
## zusätzlich zum Upgrade-Bonus auf die Werte, die er nennt.
var frame_bonus: StatBlock = null
## Faktor aus der Qualität der Instanz (1.0 = Normal, 1.2 = Meisterwerk), siehe
## `QualityConfig.get_stat_factor`. Wirkt vor dem Upgrade und dem Rahmen auf alle Werte des Items.
var quality_factor: float = 1.0


static func create(
	item_id_of_instance: String,
	bonus_percent: float,
	item_frame_bonus: StatBlock = null,
	item_quality_factor: float = 1.0
) -> ActiveItem:
	var active_item := ActiveItem.new()
	active_item.item_id = item_id_of_instance
	active_item.upgrade_bonus_percent = bonus_percent
	active_item.frame_bonus = item_frame_bonus
	active_item.quality_factor = item_quality_factor
	return active_item


## Der Faktor der Rahmen auf diesen Wert (1.0 = kein Rahmenbonus).
func get_frame_factor(stat_key: Stats.StatKey) -> float:
	return 1.0 + (frame_bonus.get_value(stat_key) if frame_bonus != null else 0.0)
