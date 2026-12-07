class_name SkillDamageUiConfig
extends Resource
## Texte der Aufschlüsselung „Schaden pro Treffer“ der Fertigkeit des Stabs: im Charakter-Screen
## und im Charakterfenster des Dungeons (Tab). Neu, ohne Vorbild in der Referenz. Die Zahlen kommen
## aus der `SkillDamageBreakdown`, hier stehen nur Beschriftungen und Vorlagen (Regel 8).

@export_group("Zeilen")
## Überschrift; Platzhalter `{skill}` (Name der Fertigkeit).
@export var heading_format: String = "{skill}: Schaden pro Treffer"
## Der Angriffsschaden des Charakters, die Grundlage des Treffers. Er steht wie im Charakter-Fenster
## in Prozent des Grundschadens da („111,2 %“), die Treffer als Schaden.
@export var attack_damage_label: String = "Angriffsschaden"
## Der Teil des Angriffsschadens, der vom Stab kommt (sein Grundwert); Platzhalter `{name}`.
@export var staff_damage_format: String = "davon Stab: {name}"
## Der Rest des Angriffsschadens: Ausrüstung und Passivbaum.
@export var gear_damage_label: String = "davon Ausrüstung und Passivbaum"
## Wert eines Zuschlags; Platzhalter `{percent}`.
@export var bonus_format: String = "+{percent} %"
## Wert eines Abzugs; Platzhalter `{percent}`.
@export var penalty_format: String = "−{percent} %"
## Wert eines Zuschlags auf den Grundschaden; Platzhalter `{amount}`.
@export var flat_format: String = "+{amount} Grundschaden"
## Name der Zeile für den Schadens-Preis einer Quelle; Platzhalter `{source}`.
@export var price_label_format: String = "Preis: {source}"
## Wert des Preises: was vom Schaden bleibt; Platzhalter `{factor}`.
@export var price_value_format: String = "× {factor}"
## Die Summe aller Zuschläge im Dungeon.
@export var sum_label: String = "Summe der Zuschläge"
## Der Treffer im Dungeon.
@export var dungeon_hit_label: String = "Treffer im Dungeon"
## Der Treffer im Boss-Kampf.
@export var boss_hit_label: String = "Treffer im Boss-Kampf"
## Anhang am Namen einer Quelle, die im Boss-Kampf nicht wirkt.
@export var dungeon_only_suffix: String = " (nur im Dungeon)"
## Hinweis unter den Zeilen: was nicht eingerechnet ist.
@export var hint_text: String = (
	"Ohne kritische Treffer und ohne Wirkungen, die erst im Kampf entstehen"
	+ " (z. B. Versengen oder Ruhige Hand). Der Schaden deines Stabs ist der Grundwert;"
	+ " Ausrüstung und Passivbaum zählen ihre Prozente dazu, 100 % sind 1 Schaden"
	+ " (Stab 1 und +12 % ergeben 112 %, also 1,12). Jedes „% deines Angriffsschadens“"
	+ " rechnet mit dieser Summe."
)

@export_group("Quellen")
## Eine Rune im Stab; Platzhalter `{name}`, `{level}`.
@export var rune_format: String = "Rune {name} (Stufe {level})"
## Eine Rune, die im Stab höher wirkt; Platzhalter `{name}`, `{level}`, `{effective}`.
@export var rune_boosted_format: String = "Rune {name} (Stufe {level}, wirkt als Stufe {effective})"
## Die Eigenschaft des Stabs; Platzhalter `{name}`.
@export var trait_format: String = "Stabeigenschaft: {name}"
## Ein Knoten des Passivbaums; Platzhalter `{name}`.
@export var passive_format: String = "Passivbaum: {name}"
## Mehrere gleichnamige Knoten; Platzhalter `{count}`, `{name}`.
@export var passive_count_format: String = "Passivbaum: {count} × {name}"
## Ein Talent; Platzhalter `{name}`.
@export var talent_format: String = "Talent: {name}"
## Ein Relikt; Platzhalter `{name}`.
@export var relic_format: String = "Relikt: {name}"
## Die gewählten Karten des Laufs zusammen.
@export var cards_label: String = "Karten des Laufs"

@export_group("Charakter-Screen")
## Überschrift des Kastens.
@export var panel_title: String = "Fertigkeit"
## Erklärung unter der Überschrift der zugeklappten Zeile.
@export var collapsed_hint: String = "Klicken zeigt, woher der Schaden kommt."
## Die beiden Treffer in der Kopfzeile; Platzhalter `{dungeon}`, `{boss}`.
@export var summary_format: String = "Dungeon {dungeon} · Boss {boss}"
## Ohne Stab mit Fertigkeits-Rune im aktiven Raster.
@export var no_skill_text: String = "Kein Stab mit Fertigkeits-Rune im aktiven Raster."


## Der Name einer Rune im Stab mit ihrer Stufe; wirkt sie dort höher, stehen beide Stufen da.
func describe_rune(loadout_rune: LoadoutRune) -> String:
	var values := {
		"name": loadout_rune.rune.display_name,
		"level": str(loadout_rune.socketed_level),
		"effective": str(loadout_rune.level),
	}
	if loadout_rune.level == loadout_rune.socketed_level:
		return rune_format.format(values)
	return rune_boosted_format.format(values)


