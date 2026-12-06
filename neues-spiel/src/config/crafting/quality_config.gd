class_name QualityConfig
extends Resource
## Alle Werte der Crafting-Qualität (PRD Crafting-Qualität 3): die fünf Stufen, wie schnell die
## Chancen mit dem Level wachsen, der Mitleids-Zähler und welche Berufe überhaupt Qualität haben.
## Die Wurf-Logik kommt in einer späteren Etappe in die Domain und liest nur diese Config.

@export_group("Stufen")
## Genau eine Definition je Stufe von `ItemQuality.Tier`.
@export var tiers: Array[QualityTierDef] = []

@export_group("Chancen")
## Wie viele Level das Berufslevel über dem Rezept-Level liegen muss, damit die Chancen ihr
## Maximum (`chance_max`) erreichen. Dazwischen wachsen sie gleichmäßig.
@export var levels_to_max: int = 10

@export_group("Mitleid")
## Ob der Mitleids-Zähler für Meisterwerk gilt.
@export var pity_enabled: bool = true
## Nach so vielen Herstellungen ohne mindestens Meisterwerk ist die nächste mindestens
## Meisterwerk. Kunstwerk hat keinen Mitleids-Zähler.
@export var pity_threshold_masterwork: int = 30

@export_group("Berufe")
## Berufe, deren Ausrüstung (ohne Rahmen) eine Qualität bekommt. Die Schmiede später: ein Eintrag.
@export var quality_enabled_skills: Array[Skills.SkillType] = []

@export_group("Anzeige")
## Name eines Items mit Qualität im Raster-Infokasten. Platzhalter: {item} (Name des Items) und
## {quality} (Name der Stufe).
@export var name_with_quality_format: String = "{item} ({quality})"
## Zeile mit der Stufe im Infokasten. Platzhalter: {quality} (Name der Stufe) und {percent}
## (Bonus auf alle Werte in Prozent, zum Beispiel 20).
@export var tooltip_quality_format: String = "Qualität: {quality} (+{percent} %)"
## Zeile mit dem Namen des Kunstwerk-Effekts im Infokasten, darunter steht seine Erklärung.
## Platzhalter: {effect} (Name des Effekts).
@export var tooltip_effect_format: String = "Kunstwerk-Effekt: {effect}"
## Randstärke eines Items mit Qualität im Raster, in Pixeln.
@export var grid_border_width_px: int = 2
## Deckkraft des inneren Glanzes eines Kunstwerks im Raster (0 bis 1).
@export var artwork_glow_alpha: float = 0.35

@export_group("Rezept-Kurzzeile")
## Stufen, deren Chance in der Kurzzeile unter dem Herstellen-Knopf steht, in dieser Reihenfolge.
@export var recipe_line_tiers: Array[ItemQuality.Tier] = [
	ItemQuality.Tier.MASTERWORK, ItemQuality.Tier.ARTWORK
]
## Ein Eintrag der Kurzzeile. Platzhalter: {quality} (Name der Stufe) und {chance} (Chance in
## Prozent mit Zeichen, zum Beispiel "4 %").
@export var recipe_line_chance_format: String = "{quality} {chance}"
## Der Mitleids-Teil der Kurzzeile (entfällt, wenn das Mitleid aus ist). Platzhalter: {quality}
## (Name der Stufe, auf die das Mitleid zielt) und {count} (Herstellungen bis zur Garantie).
@export var recipe_line_pity_format: String = "garantiert {quality} in {count}"
## Trennzeichen zwischen den Teilen der Kurzzeile.
@export var recipe_line_separator: String = " · "

