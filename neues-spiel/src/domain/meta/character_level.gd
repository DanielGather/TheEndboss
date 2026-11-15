class_name CharacterLevel
extends RefCounted
## Das Level des Charakters (Wunsch von Daniel vom 15.11.2026): aus den EP (Kills mal
## `xp_per_kill`) und der Tabelle `xp_per_level` der `PassiveTreeConfig`; nach dem Ende der Tabelle
## gilt ihr letzter Eintrag weiter, bis `max_level`. Jedes Level-up gibt `points_per_level` Punkte
## für den Passivbaum. Reine Rechnung (Regel 5), nach `from_xp` nie verändert.

## Das Level (ab 1).
var level: int
## EP seit dem Beginn dieses Levels.
var xp_into_level: int
## EP vom Beginn dieses Levels bis zum nächsten (0 auf dem höchsten Level).
var xp_for_next: int
## Alle Punkte, die die Level-ups bisher gegeben haben.
var total_points: int


## Die EP aus den Gesamt-Kills.
static func xp_from_kills(total_kills: int, config: PassiveTreeConfig) -> int:
	return floori(total_kills * config.xp_per_kill)


static func from_xp(total_xp: int, config: PassiveTreeConfig) -> CharacterLevel:
	var info := CharacterLevel.new()
	info.level = 1
	var remaining := maxi(total_xp, 0)
	while info.level < config.max_level:
		var needed := _xp_to_next(info.level, config)
		if remaining < needed:
			break
		remaining -= needed
		info.level += 1
	info.xp_into_level = remaining if info.level < config.max_level else 0
	info.xp_for_next = _xp_to_next(info.level, config) if info.level < config.max_level else 0
	info.total_points = (info.level - 1) * config.points_per_level
	return info


static func from_kills(total_kills: int, config: PassiveTreeConfig) -> CharacterLevel:
	return from_xp(xp_from_kills(total_kills, config), config)


func is_max_level() -> bool:
	return xp_for_next == 0


static func _xp_to_next(level: int, config: PassiveTreeConfig) -> int:
	var table_index := clampi(level - 1, 0, config.xp_per_level.size() - 1)
	return config.xp_per_level[table_index]
