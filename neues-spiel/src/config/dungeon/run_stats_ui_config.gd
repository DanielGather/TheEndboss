class_name RunStatsUiConfig
extends Resource
## Texte des Charakterfensters im Dungeon (Tab): alle Werte, die im Lauf zählen, in Gruppen. Neu,
## ohne Vorbild in der Referenz. Die Zahlen kommen aus denselben Werten, die den Kampf antreiben
## (`AbilityCharacterStats` mit den Upgrades des Laufs und `AbilityEffectTally`, Regel 9); hier
## stehen nur Beschriftungen und Vorlagen (Regel 8). Zeilen für Upgrades, die nicht gewählt wurden,
## fehlen, damit das Fenster nicht mit Nullen voll ist.

@export_group("Fenster")
## Überschrift des Fensters.
@export var title: String = "Charakter"
## Knopf zum Schließen; Platzhalter `{key}` (Taste zum Öffnen).
@export var close_button_format: String = "Schließen [{key}]"
## Hinweis unter den Werten: der Lauf ist angehalten.
@export var paused_hint: String = "Der Lauf ist angehalten. Esc oder Tab schließt das Fenster."

@export_group("Gruppen")
## Überschrift: Leben und Heilung.
@export var survival_heading: String = "Überleben"
## Überschrift: Schaden und Treffer.
@export var offense_heading: String = "Angriff"
## Überschrift: Fläche und Bewegung.
@export var reach_heading: String = "Reichweite und Tempo"

## Überschrift: die Kunstwerk-Effekte der Ausrüstung (fehlt, wenn keiner gilt).
@export var artwork_heading: String = "Kunstwerk-Effekte"

@export_group("Überleben")
## Leben jetzt und maximal; Platzhalter `{hp}` und `{max_hp}`.
@export var hp_format: String = "Leben|{hp} / {max_hp}"
## Regeneration; Platzhalter `{amount}` (Leben pro Sekunde).
@export var hp_regen_format: String = "Lebensregeneration|{amount} / s"
## Lebensraub; Platzhalter `{percent}`.
@export var lifesteal_format: String = "Lebensraub|{percent} %"

@export_group("Angriff")
## Angriffsschaden; Platzhalter `{percent}` (in Prozent des Grundschadens mit Zeichen, wie im
## Charakter-Fenster: "111,2 %").
@export var attack_damage_format: String = "Angriffsschaden|{percent}"
## Mehr Schaden durch gewählte Upgrades; Platzhalter `{percent}`.
@export var damage_bonus_format: String = "Plus-Schaden|+{percent} %"
## Mehr Grundschaden durch gewählte Upgrades; Platzhalter `{amount}`.
@export var flat_damage_format: String = "Plus-Grundschaden|+{amount}"
## Krit-Chance; Platzhalter `{percent}`.
@export var crit_chance_format: String = "Krit-Chance|{percent} %"
## Krit-Schaden; Platzhalter `{percent}` (200 % = doppelter Schaden).
@export var crit_damage_format: String = "Krit-Schaden|{percent} %"
## Abklingzeit-Verringerung durch die Ausrüstung; Platzhalter `{percent}`.
@export var cooldown_equipment_format: String = "Abklingzeit (Ausrüstung)|−{percent} %"
## Abklingzeit-Verringerung durch gewählte Upgrades; Platzhalter `{percent}`.
@export var cooldown_upgrades_format: String = "Abklingzeit (Upgrades)|−{percent} %"
## Zusätzliche Projektile des Feuerballs; Platzhalter `{count}`.
@export var projectiles_format: String = "Zusätzliche Projektile|+{count}"
## Durchschlag des Feuerballs; Platzhalter `{hits}`.
@export var pierce_format: String = "Durchschlag|+{hits} Gegner"
## Anfälligkeit der Gegner im Flammenmantel; Platzhalter `{percent}`.
@export var cloak_vulnerability_format: String = "Mantel-Anfälligkeit|+{percent} % Schaden"
## Zusätzliche Meteore je Schauer; Platzhalter `{count}`.
@export var meteor_strikes_format: String = "Zusätzliche Meteore|+{count}"
## Mehr Schaden der Meteore; Platzhalter `{percent}`.
@export var meteor_damage_format: String = "Meteor-Schaden|+{percent} %"

@export_group("Reichweite und Tempo")
## Mehr AOE-Radius von Flächen und Auren; Platzhalter `{percent}`.
@export var area_format: String = "AOE-Radius|+{percent} %"
## Mehr Radius des Flammenmantels; Platzhalter `{percent}`.
@export var cloak_radius_format: String = "Mantel-Radius|+{percent} %"
## Mehr Radius der Meteore; Platzhalter `{percent}`.
@export var meteor_radius_format: String = "Meteor-Radius|+{percent} %"
## Bewegungsgeschwindigkeit; Platzhalter `{amount}`.
@export var move_speed_format: String = "Bewegungsgeschwindigkeit|{amount}"
## Mehr Aufsammelradius der EXP-Orbs; Platzhalter `{percent}`.
@export var pickup_radius_format: String = "Aufsammelradius|+{percent} %"


