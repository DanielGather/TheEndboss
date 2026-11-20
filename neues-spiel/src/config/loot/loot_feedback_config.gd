class_name LootFeedbackConfig
extends Resource
## Rückmeldungen zur Beute (PRD_Beute_Fortschrittskette 6 und 10): der Einmal-Hinweis beim ersten
## Eisenerz im Spielstand und was als selten gilt und wie es sich zeigt. Die Klänge stehen als
## Ereignisse in `audio_config.tres` (`RARE_DROP`, `CHEST_*`, `GOBLIN_*`), nicht hier.

@export_group("Erstes Eisenerz")
## Bei diesem Item erscheint einmal im Spielstand der Hinweis im Ergebnisfenster (Item-ID).
@export var first_iron_item_id: String = "raw_ore_iron"
## Der Hinweis beim ersten Fund, im Ergebnisfenster des Dungeon-Laufs oder Boss-Kampfs.
@export_multiline var first_iron_hint_text: String = (
	"Eisenerz gefunden! Schmelze es ab Schmelze-Level 10" + " zu Eisenbarren."
)

@export_group("Seltene Beute")
## Unabhängige Einträge einer Beute-Tabelle unter dieser Chance (0 bis 1) gelten als selten, dazu
## alle mit Pech-Ausgleich. Seltenes blitzt beim Fallen mit Klang auf, blitzt beim Öffnen einer
## Truhe und steht im Ergebnis oben. Die Drops der Gegner sind nie selten.
@export_range(0.0, 1.0, 0.01) var rare_threshold: float = 0.10
## Farbe seltener Beute (Text über dem Drop, Zeilen in Truhe und Beuteliste).
@export var rare_color: Color = Color(1.0, 0.72, 0.3)
## Text über einem seltenen Drop im Feld; Platzhalter `{item}` (Name des Items).
@export var rare_drop_format: String = "{item}!"
## So lange blitzt eine seltene Zeile beim Öffnen einer Truhe (Sekunden).
@export var rare_flash_s: float = 0.6


## Prüft sich selbst (Regel 8). Ob es das Item gibt, prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if first_iron_item_id.is_empty():
		problems.append("first_iron_item_id fehlt.")
	if first_iron_hint_text.strip_edges().is_empty():
		problems.append("first_iron_hint_text fehlt.")
	problems.append_array(
		ConfigChecks.find_range_problems("rare_threshold", rare_threshold, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"rare_drop_format", rare_drop_format, PackedStringArray(["item"])
		)
	)
	problems.append_array(ConfigChecks.find_non_negative_problems("rare_flash_s", rare_flash_s))
	return problems
