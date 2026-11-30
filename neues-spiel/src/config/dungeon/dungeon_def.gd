class_name DungeonDef
extends Resource
## Ein Dungeon als reiner Config-Eintrag (`DungeonDef` in PRD_Dungeon_Skalierung 10): Name, Stufen,
## feste Wellen, Endbedingung und die Überschreibungen der Skalierung. Ein neuer Dungeon ist eine
## neue `.tres` dieser Klasse in `DungeonContent.dungeons`, ohne Code. Die Welt, das
## Leveling und die Beute stehen in der `DungeonConfig` und gelten für alle Dungeons.
##
## Wer spawnt, bestimmt `spawn_mode`: feste Wellen (`scripted_waves`, der bisherige Ablauf), der
## Wellen-Director aus dem `enemy_pool`, oder beides. Modifikatoren, Overtime und Boss kommen mit
## ihren PRD-Schritten.

## Wer die Gegner spawnt (`SpawnMode` in PRD_Dungeon_Skalierung 7.5).
enum SpawnMode {
	## Nur die festen Wellen (wie bisher). Das PRD macht `HYBRID` zum Standard für neue Dungeons;
	## hier ist `SCRIPTED` der Standard, damit ein leerer Pool nicht ungültig ist.
	SCRIPTED,
	## Nur der Director aus dem Pool.
	DIRECTOR,
	## Der Director läuft dauerhaft, die festen Wellen kommen als Ereignisse dazu.
	HYBRID,
}

@export_group("Dungeon")
## Eindeutige ID (z. B. "crypt").
@export var id: String = ""
## Name im Spiel.
@export var display_name: String = ""
## Kurze Beschreibung für die Auswahl.
@export var description: String = ""
## Reihenfolge in der Auswahl, kleinste zuerst. Der Dungeon mit der kleinsten Zahl ist der erste.
@export var sort_order: int = 0

@export_group("Kachel")
## Die Akzentfarbe des Dungeons (Regel 14): Schein hinter dem Bild der Kachel, Linie unter dem Kopf
## und Reiter-Strich des Detailfensters. Deckend und klar verschieden von den Bossen.
@export var accent_color: Color = Color.WHITE
## Der Gegner, der die Kachel zeigt: sein Lauf-Clip in der Bildgröße seines Sheets. null = die
## Kachel zeigt nur den Schein.
@export var portrait_sprite: EnemySpriteDef
## Vergrößerung des Bildes auf der Kachel; ganzzahlig bleibt es scharf. Mindestens 1.
@export var portrait_scale: float = 3.0

@export_group("Freischaltung")
## Was geschafft sein muss, damit der Dungeon wählbar ist (optional, leer = von Anfang an).
@export var unlock_requirement: DungeonUnlockRequirement

@export_group("Stufen")
## Niedrigste Stufe (mindestens 1), meist 1. Auf ihr beginnt der Lauf.
@export var min_tier: int = 1
## Höchste Stufe (mindestens `min_tier`). 0 = unbegrenzt.
@export var max_tier: int = 0
## Mehr Beute je Stufe (PRD Balancing-Leiter 6, Grenze nach Wunsch von Daniel vom 21.11.2026):
## Jede Drop-Chance der Gegner über 0 steigt von Stufe 1 an gleichmäßig bis auf diesen Wert in
## Prozent (0 bis 100) und bleibt danach dort; liegt sie schon darüber, bleibt sie
## (`DropChanceBoost`). 0 = kein Zuschlag. Beispiel: 40.
@export_range(0.0, 100.0, 0.1) var drop_chance_max_percent: float = 40.0
## Auf dieser Stufe erreichen die Drop-Chancen `drop_chance_max_percent` (mindestens 2). Beispiel:
## 10 = Stufe 5 ist 4 von 9 Schritten weit (15 % werden 26 %).
@export var drop_chance_max_tier: int = 10

@export_group("Karte")
## Die unendliche Karte (PRD_Dungeon2_Friedhof): Der Spielbereich läuft mit der Figur mit, die
## Kamera folgt ihr. Leer = feste Arena in Größe von `DungeonConfig.world_size` (wie die Krypta).
@export var map: InfiniteMapDef

