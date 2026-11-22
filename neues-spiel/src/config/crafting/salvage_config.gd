class_name SalvageConfig
extends Resource
## Die Regeln des Einschmelzens (PRD Einschmelzen 3.1): Wie viel von Barren und Berufs-XP eines
## hergestellten Stücks zurückkommt und wie viel Schmelzessenz jede Qualitätsstufe bringt. Welche
## Barren und XP ein Stück gekostet hat, steht im Rezept, das es herstellt.

@export_group("Rückgabe")
## Anteil der Barren aus dem Rezept des Stücks, je Zutat gerundet (0,4 = 40 %: 3 Barren → 1). Unter
## 1, sonst wäre Herstellen gratis. Ein Stück ohne Rezept (Beute) gibt keine Barren.
@export_range(0.0, 1.0, 0.01) var ingot_refund_share: float = 0.4
## Anteil der XP des Rezepts, die sein Beruf (Schmieden oder Juwelier) beim Einschmelzen bekommt,
## gerundet (0,25: 48 XP → 12).
@export_range(0.0, 1.0, 0.01) var xp_refund_share: float = 0.25

@export_group("Schmelzessenz")
## Item-ID der Schmelzessenz, ein Material.
@export var essence_item_id: String = "smelt_essence"
## Essenz für ein Stück der Stufe Normal.
@export var essence_normal: int = 1
## Essenz für ein Stück der Stufe Gut.
@export var essence_good: int = 1
## Essenz für ein Stück der Stufe Erlesen.
@export var essence_fine: int = 2
## Essenz für ein Meisterwerk.
@export var essence_masterwork: int = 4
## Essenz für ein Kunstwerk.
@export var essence_artwork: int = 8


## Wie viel Essenz ein Stück dieser Stufe bringt.
func get_essence(tier: ItemQuality.Tier) -> int:
	match tier:
		ItemQuality.Tier.GOOD:
			return essence_good
		ItemQuality.Tier.FINE:
			return essence_fine
		ItemQuality.Tier.MASTERWORK:
			return essence_masterwork
		ItemQuality.Tier.ARTWORK:
			return essence_artwork
	return essence_normal


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Essenz ein Material ist, prüft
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
	if essence_item_id.is_empty():
		problems.append("essence_item_id fehlt.")
	var essence_amounts: Dictionary[String, int] = {
		"essence_normal": essence_normal,
		"essence_good": essence_good,
		"essence_fine": essence_fine,
		"essence_masterwork": essence_masterwork,
		"essence_artwork": essence_artwork,
	}
	for amount_name in essence_amounts:
		if essence_amounts[amount_name] < 0:
			problems.append(
				"%s darf nicht negativ sein (ist %d)." % [amount_name, essence_amounts[amount_name]]
			)
	return problems
