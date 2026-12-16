class_name UniqueConfig
extends Resource
## Wie Unikate aussehen und was sie sagen (PRD Boss-Ressourcen und Unikate 5.1): die Farbe der
## Seltenheit, der Schein im Raster, die Zeilen im Infokasten, die Warnung vor einem Lauf und die
## Rückfragen beim Verkaufen und Einschmelzen, der Moment des Fundes nach einem Boss-Sieg und die
## Zeilen auf der Beute-Seite im „i“ der Boss-Auswahl (PRD 5.5). Was ein einzelnes Unikat tut, steht
## in seiner `UniqueItemDef`. Hängt an der `GearAffixConfig`.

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
## Farbe der Preis-Zeile auf den Info-Seiten (Beute-Seite des Bosses, Seite „Unikate“): dasselbe Rot
## wie `DangerLabel` im Theme, das der Infokasten für den Preis nimmt (etwa 5 : 1 zum Hintergrund).
@export var drawback_info_color: Color = Color(0.94, 0.38, 0.43)
## Die Warnung vor einem Lauf oder Boss-Kampf, solange das Unikat im aktiven Raster liegt;
## Platzhalter `{warning}` (`UniqueItemDef.run_warning_text`), z. B. „Unikat: Du brennst“.
@export var run_warning_format: String = "Unikat: {warning}"
## Zusatz in der Rückfrage beim Verkaufen und Einschmelzen; Platzhalter `{rarity}`.
@export var loss_warning_format: String = (
	"Achtung, {rarity}: Ein solches Stück fällt nur selten "
	+ "und nur bei einem Boss mit mehreren Bedingungen."
)
## Zusatz im Infokasten einer Rune, deren Krit-Regel ein getragenes Unikat aussticht (PRD 5.2);
## Platzhalter `{tags}` (z. B. „Projektil“) und `{name}`.
@export var rune_crit_blocked_format: String = (
	"Wirkt nicht bei Zaubern mit dem Tag „{tags}“, " + "solange du {name} trägst."
)

@export_group("Fund nach dem Sieg")
## Überschrift des Fund-Moments im Ergebnis-Bildschirm (in der Farbe der Seltenheit).
@export var find_title: String = "Unikat gefunden!"
## Zusatz, wenn das Lager voll war: Das Stück wartet (`gear.pending`) und kommt beim nächsten Mal
## zuerst ins Lager.
@export var find_waiting_text: String = (
	"Dein Lager ist voll: Das Stück wartet und kommt ins Lager, " + "sobald dort Platz ist."
)
## Größe des Symbols im Fund-Moment, in Pixeln.
@export var find_icon_size_px: int = 72
## So viel größer als das Symbol ist der Lichtschein dahinter (Faktor über 1).
@export var find_glow_scale: float = 3.2
## Deckkraft des Lichtscheins in der Mitte (0 bis 1).
@export_range(0.0, 1.0, 0.01) var find_glow_alpha: float = 0.8
## Deckkraft der Strahlen um das Symbol (0 bis 1).
@export_range(0.0, 1.0, 0.01) var find_ray_alpha: float = 0.45
## So viele Strahlen hat der Lichtschein.
@export var find_ray_count: int = 10
## So schnell drehen sich die Strahlen (Umdrehungen je Minute; 0 = still).
@export var find_ray_turns_per_min: float = 4.0
## So lange klingt das Aufleuchten beim Erscheinen ab, in Sekunden (über 0).
@export var find_flash_s: float = 0.7
## So viele Funken steigen gleichzeitig um das Symbol auf.
@export var find_spark_count: int = 26
## So lange lebt ein Funke, in Sekunden (über 0).
@export var find_spark_lifetime_s: float = 1.6
## Mit „Blitzen verringern“: Schein und Strahlen mit diesem Faktor, kein Aufleuchten (0 bis 1).
@export_range(0.0, 1.0, 0.01) var find_reduced_flash_factor: float = 0.45

@export_group("Beute-Seite des Bosses")
## Überschrift des Abschnitts zum Unikat; Platzhalter `{name}`.
@export var info_heading_format: String = "Unikat: {name}"
## Chance und nötige Bedingungen; Platzhalter `{conditions}` und `{percent}`.
@export var info_chance_format: String = (
	"Fällt nur {conditions}: {percent} % je Sieg, " + "zusätzlich zur Auswahl."
)
## Hinweis, wenn die gezeigten Bedingungen dafür zu wenige sind.
@export var info_other_tier_text: String = "Mit so wenigen Bedingungen fällt es nicht."
## Der Pech-Ausgleich; Platzhalter `{count}` (der garantierte Sieg, z. B. 40).
@export
var info_guarantee_format: String = "Spätestens beim {count}. Sieg ohne Fund fällt es sicher."
## Der Zähler bei genau einem Sieg ohne Fund; Platzhalter `{count}` und
## `{conditions}`.
@export var info_counter_one_format: String = "Bisher {count} Sieg ohne Fund ({conditions})."
## Der Zähler bei 0 oder mehr als einem Sieg ohne Fund; Platzhalter `{count}` und
## `{conditions}`.
@export var info_counter_format: String = "Bisher {count} Siege ohne Fund ({conditions})."


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if rarity_name.strip_edges().is_empty():
		problems.append("rarity_name fehlt.")
	for field: String in [
		"shine_period_s", "find_glow_scale", "find_flash_s", "find_spark_lifetime_s"
	]:
		problems.append_array(ConfigChecks.find_positive_problems(field, get(field) as float))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("find_ray_turns_per_min", find_ray_turns_per_min)
	)
	if find_icon_size_px <= 0:
		problems.append("find_icon_size_px muss größer als 0 sein (ist %d)." % find_icon_size_px)
	for field: String in ["find_ray_count", "find_spark_count"]:
		if (get(field) as int) < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [field, get(field) as int])
	if find_title.strip_edges().is_empty():
		problems.append("find_title fehlt.")
	var placeholders: Dictionary[String, Array] = {
		"name_with_quality_format": ["{item}", "{quality}"],
		"effect_line_format": ["{effect}"],
		"drawback_line_format": ["{drawback}"],
		"run_warning_format": ["{warning}"],
		"loss_warning_format": ["{rarity}"],
		"rune_crit_blocked_format": ["{tags}", "{name}"],
		"info_heading_format": ["{name}"],
		"info_chance_format": ["{conditions}", "{percent}"],
		"info_guarantee_format": ["{count}"],
		"info_counter_one_format": ["{count}", "{conditions}"],
		"info_counter_format": ["{count}", "{conditions}"],
	}
	for field_name in placeholders:
		for placeholder: String in placeholders[field_name]:
			if not (get(field_name) as String).contains(placeholder):
				problems.append("%s braucht %s." % [field_name, placeholder])
	return problems
