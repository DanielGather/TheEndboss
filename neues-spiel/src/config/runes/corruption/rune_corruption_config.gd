class_name RuneCorruptionConfig
extends Resource
## Verderben (PRD Barriere/Schwarzglut/Verderben 6.1, 6.2, 6.4): Eine Unterstützungs-Rune aus dem
## Lager und Schwarzglut werden zu einer verderbten Rune mit genau einem von fünf Ausgängen. Die
## Gewichte stehen offen im Fenster (Annahme A5). Eine Instanz in `RuneCatalog.corruption`.

@export_group("Kosten")
## So viel Schwarzglut (`BlackEmberConfig.item_id`) kostet ein Verderben, egal welche Stufe
## (mindestens 1). Beispiel: 1.
@export var black_ember_cost: int = 1

@export_group("Ausgänge")
## Gewicht „Zusatzbonus“: Die Rune bekommt einen Bonus aus `bonuses` (mindestens 0). Beispiel: 40.
@export var bonus_weight: int = 40
## Gewicht „Überladen“: Stufe +1, auch über `RuneConfig.max_level` bis
## `RuneConfig.max_item_level` (mindestens 0). Beispiel: 15.
@export var overload_weight: int = 15
## Gewicht „Umformung“: eine andere Unterstützungs-Rune derselben Stufe, gleich wahrscheinlich
## (mindestens 0). Beispiel: 10.
@export var transform_weight: int = 10
## Gewicht „Nichts“: Die Rune ist nur verderbt (mindestens 0). Beispiel: 25.
@export var nothing_weight: int = 25
## Gewicht „Zerbricht“: Die Rune ist weg, die Schwarzglut auch (mindestens 0). Beispiel: 10.
@export var shatter_weight: int = 10

@export_group("Zusatzboni")
## Anteil der gewöhnlichen Boni am Ausgang „Zusatzbonus“; innerhalb der Gruppe gleich
## wahrscheinlich (mindestens 0). Beispiel: 60.
@export var common_bonus_weight: float = 60.0
## Anteil der zweischneidigen Boni; innerhalb der Gruppe gleich wahrscheinlich (mindestens 0).
## Beispiel: 40.
@export var double_edged_bonus_weight: float = 40.0
## Alle Zusatzboni.
@export var bonuses: Array[CorruptionBonusDef] = []
## Name einer verderbten Rune mit Bonus im Lager und im Runen-Fenster. Platzhalter: {name} (Name
## des Items, z. B. „Verderbte Rune: Durchbohren (Stufe 4)“), {bonus}.
@export var bonus_name_format: String = "{name} – {bonus}"
## Zeile mit dem Zusatzbonus im Infokasten des Lagers (in der Akzentfarbe des Bonus). Platzhalter:
## {bonus}.
@export var bonus_line_format: String = "Zusatzbonus: {bonus}"
## Zeile, was der Zusatzbonus genau tut (Infokasten mit Alt, Runen-Fenster). Platzhalter: {bonus}
## (Name), {text} (Beschreibung mit Zahlen).
@export var bonus_detail_format: String = "{bonus}: {text}"
## Zeile mit dem Preis, den Entfesselt dieser Rune erlässt. Platzhalter: {price}.
@export var waived_price_detail_format: String = "Erlassener Preis: {price}"

@export_group("Goldader")
## Die Gold-Kugel, die Krits eines Zaubers mit Goldader fallen lassen (Bild, Wert, Bewegung).
@export var gold_orb: GoldOrbLootConfig

@export_group("Regeln-Fenster")
## Die Texte der Seite „Schwarzglut und Verderben“ und des Abschnitts „Barriere“
## (`CorruptionInfoBuilder`).
@export var info: CorruptionInfoConfig


## Der Bonus mit dieser Kennung, oder `null`.
func get_bonus(bonus_id: StringName) -> CorruptionBonusDef:
	for bonus in bonuses:
		if bonus != null and bonus.id == bonus_id:
			return bonus
	return null


## Prüft sich selbst gegen den Katalog (Regel 8). Leere Liste = gültig.
func validate(catalog: RuneCatalog) -> Array[String]:
	var problems: Array[String] = []
	if black_ember_cost < 1:
		problems.append("black_ember_cost muss mindestens 1 sein (ist %d)." % black_ember_cost)
	var weight_names: Array[String] = [
		"bonus_weight", "overload_weight", "transform_weight", "nothing_weight", "shatter_weight"
	]
	var weight_sum := 0
	for weight_name in weight_names:
		var weight: int = get(weight_name)
		weight_sum += maxi(weight, 0)
		if weight < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [weight_name, weight])
	if weight_sum <= 0:
		problems.append("Mindestens ein Ausgang braucht ein Gewicht über 0.")
	if transform_weight > 0 and catalog != null and catalog.support_runes.size() < 2:
		problems.append("Umformung braucht mindestens zwei Unterstützungs-Runen.")
	if common_bonus_weight < 0.0 or double_edged_bonus_weight < 0.0:
		problems.append("Die Gewichte der Bonus-Gruppen dürfen nicht negativ sein.")
	problems.append_array(_find_bonus_problems())
	problems.append_array(
		ConfigChecks.find_template_problems(
			"bonus_name_format", bonus_name_format, ["name", "bonus"]
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems("bonus_line_format", bonus_line_format, ["bonus"])
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"bonus_detail_format", bonus_detail_format, ["bonus", "text"]
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"waived_price_detail_format", waived_price_detail_format, ["price"]
		)
	)
	if gold_orb == null:
		problems.append("gold_orb fehlt.")
	else:
		for orb_problem in gold_orb.validate():
			problems.append("gold_orb: %s" % orb_problem)
	if info == null:
		problems.append("info fehlt.")
	else:
		for info_problem in info.validate():
			problems.append("info: %s" % info_problem)
	return problems


func _find_bonus_problems() -> Array[String]:
	var problems: Array[String] = []
	var seen: Dictionary[StringName, bool] = {}
	var has_rollable := false
	for index in bonuses.size():
		var bonus := bonuses[index]
		if bonus == null:
			problems.append("bonuses[%d] fehlt." % index)
			continue
		for bonus_problem in bonus.validate():
			problems.append('bonuses[%d] "%s": %s' % [index, bonus.id, bonus_problem])
		if seen.has(bonus.id):
			problems.append('Bonus "%s" ist doppelt.' % bonus.id)
		seen[bonus.id] = true
		var group_weight := (
			double_edged_bonus_weight if bonus.is_double_edged else common_bonus_weight
		)
		has_rollable = has_rollable or group_weight > 0.0
	if bonus_weight > 0 and not has_rollable:
		problems.append("Der Ausgang Zusatzbonus braucht einen Bonus mit Gewicht über 0.")
	return problems
