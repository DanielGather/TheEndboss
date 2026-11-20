class_name RelicDropConfig
extends Resource
## Relikte aus Truhen (PRD_Sockel_Praegen 9): die Chance je Truhen-Stufe und aus welchem Pool sie
## kommen. Bronze gibt keine, Silber mit `silver_chance` eins aus dem seltenen Pool, Gold immer
## eins: mit `gold_pool_share` aus dem Gold-Pool, sonst aus dem seltenen. Die Pools sind
## `LootTableDef`s mit gewichteten Einträgen (Gewicht je Relikt).

@export_group("Chancen")
## Chance auf ein Relikt in einer Bronze-Truhe (0 bis 1).
@export_range(0.0, 1.0, 0.01) var bronze_chance: float = 0.0
## Chance auf ein Relikt in einer Silber-Truhe (0 bis 1).
@export_range(0.0, 1.0, 0.01) var silver_chance: float = 0.35
## Chance auf ein Relikt in einer Gold-Truhe (0 bis 1).
@export_range(0.0, 1.0, 0.01) var gold_chance: float = 1.0
## Anteil der Relikte aus Gold-Truhen, die aus dem Gold-Pool kommen (der Rest aus dem seltenen).
@export_range(0.0, 1.0, 0.01) var gold_pool_share: float = 0.3

@export_group("Pools")
## Der seltene Pool (Silber, und Gold zu `1 - gold_pool_share`).
@export var rare_pool: LootTableDef
## Der Gold-Pool (Legendär und Verflucht).
@export var gold_pool: LootTableDef


## Die Chance auf ein Relikt in einer Truhe dieser Stufe.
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
	for chance_name: String in ["bronze_chance", "silver_chance", "gold_chance", "gold_pool_share"]:
		problems.append_array(
			ConfigChecks.find_range_problems(chance_name, get(chance_name), 0.0, 1.0)
		)
	for pool_name: String in ["rare_pool", "gold_pool"]:
		var pool := get(pool_name) as LootTableDef
		if pool == null or pool.weighted.is_empty():
			problems.append("%s braucht gewichtete Einträge." % pool_name)
	return problems
