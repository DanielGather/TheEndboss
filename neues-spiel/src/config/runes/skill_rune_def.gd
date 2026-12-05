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

@export_group("Regeln-Fenster")
## Wie sich der Zauber im Dungeon verhält (eigener Abschnitt im Regeln-Fenster, PRD
## Kettenblitz/Pulsschlag 8). Platzhalter aus den Configs: {cooldown} (s), {damage_percent},
## {range}; Kettenblitz {jumps}, {jump_radius}, {jump_percent}, {repeat_percent}, {aim_width};
## Pulsschlag {radius}, {edge_percent}; Frostlanze {speed}, {pierce}, {chill_factor},
## {shatter_percent}, {shatter_radius}; Glutstrahl {tick} (ms), {heat_step} (s), {heat_percent},
## {heat_max}, {slow_percent}, {beam_length}; Glutgeister {spirits}, {lifetime} (s), {reform} (s),
## {arena_range}, {command_percent}; Runenmine {max_mines}, {arm} (s), {mine_radius},
## {throw_range}, {fuse} (s).
@export_multiline var dungeon_text: String = ""
## Wie sich der Zauber im Boss-Kampf verhält; dieselben Platzhalter.
@export_multiline var boss_text: String = ""

@export_group("Quelle")
## Der Boss, dessen erster Sieg diese Rune sicher schenkt (`boss_id`, PRD Kettenblitz/Pulsschlag
## 5.3); alte Spielstände mit diesem Sieg bekommen sie beim Laden. Leer = keiner (der Feuerball
## liegt jedem Spielstand bei).
@export var first_victory_boss_id: String = ""
## Der Dungeon, dessen erster Abschluss auf `first_clear_dungeon_tier` diese Rune sicher schenkt
## (`DungeonDef.id`, PRD Zauber, Auslöser, Runenwörter 4.7: Glutgeister aus dem Friedhof); alte
## Spielstände mit diesem Abschluss bekommen sie beim Laden. Leer = keiner. Nie zusammen mit
## `first_victory_boss_id`.
@export var first_clear_dungeon_id: String = ""
## Die Stufe, die in `first_clear_dungeon_id` geschafft sein muss (mindestens 1). Beispiel: 5.
@export var first_clear_dungeon_tier: int = 0


## Hat die Rune eine Quelle (Boss-Sieg oder Dungeon-Abschluss)? Ohne Quelle ist sie nie gesperrt
## und nie verdeckt: Der Feuerball liegt jedem Spielstand bei (`StaffConfig.starter_skill_rune_id`),
## die Runenmine liegt von Anfang an beim Händler.
func has_source() -> bool:
	return not first_victory_boss_id.is_empty() or not first_clear_dungeon_id.is_empty()


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Die Fähigkeit muss als Start-Zauber taugen
## (`DungeonAbility.can_be_start_spell`).
func validate() -> Array[String]:
	var problems: Array[String] = []
	if String(id).is_empty():
		problems.append("id fehlt.")
	if display_name.strip_edges().is_empty():
		problems.append("display_name fehlt.")
	if description.strip_edges().is_empty():
		problems.append("description fehlt.")
	if dungeon_text.strip_edges().is_empty() or boss_text.strip_edges().is_empty():
		problems.append("dungeon_text und boss_text dürfen nicht leer sein.")
	if not DungeonAbility.can_be_start_spell(ability_id):
		problems.append("ability_id muss ein Start-Zauber sein.")
	if not first_clear_dungeon_id.is_empty():
		if not first_victory_boss_id.is_empty():
			problems.append("first_clear_dungeon_id und first_victory_boss_id nicht zusammen.")
		if first_clear_dungeon_tier < 1:
			problems.append("first_clear_dungeon_tier muss mindestens 1 sein.")
	return problems
