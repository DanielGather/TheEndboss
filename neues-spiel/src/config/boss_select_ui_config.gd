class_name BossSelectUiConfig
extends Resource
## Die Texte der Boss-Auswahl (neu, ohne Vorbild in TheIdle, dort öffnet der Boss-Knopf den einen
## Kampf sofort). Die Namen der Bosse stehen bei den Bossen (`BossEncounterConfig.display_name`),
## nicht hier.

@export_group("Rahmen")
## Überschrift des Fensters.
@export var title: String = "Boss-Auswahl"
## Einleitung unter der Überschrift.
@export var intro: String = "Wähle einen Boss, gegen den du kämpfen willst."
## Hinweis, solange der Spielstand nicht geladen ist.
@export var not_loaded_text: String = "Der Spielstand ist noch nicht geladen."

@export_group("Boss")
## Zeile mit den bisherigen Kämpfen; zwei `%d` in dieser Reihenfolge: Versuche, Siege.
@export var record_format: String = "Versuche: %d  ·  Siege: %d"
## Bestzeit eines Bosses, hinter die Zeile mit den Kämpfen gehängt; ein `%s`: die Zeit als "m:ss".
@export var best_time_format: String = "Bestzeit: %s"
## Beschriftung des Knopfes, der den Kampf beginnt.
@export var fight_button: String = "Kampf beginnen"

@export_group("Kacheln")
## Dritte Zeile der Kachel vor dem ersten Sieg.
@export var tile_locked_text: String = "Bedingungen gesperrt"
## Bester Sieg ohne Bedingung.
@export var tile_best_plain_text: String = "Bester Sieg: ohne Bedingung"
## Bester Sieg mit genau einer Bedingung.
@export var tile_best_one_text: String = "Bester Sieg: 1 Bedingung"
## Bester Sieg mit mehreren Bedingungen; Platzhalter `{count}`.
@export var tile_best_format: String = "Bester Sieg: {count} Bedingungen"
## Bester Sieg mit so vielen Bedingungen, wie der Fortschritt zählt, oder mehr; Platzhalter
## `{count}`.
@export var tile_best_most_format: String = "Bester Sieg: {count}+ Bedingungen"
## Mindestbreite einer Kachel in Pixeln der Basisauflösung (1920 x 1080), vor der UI-Größe.
@export var tile_min_width_px: int = 300
## Höhe des Bildbereichs einer Kachel in Pixeln der Basisauflösung (100er-Bilder passen ab 200
## doppelt hinein).
@export var portrait_height_px: int = 220
## Deckkraft des Scheins in der Akzentfarbe hinter dem Bild (0 bis 1).
@export var portrait_glow_alpha: float = 0.35
## So viele Zeilen hält die Bilanz einer Kachel frei (mindestens 1): Eine Bilanz mit Bestzeit
## bricht um, und alle Kacheln bleiben trotzdem gleich hoch (PRD GUI-Untermenüs P15).
@export var tile_record_lines: int = 2

@export_group("Detailfenster")
## Titel des Reiters mit den Regeln des Kampfes (Angriffe, Phasen, Adds).
@export var abilities_tab_title: String = "Fähigkeiten"
## Steht statt der noch nie gefundenen Beute da (wie in der Enzyklopädie).
@export var hidden_text: String = "???"
## Breite der linken Spalte (Bild, Bedingungen, Kampf) in Pixeln der Basisauflösung.
@export var detail_left_width_px: int = 480
## Seitenlänge des quadratischen Bilds im Kopf des Detailfensters in Pixeln der Basisauflösung
## (neben der Bilanz, wie im Dungeon-Detail); klein genug, dass "Kampf beginnen" und die
## Bedingungen auch bei 130 % UI-Größe Platz haben.
@export var detail_portrait_size_px: int = 128
## Vergrößerung des Bildes gegenüber der Kachel (mal `BossEntry.portrait_scale`); ganzzahlig bleibt
## es scharf. Mindestens 1.
@export var detail_portrait_zoom: float = 1.0
## In so vielen Spalten stehen die Abschnitte eines Reiters (1 bis 4).
@export var detail_info_columns: int = 2

