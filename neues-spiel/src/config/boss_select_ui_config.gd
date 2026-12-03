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
## Stufe auf der Kachel: die höchste freie und wie viele es gibt; Platzhalter `{tier}` und
## `{count}`.
@export var tile_tier_format: String = "Stufe {tier} / {count}"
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

@export_group("Ohne Stufen")
## Steht bei einem Boss ohne Stufen (Archivar) statt der Stufe: auf der Kachel als dritte Zeile, im
## Detailfenster in der Gruppe Stufe (PRD GUI-Untermenüs P15).
@export var no_tiers_text: String = "Ohne Stufen"
## Wort der neutralen Plakette, die ein Boss ohne Stufen auf der Kachel statt der Bewertung trägt.
@export var no_tiers_badge_text: String = "Sonderkampf"
## Farbe dieser Plakette (Punkt und Text): neutral, keine Farbe der Bewertung; Kontrast zur Kachel
## mindestens 4,5 : 1.
@export var no_tiers_badge_color: Color = Color8(0xd2, 0xd6, 0xde)
## Erklärung unter "Ohne Stufen" im Detailfenster.
@export var no_tiers_hint: String = "Immer gleich schwer: ohne Stufenwahl, Affixe und Bewertung."

@export_group("Detailfenster")
## Titel des Reiters mit den Regeln des Kampfes (Angriffe, Phasen, Adds).
@export var abilities_tab_title: String = "Fähigkeiten"
## Steht statt der noch nie gefundenen Beute da (wie in der Enzyklopädie).
@export var hidden_text: String = "???"
## Breite der linken Spalte (Bild, Stufen, Kampf) in Pixeln der Basisauflösung.
@export var detail_left_width_px: int = 480
## Seitenlänge des quadratischen Bilds im Kopf des Detailfensters in Pixeln der Basisauflösung
## (neben der Bilanz, wie im Dungeon-Detail); klein genug, dass "Kampf beginnen" und die Stufe auch
## bei 130 % UI-Größe Platz haben.
@export var detail_portrait_size_px: int = 128
## Vergrößerung des Bildes gegenüber der Kachel (mal `BossEntry.portrait_scale`); ganzzahlig bleibt
## es scharf. Mindestens 1.
@export var detail_portrait_zoom: float = 1.0
## In so vielen Spalten stehen die Abschnitte eines Reiters (1 bis 4).
@export var detail_info_columns: int = 2
## Farbe der Plaketten der Affixe (Punkt und Text): Affixe machen den Kampf schwerer.
@export var affix_chip_color: Color = Color8(0xe8, 0xa2, 0x3a)

@export_group("Stufen")
## Überschrift über den Stufenknöpfen im Detailfenster.
@export var tier_label: String = "Stufe"
## Breite und Höhe eines Stufenknopfs in Pixeln (mindestens 1). Beispiel: 40.
@export var tier_button_min_size_px: int = 40
## Tooltip einer gesperrten Stufe; Platzhalter `{tier}` und `{previous}` (die Stufe davor).
@export var tier_locked_tooltip_format: String = "Sieg auf Stufe {previous} öffnet Stufe {tier}."
## Zeile ohne Affix (Stufe 1).
@export var no_affix_text: String = "Keine Affixe: der Kampf wie gewohnt"
## Ein Affix in der Zeile; Platzhalter `{icon}` und `{name}`.
@export var affix_format: String = "{icon} {name}"
## Eine Zeile im Tooltip der Affixe; Platzhalter `{name}` und `{description}`.
@export var affix_tooltip_format: String = "{name}: {description}"
## Belohnung ohne Zusatz.
@export var reward_none_text: String = "Belohnung: wie gewohnt"
## Belohnung mit Zusatz; Platzhalter `{reward}` (die Teile unten, mit Komma).
@export var reward_format: String = "Belohnung: {reward}"
## Genau eine Karte mehr.
@export var reward_one_card_text: String = "+1 Karte zur Auswahl"
## Mehrere Karten mehr; Platzhalter `{count}`.
@export var reward_cards_format: String = "+{count} Karten zur Auswahl"
## Bessere Qualität; Platzhalter `{quality}` (Name der Stufe, z. B. "Gut").
@export var reward_quality_format: String = "Beute in Qualität {quality}"
## Was die Stufe erhöht, mit den Affixen eingerechnet; Platzhalter `{hp}`, `{damage}`, `{speed}`.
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
		"no_tiers_text": no_tiers_text,
		"no_tiers_badge_text": no_tiers_badge_text,
		"no_tiers_hint": no_tiers_hint,
	}
	for text_name in plain_texts:
		if plain_texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	if record_format.count("%d") != 2:
		problems.append('record_format braucht zwei Platzhalter "%d" (Versuche, Siege).')
	if best_time_format.count("%s") != 1:
		problems.append('best_time_format braucht einen Platzhalter "%s" (die Zeit).')
	problems.append_array(_find_tier_problems())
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
	problems.append_array(
		ConfigChecks.find_template_problems(
			"tile_tier_format", tile_tier_format, PackedStringArray(["tier", "count"])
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


func _find_tier_problems() -> Array[String]:
	var problems: Array[String] = []
	if tier_button_min_size_px < 1:
		problems.append(
			"tier_button_min_size_px muss mindestens 1 sein (ist %d)." % tier_button_min_size_px
		)
	if rating_ui == null:
		problems.append("rating_ui fehlt.")
	var templates: Dictionary[String, PackedStringArray] = {
		"tier_label": PackedStringArray(),
		"tier_locked_tooltip_format": PackedStringArray(["tier", "previous"]),
		"no_affix_text": PackedStringArray(),
		"affix_format": PackedStringArray(["icon", "name"]),
		"affix_tooltip_format": PackedStringArray(["name", "description"]),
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
