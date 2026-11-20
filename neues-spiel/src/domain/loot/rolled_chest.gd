class_name RolledChest
extends RefCounted
## Eine Truhe, wie sie beim Erscheinen gewürfelt wurde (PRD_Beute_Fortschrittskette 8.1): ihre
## Stufe und ihr Inhalt. Das Öffnen am Ende zeigt nur, was hier schon steht. Nach `create` nie
## verändert.

var tier: ChestTier.Tier
## Der Inhalt, gleiche Items zusammengefasst.
var contents: Array[RolledItemDrop]


static func create(
	chest_tier: ChestTier.Tier, chest_contents: Array[RolledItemDrop]
) -> RolledChest:
	var chest := RolledChest.new()
	chest.tier = chest_tier
	chest.contents = chest_contents
	return chest