@export_group("Herstell-Moment")
## Ab dieser Stufe blitzt das Symbol des Rezepts nach dem Herstellen in der Farbe der Stufe auf.
## Ein Kunstwerk bekommt zusätzlich sein Pop-up.
@export var craft_flash_min_tier: ItemQuality.Tier = ItemQuality.Tier.FINE
## Wie lange der Blitz nachglüht, in Sekunden.
@export var craft_flash_duration_s: float = 0.6
## Wie hell der Blitz am Anfang ist: Faktor auf die Farbe der Stufe (1 = Farbe wie sie ist).
@export var craft_flash_brightness: float = 1.8
## Titel des Kunstwerk-Pop-ups. Platzhalter: {item} (Name des Items) und {quality} (Name der Stufe).
@export var artwork_popup_title_format: String = "{item} – {quality}"
## Beschriftung des Knopfs, der das Pop-up schließt.
@export var artwork_popup_close_text: String = "Schließen"
## Hinweis unter dem Knopf, wie sich das Pop-up schließen lässt.
@export var artwork_popup_close_hint: String = "Klick oder Esc schließt das Fenster."
## Kantenlänge des großen Symbols im Pop-up, in Pixeln.
@export var artwork_popup_icon_size_px: int = 96
## Randstärke des Pop-ups in der Farbe der Stufe, in Pixeln.
@export var artwork_popup_border_width_px: int = 4
## Größe des Glanzes um das Pop-up, in Pixeln (0 = kein Glanz).
@export var artwork_popup_glow_size_px: int = 18

@export_group("Infobox")
## Beschriftung des Knopfs, der die Infobox im Juwelier-Fenster öffnet.
@export var info_button_text: String = "i"
## Titel der Infobox.
@export var info_title: String = "Qualität beim Herstellen"
## Wie viel vom Bildschirm das Infobox-Fenster füllt (0 bis 1, je Richtung).
@export var info_popup_screen_ratio: float = 0.9
## Wie viele Spalten die Liste der Kunstwerk-Effekte im Fenster hat.
@export var info_effect_columns: int = 2
## Überschrift über der Tabelle der Stufen.
@export var info_tiers_heading: String = "Qualitätsstufen"
## Bonus einer Stufe in der Tabelle. Platzhalter: {percent} (Bonus auf alle Werte in Prozent).
@export var info_bonus_format: String = "+{percent} %"
## Hinweis unter der Tabelle. Platzhalter: {levels} (Level über dem Rezept für die volle Chance).
@export var info_level_hint: String = (
	"Chancen steigen, je weiter dein Level über dem Rezept-Level liegt " + "(voll bei +{levels})."
)
## Mitleids-Zeile (entfällt, wenn das Mitleid aus ist). Platzhalter: {quality} (Name der Stufe)
## und {count} (Herstellungen bis zur Garantie).
@export var info_pity_format: String = "Garantiert {quality} in {count} Herstellungen."
## Dieselbe Zeile, wenn nur noch eine Herstellung fehlt; Platzhalter wie `info_pity_format`.
@export var info_pity_one_format: String = "Garantiert {quality} in {count} Herstellung."
## Überschrift über der Liste der Kunstwerk-Effekte.
@export var info_effects_heading: String = "Kunstwerk-Effekte"
## Name eines Effekts mit seiner Chance bei einer Ziehung; Platzhalter `{name}` und `{chance}`.
@export var info_effect_chance_format: String = "{name} ({chance})"
## Überschrift der Effekte der Schmiede im Regeln-Fenster.
@export var info_forge_effects_heading: String = "Kunstwerke der Schmiede"
## Hinweis unter der Liste der Effekte.
@export var info_effects_hint: String = (
	"Ein Kunstwerk bekommt einen zufälligen Effekt. Gleiche Effekte wirken nur einmal. "
	+ "Wirkt nur im aktiven Inventar, in Dungeon und Boss-Kampf."
)
## Zusatz unter den Effekten im Tooltip, der die Effekte nur mit Name und Chance und keine
## Rahmen-Typen zeigt (alles steht im Fenster, das ein Klick auf das "i" öffnet).
@export var info_tooltip_hint: String = "Klick auf „i“ zeigt alle Erklärungen."

@export_group("Effekt-Leiste im Boss-Kampf")
## Beschriftung des Funkenschilds in der Leiste. Platzhalter: {name}, {charges} (übrige Ladungen)
## und {max} (Ladungen zu Beginn).
@export var bar_charges_format: String = "{name} {charges}/{max}"
## Beschriftung der verbrauchten Phönixfeder in der Leiste. Platzhalter: {name}.
@export var bar_used_format: String = "{name} (verbraucht)"
## Wie sichtbar ein verbrauchter Effekt ist (0 = unsichtbar, 1 = voll).
@export var bar_used_alpha: float = 0.5


