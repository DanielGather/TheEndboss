class_name SaleUiConfig
extends Resource
## Die Texte von Gold und Verkaufen (PRD Gold 4): Goldstand, Verkaufen im Massen-Fenster und im
## Verbessern-Fenster, Zeile im Infokasten. Was ein Stück wert ist, steht in der `GoldConfig`.

@export_group("Gold")
## Ein Goldbetrag; Platzhalter `{gold}`.
@export var gold_format: String = "{gold} Gold"
## Symbol vor dem Goldstand (Lucide, weiß).
@export var coins_icon: Texture2D
## Farbe von Symbol und Goldstand (mindestens 4,5 : 1 zum Hintergrund).
@export var gold_color: Color = Color("f2b84b")
## Kantenlänge des Symbols in Pixeln der Basisauflösung.
@export var icon_size_px: int = 20
## Zeile im Infokasten eines Stücks; Platzhalter `{gold}` (Betrag mit Einheit).
@export var tooltip_format: String = "Verkaufswert: {gold}"

@export_group("Einzeln")
## Knopf im Verbessern-Fenster; Platzhalter `{gold}`.
@export var sell_button_format: String = "Verkaufen ({gold})"
## Erste Zeile der Rückfrage; Platzhalter `{name}` und `{gold}`.
@export var confirm_format: String = "{name} für {gold} verkaufen? Das ist endgültig."
## Vergleich in der Rückfrage; Platzhalter `{yield}` (der Ertrag des Einschmelzens).
@export var compare_format: String = "Einschmelzen brächte: {yield}"
## Knopf der Rückfrage, der verkauft.
@export var confirm_button: String = "Ja, verkaufen"
## Knopf der Rückfrage, der das Stück behält.
@export var cancel_button: String = "Abbrechen"
## Meldung nach dem Verkauf; Platzhalter `{gold}`.
@export var done_format: String = "Verkauft: +{gold}"

@export_group("Massen-Verkauf")
## Knopf, der nachfragt; Platzhalter `{gold}`.
@export var bulk_button_format: String = "Verkaufen ({gold})"
## Vorschau ohne Einschmelzen (Shop); Platzhalter `{count}` und `{gold}`.
@export var bulk_preview_format: String = "{count} Stück(e) aus Lager und Taschen bringen {gold}."
## Vorschau, wenn kein Stück passt (Shop).
@export var bulk_nothing: String = "Nichts zum Verkaufen."
## Rückfrage; Platzhalter `{count}` und `{gold}`.
@export var bulk_confirm_format: String = "{count} Stück für {gold} verkaufen? Das ist endgültig."


## Ein Betrag mit Einheit ("1.234 Gold").
func format_gold(gold_amount: int) -> String:
	return gold_format.format({"gold": GermanNumberFormat.format_whole_number(gold_amount)})


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"gold_format": ["gold"],
		"tooltip_format": ["gold"],
		"sell_button_format": ["gold"],
		"confirm_format": ["name", "gold"],
		"compare_format": ["yield"],
		"confirm_button": [],
		"cancel_button": [],
		"done_format": ["gold"],
		"bulk_button_format": ["gold"],
		"bulk_preview_format": ["count", "gold"],
		"bulk_nothing": [],
		"bulk_confirm_format": ["count", "gold"],
	}
	for template_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				template_name, str(get(template_name)), templates[template_name]
			)
		)
	if coins_icon == null:
		problems.append("coins_icon fehlt.")
	if icon_size_px <= 0:
		problems.append("icon_size_px muss größer als 0 sein (ist %d)." % icon_size_px)
	return problems
