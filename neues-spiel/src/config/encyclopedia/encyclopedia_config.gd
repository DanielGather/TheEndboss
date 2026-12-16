class_name EncyclopediaConfig
extends Resource
## Die Enzyklopädie: ihre Kapitel, Texte und Maße. Die Inhalte kommen aus denselben Bausteinen wie
## das Regeln-Fenster (`InfoSection`), nie von hier.

@export_group("Kapitel")
## Die Kapitel von oben nach unten. Jede Seite steht in genau einem; die der
## Bosse zählen für sich (die Stufen gibt es bei Dungeons und Bossen).
@export var chapters: Array[EncyclopediaChapterDef] = []

@export_group("Texte")
## Die Texte der Seiten, die es nur hier gibt.
@export var info: EncyclopediaInfoConfig
## Überschrift der linken Leiste.
@export var heading: String = "Enzyklopädie"
## Text, solange kein Spiel geladen ist.
@export var not_loaded_text: String = "Der Spielstand ist noch nicht geladen."
## Steht statt des Namens, solange ein Inhalt gesperrt ist (kein Spoiler).
@export var hidden_text: String = "???"
## Tooltip eines gesperrten Inhalts.
@export var hidden_tooltip: String = "Noch nicht entdeckt"
## Die gezeigte Dungeon-Stufe; Platzhalter `{tier}` (bei Bossen stehen die Bedingungen da).
@export var tier_format: String = "Stufe {tier}"
## Hinweis im leeren Suchfeld.
@export var search_placeholder: String = "Suchen …"
## Lupe rechts im leeren Suchfeld (wie im Passivbaum, PRD GUI-Untermenüs P16); mit Text steht dort
## das Kreuz zum Leeren.
@export var search_icon: Texture2D
## Überschrift der Trefferliste; Platzhalter `{count}`.
@export var search_title_format: String = "Suche: {count} Treffer"
## Überschrift ohne Treffer.
@export var search_empty_text: String = "Nichts gefunden"
## Wo ein Treffer steht; Platzhalter `{path}` und `{heading}`.
@export var search_hit_format: String = "{path}: {heading}"
## Trennzeichen zwischen Kapitel, Dungeon oder Boss und Seite.
@export var search_path_separator: String = " › "
## Ab so vielen Zeichen wird gesucht (mindestens 1).
@export var search_min_characters: int = 2
## Höchstens so viele Treffer (mindestens 1).
@export var search_max_hits: int = 40
## Zeichen des Knopfs zur Stufe darunter.
@export var tier_down_text: String = "◀"
## Zeichen des Knopfs zur Stufe darüber.
@export var tier_up_text: String = "▶"

@export_group("Maße")
## Breite der linken Leiste in Pixeln (größer als 0).
@export var chapter_list_width_px: float = 280.0
## Spalten der Abschnitte (mindestens 1).
@export var column_count: int = 2
## Seitenlänge der Stufenknöpfe in Pixeln (mindestens 44).
@export var tier_button_size_px: float = 44.0


## Das Kapitel, in dem diese Seite steht, oder `null`.
func find_chapter(category: InfoSection.Category) -> EncyclopediaChapterDef:
	for chapter in chapters:
		if chapter.categories.has(category):
			return chapter
	return null


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if chapters.is_empty():
		problems.append("chapters ist leer.")
	var seen_pages: Dictionary[Vector2i, bool] = {}
	for chapter_index in chapters.size():
		for problem in chapters[chapter_index].validate():
			problems.append("chapters[%d]: %s" % [chapter_index, problem])
		for category in chapters[chapter_index].categories:
			var is_boss := chapters[chapter_index].subject == EncyclopediaChapterDef.Subject.BOSS
			var page := Vector2i(category, int(is_boss))
			if seen_pages.has(page):
				problems.append(
					(
						"chapters[%d]: Seite %s steht in mehreren Kapiteln."
						% [chapter_index, InfoSection.Category.keys()[category]]
					)
				)
			seen_pages[page] = true
	if search_icon == null:
		problems.append("search_icon fehlt.")
	if info == null:
		problems.append("info fehlt.")
	else:
		for problem in info.validate():
			problems.append("info: %s" % problem)
	var templates: Dictionary[String, PackedStringArray] = {
		"heading": PackedStringArray(),
		"not_loaded_text": PackedStringArray(),
		"hidden_text": PackedStringArray(),
		"hidden_tooltip": PackedStringArray(),
		"tier_format": PackedStringArray(["tier"]),
		"search_placeholder": PackedStringArray(),
		"search_title_format": PackedStringArray(["count"]),
		"search_empty_text": PackedStringArray(),
		"search_hit_format": PackedStringArray(["path", "heading"]),
		"search_path_separator": PackedStringArray(),
		"tier_down_text": PackedStringArray(),
		"tier_up_text": PackedStringArray(),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, get(property_name), templates[property_name]
			)
		)
	problems.append_array(
		ConfigChecks.find_positive_problems("chapter_list_width_px", chapter_list_width_px)
	)
	for count_name: String in ["column_count", "search_min_characters", "search_max_hits"]:
		problems.append_array(ConfigChecks.find_positive_problems(count_name, get(count_name)))
	if tier_button_size_px < 44.0:
		problems.append("tier_button_size_px muss mindestens 44 sein.")
	return problems
