class_name ReforgeEssenceOption
extends RefCounted
## Was eine Essenz beim Neu würfeln dieses Stücks täte (PRD Item-Umschmieden 4.2): ihr eigenes
## Tier-Fenster, das Fenster nach der Herkunfts-Grenze und wie viele davon im Besitz sind. Die
## Werkbank zeigt das vor dem Wurf (`ItemReforge.list_essence_options`). Nach `create` nie
## verändert.

## Item-ID der Essenz.
var essence_item_id: String = ""
## Das Tier-Fenster der Essenz selbst.
var essence_window: GearTierWindowDef
## Das Fenster, in dem die Affixe dieses Stücks wirklich landen: beide Enden höchstens so gut wie
## die Herkunfts-Grenze.
var effective_window: GearTierWindowDef
## Wie viele dieser Essenz im Besitz sind (Taschen und Lager).
var owned_count: int = 0


static func create(
	item_id: String, own_window: GearTierWindowDef, capped_window: GearTierWindowDef, owned: int
) -> ReforgeEssenceOption:
	var option := ReforgeEssenceOption.new()
	option.essence_item_id = item_id
	option.essence_window = own_window
	option.effective_window = capped_window
	option.owned_count = owned
	return option


## Schneidet die Herkunfts-Grenze das Fenster der Essenz?
func is_capped() -> bool:
	return effective_window.best_tier != essence_window.best_tier
