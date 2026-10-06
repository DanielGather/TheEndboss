class_name DungeonUiConfig
extends Resource
## Texte und Maße der Oberfläche des Dungeons (`DungeonStartScreen.tsx`, `DungeonHud.tsx`,
## `LevelUpOverlay.tsx` und `DungeonResultScreen.tsx` in TheIdle). Die Referenz schreibt die Texte
## fest in die Komponenten, hier stehen alle an einer Stelle (Regel 8). Die Vorlagen haben benannte
## Platzhalter in geschweiften Klammern (`{hp}`); `validate()` prüft, dass jeder da ist. Die Tasten
## stehen nie im Text: `InputActionText` setzt sie aus der InputMap ein (Regel 3).

@export_group("Start")
## Überschrift des Start-Bildschirms. Referenz: "Dungeon".
@export var start_title: String = "Dungeon"
## Einleitung; Platzhalter `{move}` (die Tasten zum Bewegen) und `{pause}` (die Taste der Pause).
## Gegenüber der Referenz ("WASD zum Bewegen - deine Fähigkeit feuert automatisch auf den jeweils
## nächsten Gegner") nennt sie die Tasten aus der InputMap und die Pause.
@export_multiline var start_intro_format: String = (
	"Überlebe Wellen von Gegnern, die von allen Seiten angreifen. Bewegen: {move}. Dein Feuerball"
	+ " zielt von selbst und feuert automatisch auf den jeweils nächsten Gegner. Sammle EXP-Orbs,"
	+ " um im Lauf aufzusteigen und deine Fähigkeit zu verbessern. Pause: {pause}."
)
## Überschrift über der Fähigkeit, mit der der Lauf beginnt.
@export var start_ability_heading: String = "Deine Fähigkeit"
## Knopf: den Lauf beginnen. Referenz: "Dungeon betreten".
@export var enter_button: String = "Dungeon betreten"
## Knopf: zurück zur Hauptszene (neu; die Referenz zeigt den Start-Bildschirm als Seite).
@export var start_back_button: String = "Zurück"

@export_group("HUD")
## Leben; Platzhalter `{hp}` (aufgerundet) und `{max_hp}` (gerundet). Referenz: "HP: 87 / 100".
@export var hp_format: String = "HP: {hp} / {max_hp}"
## EXP-Leiste; Platzhalter `{level}`, `{xp}` und `{threshold}`. Referenz: "Level 2 · 3 / 15 EXP".
@export var xp_format: String = "Level {level} · {xp} / {threshold} EXP"
## Laufzeit; Platzhalter `{time}` (m:ss). Referenz: "⏱ 1:05" (das Symbol fehlt der Schrift).
@export var time_format: String = "Zeit {time}"
## Welle; Platzhalter `{wave}`. Referenz: "Welle 3".
@export var wave_format: String = "Welle {wave}"
## Kills; Platzhalter `{kills}`. Referenz: "☠ 12" (das Symbol fehlt der Schrift).
@export var kills_format: String = "Kills {kills}"
## Lebende Gegner (neu); Platzhalter `{enemies}`.
@export var enemies_format: String = "Gegner {enemies}"
## Hinweis unten im Lauf; Platzhalter `{pause}` (die Taste der Pause).
@export var run_hint_format: String = "Pause: {pause}"

@export_group("Level-up")
## Überschrift des Overlays. Referenz: "Level Up!".
@export var level_up_title: String = "Level Up!"
## Zeile unter der Überschrift; Platzhalter `{level}` (das erreichte Level).
@export var level_up_prompt_format: String = "Level {level} erreicht. Wähle ein Upgrade:"
## Hinweis zur Bedienung; Platzhalter `{previous}`, `{next}` (Tasten zum Wechseln der Karte) und
## `{accept}` (Taste zum Wählen).
@export var level_up_hint_format := "{previous}/{next}: wechseln · {accept}: wählen · oder klicken"
## Mindestbreite einer Karte in Pixeln der Basisauflösung (1920 x 1080).
@export var level_up_card_min_width_px: int = 380
## Die Stärke jedes Upgrades ("+5 % Schaden"), aus dem Effekt der Option.
@export var strength_texts: UpgradeStrengthTexts

