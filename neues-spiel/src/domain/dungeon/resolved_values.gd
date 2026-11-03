class_name ResolvedValues
extends RefCounted
## Das Ergebnis von `DungeonValueResolver.resolve` (`ResolvedValues` in PRD_Dungeon_Skalierung 4):
## die Skalierung, der Director, die Elite-Werte und (mit einem Gegner) dessen Basiswerte, nachdem
## alle fünf Ebenen darübergelegt wurden, dazu die Herkunft jedes überschriebenen Felds. Der Lauf
## berechnet es einmal beim Start und merkt es sich; die Werte werden danach nie verändert.

## Auf welcher Ebene ein Wert zuletzt gesetzt wurde. Die Reihenfolge ist die der Hierarchie.
enum Origin {
	## Die globale Config (`DungeonContent.scaling` und Verwandte) oder der Gegnertyp selbst.
	GLOBAL,
	## Die Skalierung am Gegnertyp (`EnemyDef.scaling`).
	ENEMY,
	## Der Dungeon (`DungeonDef.scaling`, `director`, `elite`).
	DUNGEON,
	## Ein Gegner in einem Dungeon (`DungeonDef.enemy_overrides`).
	DUNGEON_ENEMY,
	## Eine Stufe (`DungeonDef.tier_overrides`).
	TIER,
}

## Die Pfad-Vorsätze der Herkunft: `scaling.hp.per_tier`, `director.tick_ms`, `elite.base_chance`,
## `base.hp`.
const SCALING_PREFIX: String = "scaling"
const DIRECTOR_PREFIX: String = "director"
const ELITE_PREFIX: String = "elite"
const BASE_PREFIX: String = "base"
const POWER_PREFIX: String = "power"
const OVERTIME_PREFIX: String = "overtime"
const STAT_WEIGHTS_PREFIX: String = "stat_weights"

## Die Gegner-Skalierung für diesen Gegner (ohne Gegner: Ebenen ohne Gegner).
var scaling: EnemyScalingConfig
## Der Director.
var director: DirectorConfig
## Die Elite-Werte.
var elite: EliteConfig
## Die Druckphase (Zeitpunkt, Kurven, Hinweis).
var overtime: OvertimeConfig
## Die empfohlene Stärke (Modus, Basis, Schwellen).
var recommended_power: RecommendedPowerConfig
## Wie stark die Ausrüstung im Dungeon zählt (die globale Gewichtung mit den Überschreibungen).
var stat_weights: DungeonStatWeights
## Der Gegner mit seinen Basiswerten in diesem Dungeon auf dieser Stufe (eine Kopie mit den
## Überschreibungen); `null`, wenn kein Gegner gefragt war.
var enemy_def: EnemyDef = null

var _origins: Dictionary[String, int] = {}


## Merkt, dass `field_path` (mit Vorsatz, z. B. `scaling.hp.per_tier`) auf `origin` gesetzt wurde.
## Frühere Einträge darunter (`scaling.hp.per_tier.factor`) sind damit ersetzt.
func record(field_path: String, origin: Origin) -> void:
	var nested_prefix := field_path + "."
	for known_path: String in _origins.keys():
		if known_path.begins_with(nested_prefix):
			_origins.erase(known_path)
	_origins[field_path] = origin


## Woher der Wert von `field_path` stammt: der genaueste gemerkte Pfad, der ihm entspricht oder ein
## Vorfahre ist; sonst `GLOBAL`.
func get_origin(field_path: String) -> Origin:
	var searched_path := field_path
	while true:
		if _origins.has(searched_path):
			return _origins[searched_path] as Origin
		if not searched_path.contains("."):
			return Origin.GLOBAL
		searched_path = searched_path.substr(0, searched_path.rfind("."))
	return Origin.GLOBAL
