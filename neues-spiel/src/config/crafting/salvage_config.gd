class_name SalvageConfig
extends Resource
## Die Regeln des Einschmelzens (PRD Einschmelzen 3.1): Wie viel von Barren und Berufs-XP eines
## hergestellten Stücks zurückkommt und welche Essenz jede Qualitätsstufe bringt (eine je Stück).
## Welche Barren und XP ein Stück gekostet hat, steht im Rezept, das es herstellt.

@export_group("Rückgabe")
## Anteil der Barren aus dem Rezept des Stücks, je Zutat gerundet (0,2 = 20 %: 3 Barren → 1). Unter
## 1, sonst wäre Herstellen gratis. Ein Stück ohne Rezept (Beute) gibt keine Barren.
@export_range(0.0, 1.0, 0.01) var ingot_refund_share: float = 0.2
## Anteil der XP des Rezepts, die sein Beruf (Schmieden oder Juwelier) beim Einschmelzen bekommt,
## gerundet (0,2: 48 XP → 10).
@export_range(0.0, 1.0, 0.01) var xp_refund_share: float = 0.2

@export_group("Essenz je Qualität")
## Item-ID der Essenz für ein Stück der Stufe Normal.
@export var essence_normal_item_id: String = "essence_small"
## Item-ID der Essenz für ein Stück der Stufe Gut.
@export var essence_good_item_id: String = "essence_small"
## Item-ID der Essenz für ein Stück der Stufe Erlesen.
@export var essence_fine_item_id: String = "essence_medium"
## Item-ID der Essenz für ein Meisterwerk.
@export var essence_masterwork_item_id: String = "essence_large"
## Item-ID der Essenz für ein Kunstwerk.
@export var essence_artwork_item_id: String = "essence_splendid"


## Die Item-ID der Essenz, die ein Stück dieser Stufe bringt.
func get_essence_item_id(tier: ItemQuality.Tier) -> String:
	match tier:
		ItemQuality.Tier.GOOD:
			return essence_good_item_id
		ItemQuality.Tier.FINE:
			return essence_fine_item_id
		ItemQuality.Tier.MASTERWORK:
			return essence_masterwork_item_id
		ItemQuality.Tier.ARTWORK:
			return essence_artwork_item_id
	return essence_normal_item_id


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Essenzen Materialien sind, prüft
## `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_range_problems("ingot_refund_share", ingot_refund_share, 0.0, 1.0)
	)
	if ingot_refund_share >= 1.0:
		problems.append("ingot_refund_share muss unter 1 liegen (ist %s)." % ingot_refund_share)
	problems.append_array(
		ConfigChecks.find_range_problems("xp_refund_share", xp_refund_share, 0.0, 1.0)
	)
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		if get_essence_item_id(tier).is_empty():
			problems.append(
				"Die Essenz für %s fehlt (essence_*_item_id)." % ItemQuality.get_key_name(tier)
			)
	return problems
