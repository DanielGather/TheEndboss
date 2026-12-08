class_name SkillDamageUiConfig
extends Resource
## Texte der Aufschlüsselung „Schaden pro Treffer“ der Fertigkeit des Stabs: im Charakter-Screen
## und im Charakterfenster des Dungeons (Tab). Neu, ohne Vorbild in der Referenz. Die Zahlen kommen
## aus der `SkillDamageBreakdown`, hier stehen nur Beschriftungen und Vorlagen (Regel 8).

@export_group("Zeilen")
## Überschrift; Platzhalter `{skill}` (Name der Fertigkeit).
@export var heading_format: String = "{skill}: Schaden pro Treffer"
## Der Grundwert des Treffers ohne Stab (als Zahl, „1“); mit Stab steht `staff_damage_format`.
@export var attack_damage_label: String = "Angriffsschaden"
## Der Grundwert vom Stab als Zahl (mit Qualität, PRD Schadensrechnung wie in PoE); Platzhalter
## `{name}`.
@export var staff_damage_format: String = "Stab: {name}"
## Die Prozente auf den Angriffsschaden aus Ausrüstung, Rahmen und Passivbaum: ein Zuschlag in der
## Summe wie die Runen (PRD Schadensrechnung wie in PoE).
@export var gear_damage_label: String = "Ausrüstung und Passivbaum"
## Der eigene Faktor der Prozent-Knoten auf den Angriffsschaden (Berufung, Schlüsselknoten); der
## Wert steht wie ein Preis als „× 1,06“ (Daniel 08.12.).
@export var more_factor_label: String = "Berufung und Schlüsselknoten"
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
	+ " (z. B. Versengen oder Ruhige Hand). Der Stab gibt den Grundwert, alle Prozente"
	+ " (Ausrüstung, Passivbaum, Runen, Talente, Karten) zählen zusammen und rechnen davon:"
	+ " Stab 1,5 mit +12 % und +45 % trifft mit 1,5 × 1,57 = 2,36. Flacher Grundschaden kommt"
	+ " vorher dazu und nimmt alle Prozente mit. Auch „% deines Angriffsschadens“ in Runen"
	+ " rechnet von diesem Treffer."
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
## Die Effekt-Affixe und Unikate der Ausrüstung zusammen, die auf die Fertigkeit wirken
## („+6,3 % Feuerschaden“, Daniel 08.12.).
@export var gear_affixes_label: String = "Affixe der Ausrüstung"
## Die Effekte von Berufung, Meisterschaften und Sektor-Schwellen zusammen.
@export var vocation_effects_label: String = "Berufung und Meisterschaften"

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


## Alle Zeilen der Aufschlüsselung in der Reihenfolge der Anzeige: Überschrift, der Grundwert (Stab,
## als Zahl), die Prozente von Ausrüstung und Passivbaum, je Quelle ihr Zuschlag, die Summe, die
## Preise, dann der Treffer. `with_boss` (Charakter-Screen) markiert, was nur im Dungeon wirkt, und
## nennt auch den Treffer im Boss-Kampf.
func build_lines(breakdown: SkillDamageBreakdown, with_boss: bool) -> Array[RunStatLine]:
	var base_label := attack_damage_label
	if breakdown.staff != null:
		base_label = staff_damage_format.format({"name": breakdown.staff.display_name})
	var lines: Array[RunStatLine] = [
		RunStatLine.heading(heading_format.format({"skill": breakdown.skill_name})),
		RunStatLine.value(base_label, _number(breakdown.get_staff_damage())),
	]
	if breakdown.attack_more_percent != 0.0:
		lines.append(
			RunStatLine.value(
				more_factor_label,
				price_value_format.format({"factor": _number(breakdown.get_more_factor())})
			)
		)
	if breakdown.attack_increased_percent != 0.0:
		lines.append(
			RunStatLine.value(gear_damage_label, _percent(breakdown.attack_increased_percent))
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
	if not breakdown.sources.is_empty() or breakdown.attack_increased_percent != 0.0:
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
		"more_factor_label": PackedStringArray([]),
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
		"gear_affixes_label": PackedStringArray([]),
		"vocation_effects_label": PackedStringArray([]),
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


static func _number(amount: float) -> String:
	return UpgradeStrengthTexts.format_number(amount)