## Die Definition dieser Stufe, oder null, wenn es keine gibt.
func get_tier_def(tier: ItemQuality.Tier) -> QualityTierDef:
	for tier_def in tiers:
		if tier_def != null and tier_def.tier == tier:
			return tier_def
	return null


## Die Chance, dass ein gefundenes Stück diese Stufe hat (PRD Item-Affixe 4.7). Normal ist der Rest
## nach allen anderen Stufen.
func get_find_chance(tier: ItemQuality.Tier) -> float:
	if tier != ItemQuality.Tier.NORMAL:
		var tier_def := get_tier_def(tier)
		return 0.0 if tier_def == null else tier_def.find_chance
	var rest := 1.0
	for tier_def in tiers:
		if tier_def != null:
			rest -= tier_def.find_chance
	return maxf(rest, 0.0)


## Der Faktor dieser Stufe auf alle Werte eines Items: 1 + `stat_bonus` (Meisterwerk: 1.2). Eine
## Stufe ohne Definition gibt keinen Bonus (1.0).
func get_stat_factor(tier: ItemQuality.Tier) -> float:
	var tier_def := get_tier_def(tier)
	if tier_def == null:
		return 1.0
	return 1.0 + tier_def.stat_bonus


## Prüft sich selbst und die Stufen (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_tier_problems())
	if levels_to_max < 1:
		problems.append("levels_to_max muss mindestens 1 sein (ist %d)." % levels_to_max)
	if pity_threshold_masterwork < 1:
		problems.append(
			"pity_threshold_masterwork muss mindestens 1 sein (ist %d)." % pity_threshold_masterwork
		)
	problems.append_array(_find_skill_problems())
	problems.append_array(_find_display_problems())
	return problems