## Der Name eines Knotens des Passivbaums; mehrere gleichnamige mit ihrer Anzahl.
func describe_passive(node_name: String, count: int) -> String:
	if count <= 1:
		return passive_format.format({"name": node_name})
	return passive_count_format.format({"count": str(count), "name": node_name})


## Die beiden Treffer für die Kopfzeile im Charakter-Screen.
func describe_summary(breakdown: SkillDamageBreakdown) -> String:
	return (
		summary_format
		. format(
			{
				"dungeon": _number(breakdown.get_dungeon_hit()),
				"boss": _number(breakdown.get_boss_hit()),
			}
		)
	)


## Alle Zeilen der Aufschlüsselung in der Reihenfolge der Anzeige: Überschrift, Angriffsschaden
## (mit dem Anteil des Stabs und dem von Ausrüstung und Passivbaum),
## je Quelle ihr Zuschlag, die Summe, die Preise, dann der Treffer. `with_boss` (Charakter-Screen)
## markiert, was nur im Dungeon wirkt, und nennt auch den Treffer im Boss-Kampf.
func build_lines(breakdown: SkillDamageBreakdown, with_boss: bool) -> Array[RunStatLine]:
	var lines: Array[RunStatLine] = [
		RunStatLine.heading(heading_format.format({"skill": breakdown.skill_name})),
		RunStatLine.value(attack_damage_label, _attack_damage(breakdown.attack_damage)),
	]
	if breakdown.staff != null:
		var staff_damage := breakdown.staff.attack_damage
		lines.append(
			RunStatLine.value(
				staff_damage_format.format({"name": breakdown.staff.display_name}),
				_number(staff_damage)
			)
		)
		lines.append(
			RunStatLine.value(
				gear_damage_label, _signed_attack_damage(breakdown.attack_damage - staff_damage)
			)
		)
	var price_lines: Array[RunStatLine] = []
	for source in breakdown.sources:
		var label := source.label
		if with_boss and source.is_dungeon_only:
			label += dungeon_only_suffix
		if source.flat_damage != 0.0:
			lines.append(
				RunStatLine.value(
					label, flat_format.format({"amount": _number(source.flat_damage)})
				)
			)
		if source.damage_percent != 0.0:
			lines.append(RunStatLine.value(label, _percent(source.damage_percent)))
		if source.price_factor != 1.0:
			price_lines.append(
				RunStatLine.value(
					price_label_format.format({"source": label}),
					price_value_format.format({"factor": _number(source.price_factor)})
				)
			)
	if not breakdown.sources.is_empty():
		lines.append(RunStatLine.value(sum_label, _percent(breakdown.get_damage_percent(true))))
	lines.append_array(price_lines)
	lines.append(RunStatLine.value(dungeon_hit_label, _number(breakdown.get_dungeon_hit())))
	if with_boss:
		lines.append(RunStatLine.value(boss_hit_label, _number(breakdown.get_boss_hit())))
	return lines


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text ist gesetzt, jede Vorlage hat ihre
## Platzhalter.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var placeholders: Dictionary[String, PackedStringArray] = {
		"heading_format": PackedStringArray(["skill"]),
		"attack_damage_label": PackedStringArray([]),
		"staff_damage_format": PackedStringArray(["name"]),
		"gear_damage_label": PackedStringArray([]),
		"bonus_format": PackedStringArray(["percent"]),
		"penalty_format": PackedStringArray(["percent"]),
		"flat_format": PackedStringArray(["amount"]),
		"price_label_format": PackedStringArray(["source"]),
		"price_value_format": PackedStringArray(["factor"]),
		"sum_label": PackedStringArray([]),
		"dungeon_hit_label": PackedStringArray([]),
		"boss_hit_label": PackedStringArray([]),
		"dungeon_only_suffix": PackedStringArray([]),
		"hint_text": PackedStringArray([]),
		"rune_format": PackedStringArray(["name", "level"]),
		"rune_boosted_format": PackedStringArray(["name", "level", "effective"]),
		"trait_format": PackedStringArray(["name"]),
		"passive_format": PackedStringArray(["name"]),
		"passive_count_format": PackedStringArray(["count", "name"]),
		"talent_format": PackedStringArray(["name"]),
		"relic_format": PackedStringArray(["name"]),
		"cards_label": PackedStringArray([]),
		"panel_title": PackedStringArray([]),
		"collapsed_hint": PackedStringArray([]),
		"summary_format": PackedStringArray(["dungeon", "boss"]),
		"no_skill_text": PackedStringArray([]),
	}
	for property_name in placeholders:
		var template: String = get(property_name)
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, template, placeholders[property_name]
			)
		)
	return problems


func _percent(percent: float) -> String:
	if percent < 0.0:
		return penalty_format.format({"percent": _number(-percent)})
	return bonus_format.format({"percent": _number(percent)})


## Ein Angriffsschaden in Prozent wie im Charakter-Fenster („117 %“); nur der Stab steht als Zahl.
static func _attack_damage(amount: float) -> String:
	return Stats.format_stat_value(Stats.get_definition(Stats.StatKey.ATTACK_DAMAGE).format, amount)


static func _signed_attack_damage(amount: float) -> String:
	return ("−" if amount < 0.0 else "+") + _attack_damage(absf(amount))


static func _number(amount: float) -> String:
	return UpgradeStrengthTexts.format_number(amount)
