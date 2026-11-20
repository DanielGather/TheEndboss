class_name DungeonUnlockRequirement
extends Resource
## Was geschafft sein muss, damit ein Dungeon freigeschaltet ist (`unlockRequirement` in
## PRD_Dungeon_Skalierung 10, PRD_Beute_Fortschrittskette 13): eine Stufe eines anderen Dungeons
## (Beispiel: der Turm braucht Krypta Stufe 5) oder ein besiegter Boss (Fahrplan von Daniel: der
## Warlock schaltet Dungeon 2 frei, der Deathknight Dungeon 3).

enum Kind {
	## Eine Stufe von `dungeon_id` ist geschafft.
	DUNGEON_TIER_REACHED,
	## Der Boss `boss_id` ist mindestens einmal besiegt.
	BOSS_DEFEATED,
}

@export_group("Voraussetzung")
## Welche Art von Voraussetzung.
@export var kind: Kind = Kind.DUNGEON_TIER_REACHED
## Bei einer Stufe: ID des Dungeons, in dem sie geschafft sein muss (z. B. "crypt"); ob es ihn
## gibt, prüft `DungeonContent`.
@export var dungeon_id: String = ""
## Bei einer Stufe: die Stufe, die dort mindestens geschafft sein muss (mindestens 1). Beispiel: 5.
@export var tier: int = 1
## Bei einem Boss: seine ID (wie in `boss_roster.tres`, z. B. "warlock"); ob es ihn gibt, prüft
## `GameContent`.
@export var boss_id: String = ""

@export_group("Anzeige")
## Text in der Dungeon-Auswahl, solange er gesperrt ist (z. B. "Besiege den Warlock"). Leer = der
## Standardtext der `DungeonUiConfig` (`locked_format` oder `locked_boss_format`).
@export var locked_text: String = ""


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if kind == Kind.BOSS_DEFEATED:
		if boss_id.strip_edges().is_empty():
			problems.append("boss_id fehlt.")
		return problems
	if dungeon_id.is_empty():
		problems.append("dungeon_id fehlt.")
	if tier < 1:
		problems.append("tier muss mindestens 1 sein (ist %d)." % tier)
	return problems
