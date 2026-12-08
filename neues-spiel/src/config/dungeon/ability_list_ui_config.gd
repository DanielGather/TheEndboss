class_name AbilityListUiConfig
extends Resource
## Texte und Maße der Fähigkeiten-Leiste am unteren Rand des Dungeons (neu, ohne Vorbild in der
## Referenz): je gewählter Fähigkeit ein kleines Symbol ohne Text, im Infokasten (nur unter dem
## Zeiger) alle Werte. Alle Texte stehen hier (Regel 8). Die Vorlagen haben benannte Platzhalter
## in geschweiften Klammern (`{seconds}`); `validate()` prüft, dass jeder da ist.

@export_group("Fähigkeiten")
## Aussehen und Beschreibung des Feuerballs.
@export var fireball: AbilityDisplay
## Aussehen und Beschreibung der Feuerwelle.
@export var firewave: AbilityDisplay
## Aussehen und Beschreibung des Flammenmantels.
@export var flame_cloak: AbilityDisplay
## Aussehen und Beschreibung des Meteorschauers.
@export var meteor_shower: AbilityDisplay
## Der Feuersturm.
@export var firestorm: AbilityDisplay
## Das Glutbeben.
@export var ember_quake: AbilityDisplay
## Der Weltenbrand.
@export var world_blaze: AbilityDisplay
## Der Kettenblitz (Start-Zauber, PRD Kettenblitz/Pulsschlag 5.1).
@export var chain_lightning: AbilityDisplay
## Der Pulsschlag (Start-Zauber, PRD Kettenblitz/Pulsschlag 5.2).
@export var pulse: AbilityDisplay
## Die Frostlanze (Start-Zauber, PRD Zauber, Auslöser, Runenwörter 4.1).
@export var frost_lance: AbilityDisplay
## Der Glutstrahl (Start-Zauber, PRD Zauber, Auslöser, Runenwörter 4.2).
@export var ember_beam: AbilityDisplay
## Die Glutgeister (Start-Zauber, PRD Zauber, Auslöser, Runenwörter 4.3).
@export var ember_spirits: AbilityDisplay
## Die Runenmine (Start-Zauber, PRD Zauber, Auslöser, Runenwörter 4.4).
@export var rune_mine: AbilityDisplay

@export_group("Begriffe")
## Die Begriffe der Werte, die die Dungeon-Regeln erklären (AOE-Radius, Schaden, ...).
@export var terms: Array[StatTermDef] = []
## Zeile im Infokasten einer Fähigkeit, die zeigt, womit man sie verbessert; Platzhalter `{hint}`.
@export var upgrade_hint_format: String = "Verbessern mit: {hint}"

@export_group("Werte")
## Abklingzeit im Infokasten; Platzhalter `{seconds}` (Sekunden, mit Komma).
@export var cooldown_format: String = "Abklingzeit {seconds} s"
## Takt des Flammenmantels im Infokasten (er tickt, statt abzuklingen); Platzhalter `{seconds}`.
@export var tick_interval_format: String = "Alle {seconds} s"
## Schaden im Infokasten; Platzhalter `{damage}`.
@export var damage_format: String = "Schaden {damage}"
## Dauerschaden des Wirbels, wenn die Fähigkeit auch einen Puls hat; Platzhalter `{damage}`.
@export var aura_damage_format: String = "Aura-Schaden {damage}"
## Schaden des Pulses (Feuersturm); Platzhalter `{damage}`.
@export var pulse_damage_format: String = "Puls-Schaden {damage}"
## Radius, auf den sich der Puls ausdehnt; Platzhalter `{radius}`.
@export var pulse_radius_format: String = "Puls-AOE-Radius {radius}"
## Anfälligkeit der Gegner im Wirbel (Feuersturm); Platzhalter `{percent}` (Prozent).
@export var vulnerability_format: String = "Gegner im Wirbel: +{percent} % Schaden"
## AOE-Radius im Infokasten; Platzhalter `{radius}`.
@export var radius_format: String = "AOE-Radius {radius}"
## Farbe der dunklen Fläche, die beim Abklingen das Symbol abdeckt.
@export var cooldown_overlay_color: Color = Color(0.0, 0.0, 0.0, 0.65)