func _find_display_problems() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_template_problems(
			"name_with_quality_format",
			name_with_quality_format,
			PackedStringArray(["item", "quality"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"tooltip_quality_format",
			tooltip_quality_format,
			PackedStringArray(["quality", "percent"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"tooltip_effect_format", tooltip_effect_format, PackedStringArray(["effect"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"recipe_line_chance_format",
			recipe_line_chance_format,
			PackedStringArray(["quality", "chance"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"recipe_line_pity_format",
			recipe_line_pity_format,
			PackedStringArray(["quality", "count"])
		)
	)
	problems.append_array(_find_info_problems())
	problems.append_array(_find_craft_moment_problems())
	problems.append_array(_find_bar_problems())
	for line_tier in recipe_line_tiers:
		if get_tier_def(line_tier) == null:
			problems.append("recipe_line_tiers: Stufe %d ist nicht definiert." % line_tier)
	if grid_border_width_px < 1:
		problems.append(
			"grid_border_width_px muss mindestens 1 sein (ist %d)." % grid_border_width_px
		)
	problems.append_array(
		ConfigChecks.find_range_problems("artwork_glow_alpha", artwork_glow_alpha, 0.0, 1.0)
	)
	return problems


func _find_bar_problems() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_template_problems(
			"bar_charges_format", bar_charges_format, PackedStringArray(["name", "charges", "max"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"bar_used_format", bar_used_format, PackedStringArray(["name"])
		)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("bar_used_alpha", bar_used_alpha, 0.0, 1.0)
	)
	return problems


func _find_craft_moment_problems() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_template_problems(
			"artwork_popup_title_format",
			artwork_popup_title_format,
			PackedStringArray(["item", "quality"])
		)
	)
	for text_name: String in ["artwork_popup_close_text", "artwork_popup_close_hint"]:
		if str(get(text_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	if get_tier_def(craft_flash_min_tier) == null:
		problems.append(
			"craft_flash_min_tier: Stufe %d ist nicht definiert." % craft_flash_min_tier
		)
	if craft_flash_duration_s <= 0.0:
		problems.append(
			"craft_flash_duration_s muss größer als 0 sein (ist %s)." % craft_flash_duration_s
		)
	if craft_flash_brightness < 1.0:
		problems.append(
			"craft_flash_brightness muss mindestens 1 sein (ist %s)." % craft_flash_brightness
		)
	if artwork_popup_icon_size_px < 1:
		problems.append("artwork_popup_icon_size_px muss mindestens 1 sein.")
	if artwork_popup_border_width_px < 1:
		problems.append("artwork_popup_border_width_px muss mindestens 1 sein.")
	if artwork_popup_glow_size_px < 0:
		problems.append("artwork_popup_glow_size_px darf nicht negativ sein.")
	return problems


func _find_info_problems() -> Array[String]:
	var problems: Array[String] = []
	var plain_texts: Dictionary[String, String] = {
		"info_button_text": info_button_text,
		"info_title": info_title,
		"info_tiers_heading": info_tiers_heading,
		"info_effects_heading": info_effects_heading,
		"info_effects_hint": info_effects_hint,
		"info_tooltip_hint": info_tooltip_hint,
		"info_forge_effects_heading": info_forge_effects_heading,
	}
	for text_name in plain_texts:
		if plain_texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	var templates: Dictionary[String, Array] = {
		"info_bonus_format": [info_bonus_format, ["percent"]],
		"info_effect_chance_format": [info_effect_chance_format, ["name", "chance"]],
		"info_level_hint": [info_level_hint, ["levels"]],
		"info_pity_format": [info_pity_format, ["quality", "count"]],
		"info_pity_one_format": [info_pity_one_format, ["quality", "count"]],
	}
	for template_name in templates:
		var template_parts: Array = templates[template_name]
		problems.append_array(
			ConfigChecks.find_template_problems(
				template_name, template_parts[0], PackedStringArray(template_parts[1])
			)
		)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"info_popup_screen_ratio", info_popup_screen_ratio, 0.3, 1.0
		)
	)
	if info_effect_columns < 1:
		problems.append(
			"info_effect_columns muss mindestens 1 sein (ist %d)." % info_effect_columns
		)
	return problems


func _find_tier_problems() -> Array[String]:
	var problems: Array[String] = []
	var seen_tiers: Dictionary[ItemQuality.Tier, bool] = {}
	for tier_index in tiers.size():
		var tier_def := tiers[tier_index]
		if tier_def == null:
			problems.append("tiers[%d] fehlt." % tier_index)
			continue
		var label := ItemQuality.get_key_name(tier_def.tier)
		for tier_problem in tier_def.validate():
			problems.append("Stufe %s: %s" % [label, tier_problem])
		if seen_tiers.has(tier_def.tier):
			problems.append("Stufe %s ist doppelt definiert." % label)
		seen_tiers[tier_def.tier] = true

	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		if not seen_tiers.has(tier):
			problems.append("Stufe %s fehlt." % ItemQuality.get_key_name(tier))
	problems.append_array(_find_chance_sum_problems())
	return problems


## Die Summe der Chancen aller Stufen darf nie über 100 % liegen, weder am Start noch am Maximum
## noch beim Fund.
func _find_chance_sum_problems() -> Array[String]:
	var problems: Array[String] = []
	var start_sum := 0.0
	var max_sum := 0.0
	var find_sum := 0.0
	for tier_def in tiers:
		if tier_def != null:
			start_sum += tier_def.chance_start
			max_sum += tier_def.chance_max
			find_sum += tier_def.find_chance
	if find_sum > 1.0:
		problems.append(
			"Die Summe der Fund-Chancen darf 100 %% nicht übersteigen (ist %s)." % find_sum
		)
	if start_sum > 1.0 or max_sum > 1.0:
		problems.append(
			(
				"Die Summe der Chancen darf 100 %% nicht übersteigen (Start %s, Maximum %s)."
				% [start_sum, max_sum]
			)
		)
	return problems


func _find_skill_problems() -> Array[String]:
	var problems: Array[String] = []
	var seen_skills: Dictionary[Skills.SkillType, bool] = {}
	for skill_type in quality_enabled_skills:
		if seen_skills.has(skill_type):
			problems.append(
				"quality_enabled_skills: %s ist doppelt." % Skills.get_key_name(skill_type)
			)
		seen_skills[skill_type] = true
	return problems
