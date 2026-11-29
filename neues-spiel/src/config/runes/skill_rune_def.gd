class_name SkillRuneDef
extends Resource
## Eine Fertigkeits-Rune (PRD Stäbe/Runen/Passivbaum 5.3): Sie bestimmt, was der Stab zaubert. Die
## Werte der Fähigkeit (Schaden, Abklingzeit, Reichweite, Tempo, Tags) bleiben, wo sie sind: in
## der `AbilityDef` des Dungeons und der Config der Arena; die Rune verweist nur darauf.

@export_group("Anzeige")
## Stabile Kennung. Nicht umbenennen (Spielstand).
@export var id: StringName = &""
## Name der Rune und ihrer Fertigkeit in der Oberfläche.
@export var display_name: String = ""
## Erklärung für den Spieler.
@export_multiline var description: String = ""
## Akzentfarbe (Regel 14).
@export var accent_color: Color = Color.WHITE

@export_group("Fertigkeit")
## Die Fähigkeit, mit der Lauf und Boss-Kampf beginnen.
@export var ability_id: DungeonAbility.Id = DungeonAbility.BASE_ABILITY


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Vorerst gibt es nur die Start-Fähigkeit;
## weitere Zauber bringt ein eigenes PRD.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if String(id).is_empty():
		problems.append("id fehlt.")
	if display_name.strip_edges().is_empty():
		problems.append("display_name fehlt.")
	if description.strip_edges().is_empty():
		problems.append("description fehlt.")
	if ability_id != DungeonAbility.BASE_ABILITY:
		problems.append("ability_id muss vorerst die Start-Fähigkeit sein.")
	return problems