@export_group("Infokasten")
## Krit-Chance; Platzhalter `{percent}` (Prozent).
@export var crit_chance_format: String = "Krit-Chance {percent} %"
## Krit-Schaden; Platzhalter `{factor}` (Faktor).
@export var crit_damage_format: String = "Krit-Schaden ×{factor}"
## Reichweite der Zielsuche (Feuerball); Platzhalter `{range}`.
@export var range_format: String = "Reichweite {range}"
## Schüsse je Einsatz (Feuerball); Platzhalter `{count}`.
@export var projectiles_format: String = "Projektile {count}"
## Durchschlag (Feuerball); Platzhalter `{hits}` (weitere Gegner).
@export var pierce_format: String = "Durchschlag {hits} weitere Gegner"
## Dasselbe für genau einen Gegner; Platzhalter `{hits}`.
@export var pierce_one_format: String = "Durchschlag {hits} weiterer Gegner"
## Explosion beim Einschlag (Feuerball); Platzhalter `{radius}` und `{percent}` (Schaden relativ
## zum Treffer).
@export var explosion_format: String = "Explosionsradius {radius}, {percent} % Schaden"
## Sprünge zu weiteren Gegnern (Kettenblitz); Platzhalter `{count}`.
@export var jumps_format: String = "Springt zu {count} weiteren Gegnern"
## Dasselbe für genau einen Gegner; Platzhalter `{count}`.
@export var jumps_one_format: String = "Springt zu {count} weiteren Gegner"
## Meteore je Schwung (Meteorschauer); Platzhalter `{count}`.
@export var strikes_format: String = "Meteore je Schauer {count}"
## Schaden der Welle je Einschlag (Glutbeben); Platzhalter `{damage}`.
@export var ring_damage_format: String = "Wellen-Schaden {damage}"
## Radius der Welle je Einschlag (Glutbeben); Platzhalter `{radius}`.
@export var ring_radius_format: String = "Wellen-AOE-Radius {radius}"

@export_group("Zauberrang")
## Zeile im Infokasten des Start-Zaubers; Platzhalter `{rank}`.
@export var spell_rank_format: String = "Zauberrang {rank}"
## Zweite Zeile vor der Entwicklung; Platzhalter `{rank}` (Rang der Entwicklung).
@export var next_evolution_format: String = "Entwicklung ab Rang {rank}"
## Zweite Zeile vor der Vollendung; Platzhalter `{rank}` (Rang der Vollendung).
@export var next_completion_format: String = "Vollendung ab Rang {rank}"
## Durchmesser eines Rang-Punkts unter dem Symbol in Pixeln der Basisauflösung.
@export var rank_dot_size_px: float = 5.0
## Abstand zwischen zwei Rang-Punkten und zum Symbol in Pixeln der Basisauflösung.
@export var rank_dot_gap_px: float = 2.0
## Farbe eines vollen Rang-Punkts vor der Entwicklung.
@export var rank_dot_color: Color = Color("e8e2d0")
## Farbe eines leeren Rang-Punkts.
@export var rank_dot_empty_color: Color = Color(0.0, 0.0, 0.0, 0.55)
## Farbe von Rahmen und Punkten ab der Entwicklung (wie die Karten der Entwicklung).
@export var rank_evolution_color: Color = Color("8be04e")
## Farbe von Rahmen und Punkten ab der Vollendung.
@export var rank_completion_color: Color = Color("f2c94c")
## Breite des farbigen Rahmens ab der Entwicklung in Pixeln der Basisauflösung.
@export var rank_frame_width_px: int = 2

@export_group("Lage")
## Abstand zwischen zwei Symbolen in Pixeln der Basisauflösung (1920 x 1080).
@export var entry_gap_px: int = 6
## Abstand der Leiste zum unteren Bildschirmrand in Pixeln der Basisauflösung.
@export var bottom_margin_px: int = 6
## Kantenlänge eines Symbols in Pixeln der Basisauflösung.
@export var icon_size_px: int = 36


## Wie die Fähigkeit dieser Zeile heißt: eine Form im Element des Laufs mit ihrer eigenen Anzeige
## (`AbilityInfo.display`, PRD Karten 11), sonst wie `get_display`.
func get_info_display(info: AbilityInfo) -> AbilityDisplay:
	return info.display if info.display != null else get_display(info.ability_id)


