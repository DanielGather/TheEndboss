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
var _elite: EliteConfig


## Löst alle `enemies` für `dungeon` auf `tier` auf.
static func create(
	resolver: DungeonValueResolver, dungeon: DungeonDef, enemies: Array[EnemyDef], tier: int
) -> RunEnemyScaling:
	var scaling := RunEnemyScaling.new()
	scaling._tier = tier
	var dungeon_values := resolver.resolve(dungeon, null, tier)
	scaling._director = dungeon_values.director
	scaling._elite = dungeon_values.elite
	for enemy_def in enemies:
		scaling._resolved_by_enemy_id[enemy_def.id] = resolver.resolve(dungeon, enemy_def, tier)
	return scaling


func get_tier() -> int:
	return _tier


## Die Director-Config dieser Stufe in diesem Dungeon (nur lesen).
func get_director() -> DirectorConfig:
	return _director


## Die Elite-Config dieser Stufe in diesem Dungeon (nur lesen).
func get_elite() -> EliteConfig:
	return _elite


## Die aufgelösten Werte dieses Gegners (nur lesen).
func get_resolved(enemy_id: String) -> ResolvedValues:
	return _resolved_by_enemy_id[enemy_id]


## Die Multiplikatoren dieses Gegners nach `elapsed_seconds` Laufzeit, als Elite mit den
## Elite-Multiplikatoren und den Faktoren seiner `affixes`.
func get_multipliers(
	enemy_id: String, elapsed_seconds: float, is_elite: bool = false, affixes: Array[AffixDef] = []
) -> EnemyStatMultipliers:
	return EnemyStatMultipliers.compute(
		get_resolved(enemy_id).scaling,
		_tier,
		elapsed_seconds / SECONDS_PER_MINUTE,
		_elite.multipliers if is_elite else null,
		affixes
	)


## Das Abbild dieses Gegners mit den Werten nach `elapsed_seconds` Laufzeit (als Elite mit den
## Elite-Multiplikatoren und den Faktoren seiner `affixes`).
func scale(
	enemy_id: String, elapsed_seconds: float, is_elite: bool = false, affixes: Array[AffixDef] = []
) -> EnemyDef:
	var resolved := get_resolved(enemy_id)
	return resolved.enemy_def.scaled(
		get_multipliers(enemy_id, elapsed_seconds, is_elite, affixes), resolved.scaling.limits
	)