@export_group("Beute")
## Zusätzliche Beute neben den Drops der Gegner (Elite-Zusatz, PRD_Beute_Fortschrittskette). Der
## Stufen-Zuschlag oben gilt dort nicht. Leer = keine.
@export var loot: DungeonLootConfig

@export_group("Ablauf")
## Wer spawnt: feste Wellen, Director oder beides.
@export var spawn_mode: SpawnMode = SpawnMode.SCRIPTED
## Wann der Lauf endet (z. B. alle besiegen nach der letzten Welle). "Alle besiegen" passt nur zu
## `SCRIPTED`: Der Director spawnt dauerhaft weiter.
@export var end_condition: DungeonEndCondition
## Darf der Spieler nach einer geschafften Stufe "Endlos weiterspielen"? Dann wird es ab diesem
## Moment immer schwieriger (Druckphase), bis die Figur fällt; die Stufe zählt als geschafft.
@export var allows_endless_continuation: bool = true
## Nur für Endlos-Dungeons (Endbedingung `PlayerDeathEndCondition`): Ab dieser Laufzeit in Sekunden
## gilt die Stufe als geschafft, auch wenn der Lauf später mit dem Tod endet (größer als 0).
## Beispiel: 300 (PRD_Dungeon_Skalierung 10, `endlessClearAtSec`).
@export var endless_clear_at_sec: float = 300.0
## Der Gegner-Pool für den Director (nötig bei `DIRECTOR` und `HYBRID`). Eine Stufe kann ihn
## komplett ersetzen (`TierOverrideDef.enemy_pool`).
@export var enemy_pool: Array[EnemyPoolEntry] = []
## Die festen Wellen (der bisherige Ablauf; nötig bei `SCRIPTED` und `HYBRID`). Pro Welle
## stellst du ein, WELCHE Gegner und WIE VIELE
## davon kommen. Läuft eine Welle ab, bevor alle Einheiten gespawnt sind, spawnt der Rest nicht mehr
## nach; die nächste Welle beginnt trotzdem pünktlich.
@export var scripted_waves: Array[DungeonWaveDef] = []

@export_group("Boss")
## Der Boss des Dungeons (optional); nötig für die Endbedingung `BossKilledEndCondition`. Der Boss
## selbst folgt in einem eigenen PRD, hier ist nur der Anschluss.
@export var boss: DungeonBossDef

@export_group("Modifikatoren")
## IDs der Modifikatoren, die in diesem Dungeon gelten (`DungeonContent.modifiers`). Beispiel:
## ["swarm"].
@export var modifiers: PackedStringArray = PackedStringArray()

@export_group("Überschreibungen")
## Andere Druckphase in diesem Dungeon (Ebene 3, optional); die globale ist ausgeschaltet.
@export var overtime: OvertimeOverride
## Andere Gegner-Skalierung in diesem Dungeon (Ebene 3 der Hierarchie, optional).
@export var scaling: EnemyScalingOverride
## Anderer Director in diesem Dungeon (Ebene 3, optional).
@export var director: DirectorOverride
## Andere Elite-Werte in diesem Dungeon (Ebene 3, optional).
@export var elite: EliteOverride
## Andere empfohlene Stärke in diesem Dungeon (Ebene 3, optional).
@export var power: RecommendedPowerOverride
## Andere Gewichtung der Ausrüstung im Dungeon (Ebene 3, optional), z. B. Lebensraub zählt nicht.
@export var stat_weights: StatWeightsOverride
## Überschreibungen einzelner Gegner in diesem Dungeon (Ebene 4): andere Basiswerte oder Skalierung.
## Je Gegner höchstens ein Eintrag.
@export var enemy_overrides: Array[DungeonEnemyOverride] = []
## Überschreibungen einzelner Stufen (Ebene 5, die oberste). Je Stufe höchstens ein Eintrag.
@export var tier_overrides: Array[TierOverrideDef] = []


## Gibt es diese Stufe in diesem Dungeon?
func has_tier(tier: int) -> bool:
	return tier >= min_tier and (max_tier == 0 or tier <= max_tier)