## Aussehen und Text dieser Fähigkeit.
func get_display(ability_id: DungeonAbility.Id) -> AbilityDisplay:
	var displays: Dictionary[DungeonAbility.Id, AbilityDisplay] = {
		DungeonAbility.Id.FIREBALL: fireball,
		DungeonAbility.Id.FIREWAVE: firewave,
		DungeonAbility.Id.FLAME_CLOAK: flame_cloak,
		DungeonAbility.Id.METEOR_SHOWER: meteor_shower,
		DungeonAbility.Id.FIRESTORM: firestorm,
		DungeonAbility.Id.EMBER_QUAKE: ember_quake,
		DungeonAbility.Id.WORLD_BLAZE: world_blaze,
		DungeonAbility.Id.CHAIN_LIGHTNING: chain_lightning,
		DungeonAbility.Id.PULSE: pulse,
		DungeonAbility.Id.FROST_LANCE: frost_lance,
		DungeonAbility.Id.EMBER_BEAM: ember_beam,
		DungeonAbility.Id.EMBER_SPIRITS: ember_spirits,
		DungeonAbility.Id.RUNE_MINE: rune_mine,
	}
	return displays.get(ability_id, meteor_shower)


## Die Abklingzeit im Eintrag ("Abklingzeit 2,5 s"; beim Flammenmantel "Alle 0,5 s").
func format_cooldown(info: AbilityInfo) -> String:
	var template := (
		tick_interval_format
		if info.ability_id == DungeonAbility.Id.FLAME_CLOAK
		else cooldown_format
	)
	return template.format({"seconds": _number(info.cooldown_ms / 1000.0)})


## Der Schaden im Eintrag ("Schaden 12"; mit Puls "Aura-Schaden 12").
func format_damage(info: AbilityInfo) -> String:
	var template := aura_damage_format if info.pulse_damage > 0.0 else damage_format
	return template.format({"damage": _number(info.damage)})


## Der Radius im Eintrag ("AOE-Radius 220"); leer, wenn die Fähigkeit keinen hat.
func format_radius(info: AbilityInfo) -> String:
	var radius_px := info.get_display_radius_px()
	if radius_px <= 0.0:
		return ""
	return radius_format.format({"radius": _number(radius_px)})


## Die Anfälligkeit im Eintrag ("Gegner im Wirbel: +15 % Schaden").
func format_vulnerability(percent: float) -> String:
	return vulnerability_format.format({"percent": _number(percent)})


## Die Zeile "Verbessern mit: ..." einer Fähigkeit.
func format_upgrade_hint(display: AbilityDisplay) -> String:
	return upgrade_hint_format.format({"hint": display.upgrade_hint})


## Alle Werte der Fähigkeit für den Infokasten, eine Zeile je Wert; was es bei der Fähigkeit nicht
## gibt, fehlt.
func build_detail_lines(info: AbilityInfo) -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append(format_damage(info))
	if info.pulse_damage > 0.0:
		lines.append(pulse_damage_format.format({"damage": _number(info.pulse_damage)}))
	lines.append(format_cooldown(info))
	lines.append(crit_chance_format.format({"percent": _number(info.crit_chance * 100.0)}))
	lines.append(crit_damage_format.format({"factor": _number(info.crit_damage)}))
	if info.range_px > 0.0:
		lines.append(range_format.format({"range": _number(info.range_px)}))
	if info.projectile_count > 0:
		lines.append(projectiles_format.format({"count": str(info.projectile_count)}))
	if info.pierce_hit_limit > 0:
		var pierce_template := CountText.pick(
			info.pierce_hit_limit, pierce_one_format, pierce_format
		)
		lines.append(pierce_template.format({"hits": str(info.pierce_hit_limit)}))
	if info.jump_count > 0:
		var jumps_template := CountText.pick(info.jump_count, jumps_one_format, jumps_format)
		lines.append(jumps_template.format({"count": str(info.jump_count)}))
	if info.radius_px > 0.0:
		lines.append(format_radius(info))
	lines.append_array(format_spell_rank(info))
	if info.vulnerability_percent > 0.0:
		lines.append(format_vulnerability(info.vulnerability_percent))
	if info.pulse_radius_px > 0.0:
		lines.append(pulse_radius_format.format({"radius": _number(info.pulse_radius_px)}))
	if info.explosion_radius_px > 0.0:
		(
			lines
			. append(
				(
					explosion_format
					. format(
						{
							"radius": _number(info.explosion_radius_px),
							"percent": _number(info.explosion_damage_multiplier * 100.0),
						}
					)
				)
			)
		)
	if info.strikes_per_spawn > 0:
		var format := strikes_format if info.strikes_format.is_empty() else info.strikes_format
		lines.append(format.format({"count": str(info.strikes_per_spawn)}))
	if info.ring_damage > 0.0:
		lines.append(ring_damage_format.format({"damage": _number(info.ring_damage)}))
		lines.append(ring_radius_format.format({"radius": _number(info.ring_radius_px)}))
	return lines


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jede Fähigkeit ist beschrieben, jede Vorlage
## hat ihre Platzhalter, die Maße sind sinnvoll.
## Die Zeilen zum Zauberrang (leer ohne Rang): der Rang und die nächste Stufe.
func format_spell_rank(info: AbilityInfo) -> PackedStringArray:
	var lines := PackedStringArray()
	if info.spell_rank < 0:
		return lines
	lines.append(spell_rank_format.format({"rank": str(info.spell_rank)}))
	if info.spell_rank < info.evolution_rank:
		lines.append(next_evolution_format.format({"rank": str(info.evolution_rank)}))
	elif info.spell_rank < info.completion_rank:
		lines.append(next_completion_format.format({"rank": str(info.completion_rank)}))
	return lines


