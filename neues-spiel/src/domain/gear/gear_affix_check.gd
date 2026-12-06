class_name GearAffixCheck
extends RefCounted
## Passt, was ein Stück gewürfelt hat, zu den Affixen des Inhalts (PRD Item-Affixe 6.2)? Für die
## Prüfung des Spielstands (`SaveContentCheck`). Ob ein Affix im Pool der Item-Art steht, prüft sie
## bewusst nicht: Pools dürfen sich ändern, ohne dass ein Spielstand ungültig wird.


## Das erste Problem dieses Stücks, oder "" (alles passt).
static func find_problem(item_affixes: ItemAffixes, config: GearAffixConfig) -> String:
	if config == null:
		return "Der Inhalt kennt keine Affixe."
	if not config.get_affix(item_affixes.base_value.affix_id) is StatGearAffixDef:
		return 'Der Grundwert "%s" ist kein Charakterwert.' % item_affixes.base_value.affix_id
	for rolled in item_affixes.get_all():
		var affix := config.get_affix(rolled.affix_id)
		if affix == null:
			return 'Den Affix "%s" gibt es nicht.' % rolled.affix_id
		if affix.has_tiers() != (rolled.tier != RolledAffix.NO_TIER):
			return 'Der Tier %d passt nicht zum Affix "%s".' % [rolled.tier, rolled.affix_id]
	return ""
