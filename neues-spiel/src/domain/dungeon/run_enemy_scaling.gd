class_name RunEnemyScaling
extends RefCounted
## Die Gegnerwerte eines Laufs (PRD_Dungeon_Skalierung 4 und 6.2): Beim Start werden die Werte jedes
## Gegners für Dungeon und Stufe einmal aufgelöst (`DungeonValueResolver`) und gemerkt; ein neuer
## Gegner bekommt beim Spawnen sein Abbild mit den Werten dieser Laufzeit (`EnemyDef.scaled`) und
## behält sie. Nichts wird pro Frame zusammengesetzt. Zustand eines Laufs, nie im Spielstand.

const SECONDS_PER_MINUTE: float = 60.0

var _tier: int = 1
var _resolved_by_enemy_id: Dictionary[String, ResolvedValues] = {}
var _director: DirectorConfig


## Löst alle `enemies` für `dungeon` auf `tier` auf.
static func create(
	resolver: DungeonValueResolver, dungeon: DungeonDef, enemies: Array[EnemyDef], tier: int
) -> RunEnemyScaling:
	var scaling := RunEnemyScaling.new()
	scaling._tier = tier
	scaling._director = resolver.resolve(dungeon, null, tier).director
	for enemy_def in enemies:
		scaling._resolved_by_enemy_id[enemy_def.id] = resolver.resolve(dungeon, enemy_def, tier)
	return scaling


func get_tier() -> int:
	return _tier


## Die Director-Config dieser Stufe in diesem Dungeon (nur lesen).
func get_director() -> DirectorConfig:
	return _director


## Die aufgelösten Werte dieses Gegners (nur lesen).
func get_resolved(enemy_id: String) -> ResolvedValues:
	return _resolved_by_enemy_id[enemy_id]


## Das Abbild dieses Gegners mit den Werten nach `elapsed_seconds` Laufzeit.
func scale(enemy_id: String, elapsed_seconds: float) -> EnemyDef:
	var resolved := get_resolved(enemy_id)
	var multipliers := EnemyStatMultipliers.compute(
		resolved.scaling, _tier, elapsed_seconds / SECONDS_PER_MINUTE
	)
	return resolved.enemy_def.scaled(multipliers, resolved.scaling.limits)