## Farbe von Rahmen und vollen Punkten auf diesem Rang: vor der Entwicklung die der Punkte, dann
## die der Entwicklung, ab der Vollendung deren Farbe.
func get_rank_color(info: AbilityInfo) -> Color:
	if info.spell_rank >= info.completion_rank:
		return rank_completion_color
	if info.spell_rank >= info.evolution_rank:
		return rank_evolution_color
	return rank_dot_color


func validate() -> Array[String]:
	var problems: Array[String] = []
	var displays: Dictionary[String, AbilityDisplay] = {
		"fireball": fireball,
		"firewave": firewave,
		"flame_cloak": flame_cloak,
		"meteor_shower": meteor_shower,
		"firestorm": firestorm,
		"ember_quake": ember_quake,
		"world_blaze": world_blaze,
		"chain_lightning": chain_lightning,
		"pulse": pulse,
		"frost_lance": frost_lance,
		"ember_beam": ember_beam,
		"ember_spirits": ember_spirits,
		"rune_mine": rune_mine,
	}
	for display_name in displays:
		var display := displays[display_name]
		if display == null:
			problems.append("%s fehlt." % display_name)
			continue
		for display_problem in display.validate():
			problems.append("%s: %s" % [display_name, display_problem])
	var templates: Dictionary[String, PackedStringArray] = {
		"cooldown_format": PackedStringArray(["seconds"]),
		"tick_interval_format": PackedStringArray(["seconds"]),
		"damage_format": PackedStringArray(["damage"]),
		"aura_damage_format": PackedStringArray(["damage"]),
		"pulse_damage_format": PackedStringArray(["damage"]),
		"pulse_radius_format": PackedStringArray(["radius"]),
		"radius_format": PackedStringArray(["radius"]),
		"vulnerability_format": PackedStringArray(["percent"]),
		"crit_chance_format": PackedStringArray(["percent"]),
		"crit_damage_format": PackedStringArray(["factor"]),
		"range_format": PackedStringArray(["range"]),
		"projectiles_format": PackedStringArray(["count"]),
		"pierce_format": PackedStringArray(["hits"]),
		"pierce_one_format": PackedStringArray(["hits"]),
		"jumps_format": PackedStringArray(["count"]),
		"jumps_one_format": PackedStringArray(["count"]),
		"explosion_format": PackedStringArray(["radius", "percent"]),
		"strikes_format": PackedStringArray(["count"]),
		"ring_damage_format": PackedStringArray(["damage"]),
		"ring_radius_format": PackedStringArray(["radius"]),
		"upgrade_hint_format": PackedStringArray(["hint"]),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), templates[property_name]
			)
		)
	for size_name: String in ["entry_gap_px", "bottom_margin_px"]:
		if int(get(size_name)) < 0:
			problems.append(
				"%s darf nicht negativ sein (ist %d)." % [size_name, int(get(size_name))]
			)
	if icon_size_px <= 0:
		problems.append("icon_size_px muss größer als 0 sein (ist %d)." % icon_size_px)
	for term_index in terms.size():
		var term := terms[term_index]
		if term == null:
			problems.append("terms[%d] fehlt." % term_index)
			continue
		for term_problem in term.validate():
			problems.append("terms[%d]: %s" % [term_index, term_problem])
	if rank_dot_size_px <= 0.0 or rank_dot_gap_px < 0.0 or rank_frame_width_px < 1:
		problems.append("Rang-Punkte brauchen eine Größe über 0, Abstand ab 0, Rahmen ab 1.")
	return problems


static func _number(value: float) -> String:
	return UpgradeStrengthTexts.format_number(value)
