class_name UniqueConfig
extends Resource
## Wie Unikate aussehen und was sie sagen (PRD Boss-Ressourcen und Unikate 5.1): die Farbe der
## Seltenheit, der Schein im Raster, die Zeilen im Infokasten, die Warnung vor einem Lauf und die
## Rückfragen beim Verkaufen und Einschmelzen. Was ein einzelnes Unikat tut, steht in seiner
## `UniqueItemDef`. Hängt an der `GearAffixConfig`.

@export_group("Seltenheit")
## Name der Seltenheit, oben im Infokasten und in den Rückfragen.
@export var rarity_name: String = "Unikat"
## Farbe der Seltenheit: Rand im Raster, Name und Zeile „Unikat“ im Infokasten. Orange, weil Grau,
## Grün, Blau, Violett und Gold die Qualitäten tragen, Rosa die Tiers und Rot Gefahr heißt.
@export var rarity_color: Color = Color(1.0, 0.53, 0.2)

@export_group("Schein im Raster")
## Deckkraft des wandernden Glanzes über dem Stück (0 bis 1).
@export_range(0.0, 1.0, 0.01) var shine_alpha: float = 0.32
## So lange braucht der Glanz einmal über das Stück, in Sekunden (über 0).
@export var shine_period_s: float = 3.2
## Breite des Glanz-Streifens als Anteil der Diagonale (0 bis 1).
@export_range(0.0, 1.0, 0.01) var shine_width: float = 0.16
## Deckkraft des ruhigen Scheins am Rand des Stücks (0 bis 1); pulsiert leicht.
@export_range(0.0, 1.0, 0.01) var edge_glow_alpha: float = 0.35

@export_group("Texte")
## Name im Infokasten mit Qualität, z. B. „Splitterhandschuhe (Gut)“; Platzhalter `{item}` und
## `{quality}`. Ohne Qualität steht nur der Name.
@export var name_with_quality_format: String = "{item} ({quality})"
## Die Zeile des Effekts im Infokasten; Platzhalter `{effect}`.
@export var effect_line_format: String = "Effekt: {effect}"
## Die Zeile des Preises (rot); Platzhalter `{drawback}`.
@export var drawback_line_format: String = "Preis: {drawback}"
## Die Warnung vor einem Lauf oder Boss-Kampf, solange das Unikat im aktiven Raster liegt;
## Platzhalter `{warning}` (`UniqueItemDef.run_warning_text`), z. B. „Unikat: Du brennst“.
@export var run_warning_format: String = "Unikat: {warning}"
## Zusatz in der Rückfrage beim Verkaufen und Einschmelzen; Platzhalter `{rarity}`.
@export var loss_warning_format: String = (
	"Achtung, {rarity}: Ein solches Stück fällt nur selten "
	+ "und nur auf der höchsten Boss-Stufe."
)
## Zusatz im Infokasten einer Rune, deren Krit-Regel ein getragenes Unikat aussticht (PRD 5.2);
## Platzhalter `{tags}` (z. B. „Projektil“) und `{name}`.
@export var rune_crit_blocked_format: String = (
	"Wirkt nicht bei Zaubern mit dem Tag „{tags}“, " + "solange du {name} trägst."
)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if rarity_name.strip_edges().is_empty():
		problems.append("rarity_name fehlt.")
	problems.append_array(ConfigChecks.find_positive_problems("shine_period_s", shine_period_s))
	var placeholders: Dictionary[String, Array] = {
		"name_with_quality_format": ["{item}", "{quality}"],
		"effect_line_format": ["{effect}"],
		"drawback_line_format": ["{drawback}"],
		"run_warning_format": ["{warning}"],
		"loss_warning_format": ["{rarity}"],
		"rune_crit_blocked_format": ["{tags}", "{name}"],
	}
	for field_name in placeholders:
		for placeholder: String in placeholders[field_name]:
			if not (get(field_name) as String).contains(placeholder):
				problems.append("%s braucht %s." % [field_name, placeholder])
	return problems