## Alle Zeilen des Fensters: Gruppenüberschriften und Werte, in der Reihenfolge der Anzeige.
## `hp` ist das Leben jetzt. Die Abklingzeit der Upgrades ist wie im Kampf auf die Grenze
## `limits` begrenzt (ohne Grenzen: ungekürzt).
func build_lines(
	character: AbilityCharacterStats,
	bonuses: AbilityEffectTally,
	hp: float,
	limits: UpgradeLimits = null
) -> Array[RunStatLine]:
	var lines: Array[RunStatLine] = []
	var cooldown_multiplier := bonuses.cooldown_multiplier
	if limits != null:
		cooldown_multiplier = maxf(cooldown_multiplier, limits.min_cooldown_multiplier)
	lines.append(RunStatLine.heading(survival_heading))
	lines.append(_line(hp_format, {"hp": _number(hp), "max_hp": _number(character.max_hp)}))
	lines.append(_line(hp_regen_format, {"amount": _number(character.hp_regen)}))
	lines.append(_line(lifesteal_format, {"percent": _number(character.lifesteal * 100.0)}))
	lines.append(RunStatLine.heading(offense_heading))
	var attack_damage := Stats.format_stat_value(
		Stats.get_definition(Stats.StatKey.ATTACK_DAMAGE).format,
		character.get_total_attack_damage()
	)
	lines.append(_line(attack_damage_format, {"percent": attack_damage}))
	lines.append(_line(damage_bonus_format, {"percent": _number(bonuses.damage_bonus_percent)}))
	lines.append(_line(crit_chance_format, {"percent": _number(character.crit_chance * 100.0)}))
	lines.append(_line(crit_damage_format, {"percent": _number(character.crit_damage * 100.0)}))
	lines.append(
		_line(cooldown_equipment_format, {"percent": _number(character.cooldown_reduction * 100.0)})
	)
	_append_if(lines, cooldown_upgrades_format, (1.0 - cooldown_multiplier) * 100.0, "percent")
	_append_if(lines, flat_damage_format, bonuses.flat_damage_bonus, "amount")
	_append_if(lines, projectiles_format, bonuses.extra_projectile_count, "count")
	_append_if(lines, pierce_format, bonuses.pierce_hit_limit, "hits")
	_append_if(lines, cloak_vulnerability_format, bonuses.cloak_vulnerability_percent, "percent")
	_append_if(lines, meteor_strikes_format, bonuses.meteor_extra_strikes, "count")
	_append_if(lines, meteor_damage_format, bonuses.meteor_damage_bonus_percent, "percent")
	lines.append(RunStatLine.heading(reach_heading))
	lines.append(_line(area_format, {"percent": _number(bonuses.area_bonus_percent)}))
	lines.append(_line(move_speed_format, {"amount": _number(character.move_speed)}))
	lines.append(
		_line(pickup_radius_format, {"percent": _number(bonuses.pickup_radius_bonus_percent)})
	)
	_append_if(lines, cloak_radius_format, bonuses.flame_cloak_radius_bonus_percent, "percent")
	_append_if(lines, meteor_radius_format, bonuses.meteor_radius_bonus_percent, "percent")
	return lines


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text ist gesetzt, jede Vorlage hat
## "Name|Wert" und ihre Platzhalter.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var plain_texts: Dictionary[String, String] = {
		"title": title,
		"paused_hint": paused_hint,
		"survival_heading": survival_heading,
		"artwork_heading": artwork_heading,
		"offense_heading": offense_heading,
		"reach_heading": reach_heading,
	}
	for text_name in plain_texts:
		if plain_texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"close_button_format", close_button_format, PackedStringArray(["key"])
		)
	)
	var line_templates: Dictionary[String, String] = {
		"hp_format": "hp",
		"hp_regen_format": "amount",
		"lifesteal_format": "percent",
		"attack_damage_format": "percent",
		"damage_bonus_format": "percent",
		"flat_damage_format": "amount",
		"crit_chance_format": "percent",
		"crit_damage_format": "percent",
		"cooldown_equipment_format": "percent",
		"cooldown_upgrades_format": "percent",
		"projectiles_format": "count",
		"pierce_format": "hits",
		"cloak_vulnerability_format": "percent",
		"meteor_strikes_format": "count",
		"meteor_damage_format": "percent",
		"area_format": "percent",
		"cloak_radius_format": "percent",
		"meteor_radius_format": "percent",
		"move_speed_format": "amount",
		"pickup_radius_format": "percent",
	}
	for template_name in line_templates:
		var template := str(get(template_name))
		if not template.contains("|"):
			problems.append('%s braucht das Format "Name|Wert".' % template_name)
			continue
		problems.append_array(
			ConfigChecks.find_template_problems(
				template_name, template, PackedStringArray([line_templates[template_name]])
			)
		)
	return problems


## Eine Zeile aus einer Vorlage "Name|Wert".
func _line(template: String, values: Dictionary) -> RunStatLine:
	var parts := template.format(values).split("|", true, 1)
	return RunStatLine.value(parts[0], parts[1])


## Hängt die Zeile an, wenn der Wert größer als 0 ist (ein Upgrade hat ihn gebracht).
func _append_if(
	lines: Array[RunStatLine], template: String, amount: float, placeholder: String
) -> void:
	if amount > 0.0:
		lines.append(_line(template, {placeholder: _number(amount)}))


static func _number(amount: float) -> String:
	return UpgradeStrengthTexts.format_number(amount)
