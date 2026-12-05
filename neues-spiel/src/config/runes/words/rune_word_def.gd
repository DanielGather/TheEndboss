class_name RuneWordDef
extends Resource
## Ein Runenwort (PRD Zauber, Auslöser, Runenwörter 6.1): bestimmte Unterstützungs-Runen in
## benachbarten Plätzen, in genau dieser Reihenfolge von links nach rechts, geben dem Hauptzauber
## zusätzlich zu ihren eigenen Wirkungen eine Zusatzregel. Die Stufe des Worts ist die niedrigste
## wirkende Stufe seiner Runen (`RuneWordCatalog.max_word_level`), die Regel steht je Stufe hier.
## Erkannt wird es beim Bauen des Stabs (`RuneWords`, `StaffLoadout.rune_words`).

## Kennung, über alle Wörter eindeutig. Beispiel: &"barrage".
@export var id: StringName = &""
## Name im Spiel. Beispiel: "Sperrfeuer".
@export var display_name: String = ""
## Was das Wort bewirkt, ohne seine Runenfolge (die finden Spieler nur durch Ausprobieren und
## Runentafeln, PRD 6.2); die Enzyklopädie verdeckt den Namen, solange es unbekannt ist.
@export_multiline var description: String = ""
## Akzentfarbe des Worts (Regel 14): Name im Runen-Fenster, Linie zwischen seinen Runen.
@export var accent_color: Color = Color.WHITE
## Tags, die der Zauber haben muss, damit sich das Wort bildet (`AbilityTag`-Bitfeld; 0 = jeder
## Zauber). Ohne sie täte die Zusatzregel nichts, z. B. Runen, die Glutgeister über Erbe erben.
@export_flags(
	"Projektil:1",
	"AOE:2",
	"Feuer:4",
	"Aura:8",
	"Bewegung:16",
	"Frost:32",
	"Blitz:64",
	"Kette:128",
	"Kanal:256",
	"Begleiter:512",
	"Falle:1024"
)
var required_tags: int = 0
## Die Runenfolge von links nach rechts (Kennungen der Unterstützungs-Runen, mindestens zwei).
@export var rune_ids: Array[StringName] = []
## Die Zusatzregel je Stufe (Index 0 = Stufe 1), genau `RuneWordCatalog.level_count` Einträge.
@export var effects_by_level: Array[RuneWordEffect] = []


## Bildet sich das Wort bei einem Zauber mit diesen Tags?
func fits_tags(ability_tags: int) -> bool:
	return (ability_tags & required_tags) == required_tags


## Die Zusatzregel dieser Stufe (1 = erste); über der letzten die letzte.
func get_effect(level: int) -> RuneWordEffect:
	return effects_by_level[clampi(level, 1, effects_by_level.size()) - 1]


## Prüft sich selbst (Regel 8) mit `level_count` Stufen gegen die Runen in `runes`. Leere Liste =
## gültig.
func validate(level_count: int, runes: RuneCatalog) -> Array[String]:
	var problems: Array[String] = []
	if String(id).is_empty():
		problems.append("id fehlt.")
	if display_name.strip_edges().is_empty() or description.strip_edges().is_empty():
		problems.append("display_name und description dürfen nicht leer sein.")
	if rune_ids.size() < 2:
		problems.append("rune_ids braucht mindestens zwei Runen.")
	for rune_id in rune_ids:
		if runes != null and runes.get_support_rune(rune_id) == null:
			problems.append('Rune "%s" gibt es nicht.' % rune_id)
	if effects_by_level.size() != level_count:
		problems.append(
			(
				"effects_by_level braucht %d Einträge (hat %d)."
				% [level_count, effects_by_level.size()]
			)
		)
	for index in effects_by_level.size():
		var effect := effects_by_level[index]
		if effect == null:
			problems.append("effects_by_level[%d] fehlt." % index)
			continue
		for effect_problem in effect.validate():
			problems.append("effects_by_level[%d]: %s" % [index, effect_problem])
	return problems
