class_name UnlockConditionDef
extends Resource
## Der Meilenstein, der eine Wegmarken-Option freischaltet (PRD Karten, Builds und Entwicklungen
## 10.5): eine Art, worauf sie zählt und wie viel es braucht. Die Zähler kommen aus den
## `MilestoneStats` der Account-Stats und aus den Kills je Zauber (Talentbäume). Startwerte; Daniel
## stellt sie nach seinen Tests ein.

## Worauf der Meilenstein zählt. Die `.tres` speichern die Werte als Zahl: Neue kommen nur ans Ende.
enum Kind {
	## Kills mit einem Zauber (`target_id` = Quellen-ID, z. B. chain_lightning), aus dem Talentbaum.
	## Mehrere Zauber mit Komma getrennt zählen zusammen (Beschwörer: ember_spirits,rune_mine).
	SPELL_KILLS,
	## Kills an Gegnern, die beim Tod geschockt waren.
	SHOCKED_KILLS,
	## Kills an Gegnern, die beim Tod eingefroren waren.
	FROZEN_KILLS,
	## Kritische Treffer.
	CRIT_HITS,
	## Wie oft die Wegmarken-Option `target_id` gewählt wurde.
	WAYPOINT_PICKS,
	## Beendete Läufe, in denen die Option `target_id` auf ihrer Maximalstufe stand.
	MAXED_OPTION_RUNS,
	## Mit wie vielen verschiedenen Start-Zaubern je ein Lauf endete.
	START_SPELLS,
}

## Worauf der Meilenstein zählt.
@export var kind: Kind = Kind.SPELL_KILLS
## Der Zauber, die Wegmarken-Option oder die Option, auf die er zählt; leer bei Arten ohne Ziel.
## Beispiel: chain_lightning.
@export var target_id: String = ""
## So viel braucht es (mindestens 1). Beispiel: 1000.
@export var count: int = 1
## Die Bedingung, wie der Spieler sie liest. Platzhalter {count} = `count` mit Tausenderpunkt.
## Beispiel: „{count} Kills mit dem Kettenblitz“.
@export var text: String = ""


## Der Stand des Zählers. `spell_kills` sind die Kills je Zauber (Quellen-ID) aus den Talentbäumen.
func get_progress(stats: MilestoneStats, spell_kills: Dictionary[String, int]) -> int:
	var progress_by_kind: Dictionary[Kind, int] = {
		Kind.SPELL_KILLS: _sum_spell_kills(spell_kills),
		Kind.SHOCKED_KILLS: stats.shocked_kills,
		Kind.FROZEN_KILLS: stats.frozen_kills,
		Kind.CRIT_HITS: stats.crit_hits,
		Kind.WAYPOINT_PICKS: stats.waypoint_picks.get(target_id, 0),
		Kind.MAXED_OPTION_RUNS: stats.maxed_option_runs.get(target_id, 0),
		Kind.START_SPELLS: stats.count_start_spells(),
	}
	return progress_by_kind[kind]


## Die Quellen-IDs der Zauber, auf deren Kills `SPELL_KILLS` zählt.
func get_spell_ids() -> PackedStringArray:
	return target_id.split(",", false)


func _sum_spell_kills(spell_kills: Dictionary[String, int]) -> int:
	var kills := 0
	for spell_id in get_spell_ids():
		kills += spell_kills.get(spell_id, 0)
	return kills


func is_met(stats: MilestoneStats, spell_kills: Dictionary[String, int]) -> bool:
	return get_progress(stats, spell_kills) >= count


## Der Text mit eingesetzter Zahl (`count_text`: `count`, wie die Oberfläche ihn schreibt).
func describe(count_text: String) -> String:
	return text.format({"count": count_text})


func validate() -> Array[String]:
	var problems: Array[String] = []
	if count < 1:
		problems.append("count muss mindestens 1 sein (ist %d)." % count)
	if text.is_empty():
		problems.append("text fehlt.")
	var needs_target := kind in [Kind.SPELL_KILLS, Kind.WAYPOINT_PICKS, Kind.MAXED_OPTION_RUNS]
	if needs_target and target_id.is_empty():
		problems.append("target_id fehlt.")
	return problems