@export_group("Ergebnis")
## Überschrift nach einem Sieg (alle Wellen besiegt). Referenz: "Geschafft!".
@export var victory_title: String = "Geschafft!"
## Überschrift nach dem Tod oder dem Aufgeben. Referenz: "Niederlage".
@export var defeat_title: String = "Niederlage"
## Dauer; Platzhalter `{time}` (m:ss). Referenz: "Dauer überlebt: 1:05".
@export var duration_format: String = "Dauer überlebt: {time}"
## Level; Platzhalter `{level}`. Referenz: "Erreichtes Level: 3".
@export var level_format: String = "Erreichtes Level: {level}"
## Kills; Platzhalter `{kills}`. Referenz: "Kills: 12".
@export var result_kills_format: String = "Kills: {kills}"
## Schaden (neu); Platzhalter `{damage}` (ganze Zahl mit Tausenderpunkt).
@export var damage_format: String = "Schaden: {damage}"
## Überschrift über der Beute. Referenz: "Beute:".
@export var loot_heading: String = "Beute:"
## Eine Zeile der Beute; Platzhalter `{quantity}` und `{name}`. Referenz: "3× Kupfererz".
@export var loot_entry_format: String = "{quantity}× {name}"
## Text, wenn nichts eingesammelt wurde (neu; die Referenz lässt die Zeile weg).
@export var no_loot_text: String = "Keine Beute eingesammelt."
## Kantenlänge des Symbols eines Items der Beute in Pixeln der Basisauflösung.
@export var loot_icon_size_px: int = 48
## Knopf: ein neuer Lauf (neu; die Referenz hat nur "Zurück").
@export var retry_button: String = "Wiederholen"
## Knopf: zurück zur Hauptszene. Referenz: "Zurück".
@export var back_button: String = "Zurück"


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text ist gesetzt, jede Vorlage hat ihre
## Platzhalter, die Maße sind positiv, die Texte der Stärke sind da und gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"start_title": PackedStringArray(),
		"start_intro_format": PackedStringArray(["move", "pause"]),
		"start_ability_heading": PackedStringArray(),
		"enter_button": PackedStringArray(),
		"start_back_button": PackedStringArray(),
		"hp_format": PackedStringArray(["hp", "max_hp"]),
		"xp_format": PackedStringArray(["level", "xp", "threshold"]),
		"time_format": PackedStringArray(["time"]),
		"wave_format": PackedStringArray(["wave"]),
		"kills_format": PackedStringArray(["kills"]),
		"enemies_format": PackedStringArray(["enemies"]),
		"run_hint_format": PackedStringArray(["pause"]),
		"level_up_title": PackedStringArray(),
		"level_up_prompt_format": PackedStringArray(["level"]),
		"level_up_hint_format": PackedStringArray(["previous", "next", "accept"]),
		"victory_title": PackedStringArray(),
		"defeat_title": PackedStringArray(),
		"duration_format": PackedStringArray(["time"]),
		"level_format": PackedStringArray(["level"]),
		"result_kills_format": PackedStringArray(["kills"]),
		"damage_format": PackedStringArray(["damage"]),
		"loot_heading": PackedStringArray(),
		"loot_entry_format": PackedStringArray(["quantity", "name"]),
		"no_loot_text": PackedStringArray(),
		"retry_button": PackedStringArray(),
		"back_button": PackedStringArray(),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), templates[property_name]
			)
		)
	if level_up_card_min_width_px <= 0:
		problems.append(
			(
				"level_up_card_min_width_px muss größer als 0 sein (ist %d)."
				% level_up_card_min_width_px
			)
		)
	if loot_icon_size_px <= 0:
		problems.append("loot_icon_size_px muss größer als 0 sein (ist %d)." % loot_icon_size_px)
	if strength_texts == null:
		problems.append("strength_texts fehlt.")
	else:
		for strength_problem in strength_texts.validate():
			problems.append("strength_texts: %s" % strength_problem)
	return problems
