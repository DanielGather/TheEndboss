class_name ChestGoldConfig
extends Resource
## Gold in Truhen (PRD Gold 3.1): ab und zu liegt ein fester Betrag dabei, die Chance hängt an der
## Stufe der Truhe.

@export_group("Gold")
## So viel Gold liegt darin.
@export var gold_amount: int = 100
## Chance in einer Bronze-Truhe (0 bis 1).
@export_range(0.0, 1.0, 0.01) var bronze_chance: float = 0.05
## Chance in einer Silber-Truhe (0 bis 1).
@export_range(0.0, 1.0, 0.01) var silver_chance: float = 0.1
## Chance in einer Gold-Truhe (0 bis 1).
@export_range(0.0, 1.0, 0.01) var gold_chance: float = 0.2

@export_group("Darstellung")
## Format, Farbe und Symbol eines Goldbetrags.
@export var gold_ui: SaleUiConfig
## Zeile im Regeln-Fenster; Platzhalter `{percent}` und `{gold}` (Betrag mit Einheit).
@export var info_format: String = "Mit {percent} % liegen {gold} dabei."


## Die Chance in einer Truhe dieser Stufe.
func get_chance(tier: ChestTier.Tier) -> float:
	match tier:
		ChestTier.Tier.SILVER:
			return silver_chance
		ChestTier.Tier.GOLD:
			return gold_chance
	return bronze_chance


## Prüft sich selbst (Regel 8).
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("gold_amount", gold_amount))
	for chance_name: String in ["bronze_chance", "silver_chance", "gold_chance"]:
		problems.append_array(
			ConfigChecks.find_range_problems(chance_name, get(chance_name), 0.0, 1.0)
		)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"info_format", info_format, PackedStringArray(["percent", "gold"])
		)
	)
	if gold_ui == null:
		problems.append("gold_ui fehlt.")
	return problems