@export_group("Bedingungen")
## Überschrift über den Bedingungen im Detailfenster.
@export var conditions_label: String = "Bedingungen"
## Steht unter den Bedingungen, solange keine gezeigt wird (Maus oder Fokus).
@export var conditions_hint: String = "Jede macht den Kampf schwerer und die Beute besser."
## Steht stattdessen da, solange der Boss noch nicht besiegt ist.
@export var conditions_locked_text: String = "Besiege den Boss einmal, dann sind alle frei."
## Eine Bedingung zum Anhaken; Platzhalter `{icon}`, `{name}` und `{percent}` (Beute-Bonus).
@export var condition_format: String = "{icon} {name}  +{percent} %"
## Die Wirkung der gezeigten Bedingung; Platzhalter `{name}` und `{description}`.
@export var condition_detail_format: String = "{name}: {description}"
## Mindesthöhe einer Bedingung in Pixeln der Basisauflösung (mindestens 1). Beispiel: 44.
@export var condition_min_height_px: int = 44
## In so vielen Spalten stehen die Bedingungen (mindestens 1).
@export var condition_columns: int = 2
## So viele Zeilen hält der Text unter den Bedingungen frei (mindestens 1), damit beim Wechsel
## nichts springt.
@export var condition_hint_lines: int = 2
## Belohnung ohne Zusatz.
@export var reward_none_text: String = "Belohnung: wie gewohnt"
## Belohnung mit Zusatz; Platzhalter `{reward}` (die Teile unten, mit Komma).
@export var reward_format: String = "Belohnung: {reward}"
## Beute-Bonus der Bedingungen; Platzhalter `{percent}`.
@export var reward_bonus_format: String = "+{percent} % Beute"
## Genau eine Karte mehr.
@export var reward_one_card_text: String = "+1 Karte zur Auswahl"
## Mehrere Karten mehr; Platzhalter `{count}`.
@export var reward_cards_format: String = "+{count} Karten zur Auswahl"
## Bessere Qualität; Platzhalter `{quality}` (Name der Stufe, z. B. "Gut").
@export var reward_quality_format: String = "Beute in Qualität {quality}"
## Was die Bedingungen erhöhen; Platzhalter `{hp}`, `{damage}`, `{speed}`.
@export var scaling_format: String = "Leben ×{hp}  ·  Schaden ×{damage}  ·  Tempo ×{speed}"
## Stärke und Ziel; Platzhalter `{power}` und `{target}`.
@export var power_format: String = "Deine Stärke: {power}  ·  Ziel: {target}"
## Wörter und Farben der Bewertung: dieselben wie im Dungeon.
@export var rating_ui: DungeonUiConfig


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text ist gesetzt, und die Vorlage hat
## die Platzhalter, die der Code einsetzt.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var plain_texts: Dictionary[String, String] = {
		"title": title,
		"intro": intro,
		"not_loaded_text": not_loaded_text,
		"fight_button": fight_button,
		"hidden_text": hidden_text,
		"tile_locked_text": tile_locked_text,
		"tile_best_plain_text": tile_best_plain_text,
		"tile_best_one_text": tile_best_one_text,
	}
	for text_name in plain_texts:
		if plain_texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	if record_format.count("%d") != 2:
		problems.append('record_format braucht zwei Platzhalter "%d" (Versuche, Siege).')
	if best_time_format.count("%s") != 1:
		problems.append('best_time_format braucht einen Platzhalter "%s" (die Zeit).')
	problems.append_array(_find_condition_problems())
	problems.append_array(_find_tile_problems())
	problems.append_array(_find_detail_problems())
	return problems


func _find_detail_problems() -> Array[String]:
	var problems: Array[String] = []
	if abilities_tab_title.strip_edges().is_empty():
		problems.append("abilities_tab_title darf nicht leer sein.")
	if detail_left_width_px <= 0:
		problems.append(
			"detail_left_width_px muss größer als 0 sein (ist %d)." % detail_left_width_px
		)
	if detail_portrait_size_px <= 0:
		problems.append(
			"detail_portrait_size_px muss größer als 0 sein (ist %d)." % detail_portrait_size_px
		)
	problems.append_array(
		ConfigChecks.find_range_problems("detail_info_columns", detail_info_columns, 1.0, 4.0)
	)
	if detail_portrait_zoom < 1.0:
		problems.append(
			"detail_portrait_zoom muss mindestens 1 sein (ist %s)." % detail_portrait_zoom
		)
	return problems


func _find_tile_problems() -> Array[String]:
	var problems: Array[String] = []
	for format_name: String in ["tile_best_format", "tile_best_most_format"]:
		problems.append_array(
			ConfigChecks.find_template_problems(
				format_name, str(get(format_name)), PackedStringArray(["count"])
			)
		)
	if tile_min_width_px <= 0:
		problems.append("tile_min_width_px muss größer als 0 sein (ist %d)." % tile_min_width_px)
	if tile_record_lines < 1:
		problems.append("tile_record_lines muss mindestens 1 sein (ist %d)." % tile_record_lines)
	if portrait_height_px <= 0:
		problems.append("portrait_height_px muss größer als 0 sein (ist %d)." % portrait_height_px)
	problems.append_array(
		ConfigChecks.find_range_problems("portrait_glow_alpha", portrait_glow_alpha, 0.0, 1.0)
	)
	return problems


func _find_condition_problems() -> Array[String]:
	var problems: Array[String] = []
	for size_name: String in [
		"condition_min_height_px", "condition_columns", "condition_hint_lines"
	]:
		var size: int = get(size_name)
		if size < 1:
			problems.append("%s muss mindestens 1 sein (ist %d)." % [size_name, size])
	if rating_ui == null:
		problems.append("rating_ui fehlt.")
	var templates: Dictionary[String, PackedStringArray] = {
		"conditions_label": PackedStringArray(),
		"conditions_hint": PackedStringArray(),
		"conditions_locked_text": PackedStringArray(),
		"condition_format": PackedStringArray(["icon", "name", "percent"]),
		"condition_detail_format": PackedStringArray(["name", "description"]),
		"reward_bonus_format": PackedStringArray(["percent"]),
		"reward_none_text": PackedStringArray(),
		"reward_format": PackedStringArray(["reward"]),
		"reward_one_card_text": PackedStringArray(),
		"reward_cards_format": PackedStringArray(["count"]),
		"reward_quality_format": PackedStringArray(["quality"]),
		"power_format": PackedStringArray(["power", "target"]),
		"scaling_format": PackedStringArray(["hp", "damage", "speed"]),
	}
	for text_name in templates:
		var text: String = get(text_name)
		if text.strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
		for placeholder in templates[text_name]:
			if not text.contains("{%s}" % placeholder):
				problems.append("%s braucht den Platzhalter {%s}." % [text_name, placeholder])
	return problems