## Die IDs der Modifikatoren auf dieser Stufe: die des Dungeons, dann die der Stufe.
func get_modifier_ids(tier: int) -> PackedStringArray:
	var ids := modifiers.duplicate()
	var tier_override := find_tier_override(tier)
	if tier_override != null:
		ids.append_array(tier_override.add_modifiers)
	return ids


## Ist es ein Endlos-Dungeon, in dem nur der Tod den Lauf beendet (`PlayerDeathEndCondition`)?
## Dort wird es automatisch immer schwieriger (siehe
## `EnemyScalingConfig.time_scaling_always_in_endless` und
## `OvertimeConfig.enabled_in_endless_dungeons`).
func is_endless() -> bool:
	return end_condition is PlayerDeathEndCondition


## Gilt ein Lauf als geschafft? Wenn er durch seine Endbedingung endete (`completed`), und in einem
## Endlos-Dungeon, wenn er `endless_clear_at_sec` erreicht hat, auch wenn er mit dem Tod endete.
func is_run_cleared(completed: bool, elapsed_seconds: float) -> bool:
	return completed or (is_endless() and elapsed_seconds >= endless_clear_at_sec)


## Läuft der Director in diesem Dungeon?
func uses_director() -> bool:
	return spawn_mode != SpawnMode.SCRIPTED


## Spawnen die festen Wellen in diesem Dungeon?
func uses_scripted_waves() -> bool:
	return spawn_mode != SpawnMode.DIRECTOR


## Der Pool dieser Stufe: der ersetzende Pool der Stufe, sonst der des Dungeons.
func get_enemy_pool(tier: int) -> Array[EnemyPoolEntry]:
	var tier_override := find_tier_override(tier)
	if tier_override != null and not tier_override.enemy_pool.is_empty():
		return tier_override.enemy_pool
	return enemy_pool


## Die Überschreibung dieses Gegners in diesem Dungeon, oder `null`.
func find_enemy_override(enemy_id: String) -> DungeonEnemyOverride:
	for enemy_override in enemy_overrides:
		if enemy_override != null and enemy_override.enemy_id == enemy_id:
			return enemy_override
	return null


## Die Überschreibungen dieser Stufe, oder `null`.
func find_tier_override(tier: int) -> TierOverrideDef:
	for tier_override in tier_overrides:
		if tier_override != null and tier_override.tier == tier:
			return tier_override
	return null


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Gegner existieren und die Basisfelder
## zu ihnen passen, prüft `DungeonContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id.is_empty():
		problems.append("id fehlt.")
	if display_name.is_empty():
		problems.append("display_name fehlt.")
	if accent_color.a < 1.0:
		problems.append("accent_color muss deckend sein (Alpha 1).")
	if portrait_scale < 1.0:
		problems.append("portrait_scale muss mindestens 1 sein (ist %s)." % portrait_scale)
	if unlock_requirement != null:
		for requirement_problem in unlock_requirement.validate():
			problems.append("unlock_requirement: %s" % requirement_problem)
		if unlock_requirement.dungeon_id == id:
			problems.append("unlock_requirement: Ein Dungeon kann sich nicht selbst freischalten.")
	if map != null:
		for map_problem in map.validate():
			problems.append("map: %s" % map_problem)
	if loot != null:
		for loot_problem in loot.validate():
			problems.append("loot: %s" % loot_problem)
	problems.append_array(_find_boss_problems())
	problems.append_array(
		ConfigChecks.find_range_problems(
			"drop_chance_max_percent", drop_chance_max_percent, 0.0, 100.0
		)
	)
	if drop_chance_max_tier < 2:
		problems.append(
			"drop_chance_max_tier muss mindestens 2 sein (ist %d)." % drop_chance_max_tier
		)
	problems.append_array(
		ConfigChecks.find_positive_problems("endless_clear_at_sec", endless_clear_at_sec)
	)
	problems.append_array(_find_tier_problems())
	problems.append_array(_find_wave_problems())
	problems.append_array(_find_override_problems())
	return problems


func _find_boss_problems() -> Array[String]:
	var problems: Array[String] = []
	if boss != null:
		for boss_problem in boss.validate():
			problems.append("boss: %s" % boss_problem)
	if end_condition is BossKilledEndCondition and boss == null:
		problems.append("end_condition: Die Endbedingung Boss besiegt braucht einen boss.")
	return problems


