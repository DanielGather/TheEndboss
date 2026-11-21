class_name DropChanceBoost
extends RefCounted
## Der Zuschlag der Stufe auf die Drop-Chancen der Gegner (Wunsch von Daniel vom 21.11.2026, vorher
## +10 Prozentpunkte je Stufe ohne Grenze): Jede Chance steigt von Stufe 1 an gleichmäßig auf
## `DungeonDef.drop_chance_max_percent` und erreicht sie auf `DungeonDef.drop_chance_max_tier`;
## danach bleibt sie. Eine Chance, die schon darüber liegt, bleibt, wie sie ist. Reine Rechnung
## (Regel 5), nach `create` nie verändert.

## Wie weit die Stufe auf dem Weg zur Grenze ist: 0 (Stufe 1) bis 1 (Grenze erreicht).
var share: float = 0.0
## Die Grenze in Prozent.
var max_percent: float = 0.0


static func create(boost_share: float, boost_max_percent: float) -> DropChanceBoost:
	var boost := DropChanceBoost.new()
	boost.share = clampf(boost_share, 0.0, 1.0)
	boost.max_percent = boost_max_percent
	return boost


## Kein Zuschlag (Stufe 1, Beute-Tabellen).
static func none() -> DropChanceBoost:
	return create(0.0, 0.0)


## Der Zuschlag dieser Stufe des Dungeons.
static func for_tier(dungeon: DungeonDef, tier: int) -> DropChanceBoost:
	var steps := float(dungeon.drop_chance_max_tier - 1)
	return create(float(tier - 1) / steps, dungeon.drop_chance_max_percent)


## Die Chance in Prozent mit diesem Zuschlag.
func apply(base_percent: float) -> float:
	return base_percent + maxf(max_percent - base_percent, 0.0) * share


## Hebt er überhaupt eine Chance (für die Hinweise in der Oberfläche)?
func is_active() -> bool:
	return share > 0.0 and max_percent > 0.0
