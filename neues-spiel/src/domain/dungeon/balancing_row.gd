class_name BalancingRow
extends RefCounted
## Eine Zeile der Balancing-Vorschau (PRD_Dungeon_Skalierung 14.5): die Werte einer Stufe für den
## gewählten Gegner und den gewählten Charakter. Die Zeile kennt auch ihre Texte (`to_cells`),
## damit Tabelle und CSV dieselben Zahlen zeigen. Nach `BalancingPreview.build_rows` nie verändert.

## Die Stufe.
var tier: int
## Leben des Gegners zur gewählten Minute (ohne Elite).
var hp: float
## Schaden eines Treffers des Gegners (ohne Elite).
var damage: float
## Tempo in Einheiten pro Sekunde.
var move_speed: float
## Leben als Elite.
var elite_hp: float
## Credits pro Sekunde zu den Minuten `BalancingUiConfig.credit_minutes`.
var credits_per_second: Array[float] = []
## Elite-Chance (0 bis 1) zu den Minuten `BalancingUiConfig.elite_chance_minutes`.
var elite_chances: Array[float] = []
## Empfohlene Stärke der Stufe.
var recommended_power: float
## Treffer des Charakters bis zum Kill des Gegners.
var hits_to_kill: float
## Treffer des Gegners bis zum Tod der Figur.
var hits_to_death: float
## Bewertung des Charakters für diese Stufe.
var rating: RecommendedPower.Rating
## Woher Leben, Schaden und Tempo kommen (Tooltip der Zelle): Stufen- und Zeitfaktor mit der Ebene.
var hp_tooltip: String
var damage_tooltip: String
var speed_tooltip: String


## Die Überschriften der Spalten in der Reihenfolge von `to_cells`.
static func get_headers(ui: BalancingUiConfig) -> Array[String]:
	var headers: Array[String] = [
		ui.column_tier, ui.column_hp, ui.column_damage, ui.column_speed, ui.column_elite_hp
	]
	for minute in ui.credit_minutes:
		headers.append(ui.column_credits_format.format({"minute": ui.format_number(minute)}))
	for minute in ui.elite_chance_minutes:
		headers.append(ui.column_elite_chance_format.format({"minute": ui.format_number(minute)}))
	(
		headers
		. append_array(
			[
				ui.column_recommended,
				ui.column_hits_to_kill,
				ui.column_hits_to_death,
				ui.column_rating,
			]
		)
	)
	return headers


## Die Texte der Zellen in der Reihenfolge von `get_headers`.
func to_cells(ui: BalancingUiConfig, dungeon_ui: DungeonUiConfig) -> Array[String]:
	var cells: Array[String] = [
		str(tier),
		ui.format_number(hp),
		ui.format_number(damage),
		ui.format_number(move_speed),
		ui.format_number(elite_hp),
	]
	for credits in credits_per_second:
		cells.append(ui.format_number(credits))
	for chance in elite_chances:
		cells.append(ui.format_number(chance * 100.0))
	(
		cells
		. append_array(
			[
				ui.format_number(recommended_power),
				ui.format_number(hits_to_kill),
				ui.format_number(hits_to_death),
				dungeon_ui.get_rating_text(rating),
			]
		)
	)
	return cells