func _find_tier_problems() -> Array[String]:
	var problems: Array[String] = []
	if min_tier < 1:
		problems.append("min_tier muss mindestens 1 sein (ist %d)." % min_tier)
	if max_tier != 0 and max_tier < min_tier:
		problems.append(
			(
				"max_tier (%d) darf nicht unter min_tier (%d) liegen (0 = unbegrenzt)."
				% [max_tier, min_tier]
			)
		)
	return problems


func _find_wave_problems() -> Array[String]:
	var problems: Array[String] = []
	if uses_scripted_waves() and scripted_waves.is_empty():
		problems.append("scripted_waves ist leer.")
	if uses_director():
		problems.append_array(_find_pool_problems())
		if end_condition is DefeatAllEnemiesEndCondition:
			problems.append("end_condition: Alle besiegen endet nie, solange der Director spawnt.")
	for wave_index in scripted_waves.size():
		var wave := scripted_waves[wave_index]
		if wave == null:
			problems.append("scripted_waves[%d] fehlt." % wave_index)
			continue
		for wave_problem in wave.validate():
			problems.append("scripted_waves[%d]: %s" % [wave_index, wave_problem])

	if end_condition == null:
		problems.append("end_condition fehlt.")
		return problems
	for end_problem in end_condition.validate():
		problems.append("end_condition: %s" % end_problem)
	var valid_waves: Array[DungeonWaveDef] = []
	for wave in scripted_waves:
		if wave != null:
			valid_waves.append(wave)
	for end_problem in end_condition.find_wave_problems(valid_waves):
		problems.append("end_condition: %s" % end_problem)
	return problems


func _find_pool_problems() -> Array[String]:
	var problems: Array[String] = []
	if enemy_pool.is_empty():
		problems.append("enemy_pool ist leer (nötig mit Director).")
	problems.append_array(_find_pool_entry_problems("enemy_pool", enemy_pool))
	for tier_override in tier_overrides:
		if tier_override != null:
			problems.append_array(
				_find_pool_entry_problems(
					"tier_overrides (Stufe %d).enemy_pool" % tier_override.tier,
					tier_override.enemy_pool
				)
			)
	return problems


func _find_pool_entry_problems(pool_name: String, pool: Array[EnemyPoolEntry]) -> Array[String]:
	var problems: Array[String] = []
	for entry_index in pool.size():
		if pool[entry_index] == null:
			problems.append("%s[%d] fehlt." % [pool_name, entry_index])
			continue
		for entry_problem in pool[entry_index].validate():
			problems.append("%s[%d]: %s" % [pool_name, entry_index, entry_problem])
	return problems


func _find_override_problems() -> Array[String]:
	var problems: Array[String] = []
	for override_name: String in [
		"scaling", "director", "elite", "power", "overtime", "stat_weights"
	]:
		var field_override: ConfigOverride = get(override_name)
		if field_override == null:
			continue
		for override_problem in field_override.find_problems():
			problems.append("%s: %s" % [override_name, override_problem])

	var seen_enemy_ids: Dictionary[String, bool] = {}
	for override_index in enemy_overrides.size():
		var enemy_override := enemy_overrides[override_index]
		if enemy_override == null:
			problems.append("enemy_overrides[%d] fehlt." % override_index)
			continue
		for override_problem in enemy_override.validate():
			problems.append("enemy_overrides[%d]: %s" % [override_index, override_problem])
		if seen_enemy_ids.has(enemy_override.enemy_id):
			problems.append('enemy_overrides: doppelter Gegner "%s".' % enemy_override.enemy_id)
		seen_enemy_ids[enemy_override.enemy_id] = true

	var seen_tiers: Dictionary[int, bool] = {}
	for override_index in tier_overrides.size():
		var tier_override := tier_overrides[override_index]
		if tier_override == null:
			problems.append("tier_overrides[%d] fehlt." % override_index)
			continue
		for override_problem in tier_override.validate():
			problems.append("tier_overrides[%d]: %s" % [override_index, override_problem])
		if seen_tiers.has(tier_override.tier):
			problems.append("tier_overrides: doppelte Stufe %d." % tier_override.tier)
		seen_tiers[tier_override.tier] = true
	return problems
