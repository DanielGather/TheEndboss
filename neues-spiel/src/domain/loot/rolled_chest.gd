class_name RolledChest
extends RefCounted
## Eine Truhe, wie sie beim Erscheinen gewürfelt wurde (PRD_Beute_Fortschrittskette 8.1): ihre
## Stufe und ihr Inhalt. Das Öffnen am Ende zeigt nur, was hier schon steht. Nach `create` nie
## verändert.

var tier: ChestTier.Tier
## Der Inhalt, gleiche Items zusammengefasst.
var contents: Array[RolledItemDrop]
## Das Gold darin (0 = keins); es ist kein Item und steht deshalb nicht im Inhalt.
var gold_amount: int = 0


static func create(
	chest_tier: ChestTier.Tier, chest_contents: Array[RolledItemDrop], chest_gold: int = 0
) -> RolledChest:
	var chest := RolledChest.new()
	chest.tier = chest_tier
	chest.contents = chest_contents
	chest.gold_amount = chest_gold
	return chest
