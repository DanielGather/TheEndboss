class_name ActiveItem
extends RefCounted
## Eine Item-Instanz im aktiven Raster. Dasselbe Item darf mehrfach vorkommen, jede Instanz zählt
## einzeln.

var item_id: String
## Bonus der Rahmen je Wert (0,25 = +25 %), siehe `FrameBonusCalc`; `null` = keiner. Wirkt auf
## die Werte, die er nennt.
var frame_bonus: StatBlock = null
## Faktor aus der Qualität der Instanz (1.0 = Normal, 1.2 = Meisterwerk), siehe
## `QualityConfig.get_stat_factor`. Wirkt vor dem Rahmen auf alle Werte des Items.
var quality_factor: float = 1.0
## Die gewürfelten Charakterwerte dieser Instanz (`GearAffixValues.to_stat_block`, PRD Item-Affixe
## 4.9); `null` = keine. Sie zählen wie die festen Werte der Definition und kommen zu ihnen dazu.
var rolled_stats: StatBlock = null


static func create(
	item_id_of_instance: String,
	item_frame_bonus: StatBlock = null,
	item_quality_factor: float = 1.0,
	item_rolled_stats: StatBlock = null
) -> ActiveItem:
	var active_item := ActiveItem.new()
	active_item.item_id = item_id_of_instance
	active_item.frame_bonus = item_frame_bonus
	active_item.quality_factor = item_quality_factor
	active_item.rolled_stats = item_rolled_stats
	return active_item


## Der Faktor der Rahmen auf diesen Wert (1.0 = kein Rahmenbonus).
func get_frame_factor(stat_key: Stats.StatKey) -> float:
	return 1.0 + (frame_bonus.get_value(stat_key) if frame_bonus != null else 0.0)
