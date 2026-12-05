class_name FrameTypeDef
extends Resource
## Ein Typ von Rahmen (PRD_Rahmen_Umrandung 3.2): Er verstärkt einen oder zwei Werte der Items in
## der Fläche des Rahmens. Der Juwelier würfelt ihn beim Herstellen nach `weight`.

## Eindeutige ID (z. B. "krit"); steht im Spielstand an jedem Rahmen. Nie nachträglich ändern.
@export var id: String = ""
## Name (z. B. "Krit").
@export var display_name: String = ""
## Die Werte, die der Rahmen verstärkt: einer oder zwei verschiedene.
@export var stats: Array[Stats.StatKey] = []
## Gewicht beim Würfeln (relativ zu den anderen Typen, größer als 0).
@export var weight: float = 10.0
## Farbe der Umrandung und des Griffs von Rahmen dieses Typs (Regel 14); auf dem dunklen Griff mit
## mindestens 4,5 : 1 Kontrast und deutlich anders als die der übrigen Typen.
@export var accent_color: Color = Color("e5b84c")
## Statt eines Prozent-Bonus auf die Werte der Items: So viel gibt jedes belegte Feld der Fläche
## direkt auf die Werte des Typs (0,025 = +2,5 %), mit voller Fläche `complete_bonus` mehr. Für
## Werte, die Items nicht tragen (Wirkungsbereich, Zustandsstärke). 0 = Prozent-Bonus wie üblich.
@export var flat_bonus_per_cell: float = 0.0
## Nimmt am festen Wurf für Rahmen ohne gespeicherten Typ teil (`FrameTypeRoll.resolve`). Neue
## Typen bleiben draußen, damit alte Rahmen ihren Typ behalten; beim Herstellen zählen alle.
@export var in_fixed_roll: bool = true


## Gibt der Typ einen festen Bonus je belegtem Feld statt eines Prozent-Bonus auf die Items?
func is_flat() -> bool:
	return flat_bonus_per_cell > 0.0


## Ist sein fester Bonus eine Zahl (Barriere) statt eines Anteils (Wirkungsbereich)? Dann zeigen
## die Texte "+5" statt "+5 %".
func is_flat_number() -> bool:
	return is_flat() and Stats.get_definition(stats[0]).format != Stats.StatFormat.PERCENT


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id.strip_edges().is_empty():
		problems.append("id fehlt.")
	if display_name.strip_edges().is_empty():
		problems.append("display_name fehlt.")
	if stats.size() < 1 or stats.size() > 2:
		problems.append("stats braucht einen oder zwei Werte (hat %d)." % stats.size())
	elif stats.size() == 2 and stats[0] == stats[1]:
		problems.append("stats nennt einen Wert doppelt.")
	problems.append_array(ConfigChecks.find_positive_problems("weight", weight))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("flat_bonus_per_cell", flat_bonus_per_cell)
	)
	if accent_color.a <= 0.0:
		problems.append("accent_color ist durchsichtig: Die Umrandung wäre nicht zu sehen.")
	return problems
