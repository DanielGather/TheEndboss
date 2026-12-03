class_name RunEnemyScaling
extends RefCounted
## Die Gegnerwerte eines Laufs (PRD_Dungeon_Skalierung 4 und 6.2): Beim Start werden die Werte jedes
## Gegners für Dungeon und Stufe einmal aufgelöst (`DungeonValueResolver`) und gemerkt; ein neuer
## Gegner bekommt beim Spawnen sein Abbild mit den Werten dieser Laufzeit (`EnemyDef.scaled`) und
## behält sie. Nichts wird pro Frame zusammengesetzt. Zustand eines Laufs, nie im Spielstand.

const SECONDS_PER_MINUTE: float = 60.0

## Faktor der Relikte auf das Leben aller Gegner (Verfluchte Münze, PRD_Relikte_Katalog 6.2).
var hp_mult: float = 1.0
var _tier: int = 1
var _resolved_by_enemy_id: Dictionary[String, ResolvedValues] = {}
var _director: DirectorConfig
var _elite: EliteConfig
var _overtime: OvertimeConfig
var _modifiers: ActiveModifiers


## Löst alle `enemies` für `dungeon` auf `tier` auf.
static func create(
	resolver: DungeonValueResolver,
	dungeon: DungeonDef,
	enemies: Array[EnemyDef],
	tier: int,
	modifiers: ActiveModifiers = null
) -> RunEnemyScaling:
	var scaling := RunEnemyScaling.new()
	scaling._tier = tier
	scaling._modifiers = (
		modifiers if modifiers != null else ActiveModifiers.create([] as Array[DungeonModifierDef])
	)
	var dungeon_values := resolver.resolve(dungeon, null, tier)
	scaling._director = dungeon_values.director
	scaling._elite = dungeon_values.elite
	scaling._overtime = dungeon_values.overtime
	for enemy_def in enemies:
		scaling._resolved_by_enemy_id[enemy_def.id] = resolver.resolve(dungeon, enemy_def, tier)
	return scaling


func get_tier() -> int:
	return _tier


## Die Director-Config dieser Stufe in diesem Dungeon (nur lesen).
func get_director() -> DirectorConfig:
	return _director


## Die Druckphase dieses Dungeons (nur lesen).
func get_overtime() -> OvertimeConfig:
	return _overtime


## Der Lauf geht in den Endlos-Modus: Die Druckphase beginnt ab `start_at_sec` (die Laufzeit in
## diesem Moment). Danach wachsen Leben und Schaden neuer Gegner nach den Kurven der Druckphase.
func start_overtime(start_at_sec: float) -> void:
	_overtime = _overtime.duplicate_deep() as OvertimeConfig
	_overtime.enabled = true
	_overtime.start_at_sec = start_at_sec


## Die Modifikatoren dieses Laufs (nur lesen).
func get_modifiers() -> ActiveModifiers:
	return _modifiers


## Die Elite-Config dieser Stufe in diesem Dungeon (nur lesen).
func get_elite() -> EliteConfig:
	return _elite


## Die aufgelösten Werte dieses Gegners (nur lesen).
func get_resolved(enemy_id: String) -> ResolvedValues:
	return _resolved_by_enemy_id[enemy_id]


## Die Multiplikatoren dieses Gegners nach `elapsed_seconds` Laufzeit, als Elite mit den
## Elite-Multiplikatoren und den Faktoren seiner `affixes`, dazu Modifikatoren und Druckphase.
func get_multipliers(
	enemy_id: String, elapsed_seconds: float, is_elite: bool = false, affixes: Array[AffixDef] = []
) -> EnemyStatMultipliers:
	var resolved := get_resolved(enemy_id)
	var multipliers := EnemyStatMultipliers.compute(
		resolved.scaling,
		_tier,
		elapsed_seconds / SECONDS_PER_MINUTE,
		_elite.multipliers if is_elite else null,
		affixes
	)
	_modifiers.apply_to_enemy(resolved.enemy_def, multipliers)
	multipliers.hp *= _overtime.get_hp_multiplier(elapsed_seconds) * hp_mult
	multipliers.damage *= _overtime.get_damage_multiplier(elapsed_seconds)
	return multipliers


## Das Abbild dieses Gegners mit den Werten nach `elapsed_seconds` Laufzeit (als Elite mit den
## Elite-Multiplikatoren und den Faktoren seiner `affixes`), dazu seine Resistenzen dieser Stufe
## (`EnemyResistanceScaling`; als Elite mit dem Elite-Faktor).
func scale(
	enemy_id: String, elapsed_seconds: float, is_elite: bool = false, affixes: Array[AffixDef] = []
) -> EnemyDef:
	var resolved := get_resolved(enemy_id)
	var scaled_def := resolved.enemy_def.scaled(
		get_multipliers(enemy_id, elapsed_seconds, is_elite, affixes), resolved.scaling.limits
	)
	scaled_def.resistances = EnemyResistanceScaling.resolve(
		scaled_def.resistances, resolved.scaling, _tier, _elite.multipliers if is_elite else null
	)
	return scaled_def
