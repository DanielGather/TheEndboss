class_name WarlockInfoBuilder
extends RefCounted
## Baut den Inhalt des Boss-Regeln-Fensters für den Warlock (Regel 12): eine Seite "Angriffe" mit
## einem Abschnitt je Angriff (Arkankugel, Feuerwand, Strahlenkreuz) und eine Seite "Phasen und Wut"
## mit den Phasen, der Wut und der Heilung bei Fehlschuss. Reine Rechnung (Regel 5): Alle Zahlen
## kommen aus der `WarlockGameplayConfig`, alle Sätze aus der `WarlockInfoUiConfig`; ein
## ausgeschalteter Angriff (`enabled`) erscheint nicht, und eine geänderte Zahl ändert den Text ohne
## Änderung hier. Das Fenster ist das der Dungeon-Regeln (`DungeonInfoPopup`).


## Der Inhalt für diese Werte des Warlock.
static func build(gameplay: WarlockGameplayConfig, texts: WarlockInfoUiConfig) -> DungeonInfoData:
	var data := DungeonInfoData.new()
	data.title = texts.title
	if gameplay.arcane_orb.enabled:
		data.add_section(_build_orb(gameplay.arcane_orb, texts))
	if gameplay.sweep_wall.enabled:
		data.add_section(_build_wall(gameplay.sweep_wall, texts))
	if gameplay.rotating_beams.enabled:
		data.add_section(_build_beams(gameplay.rotating_beams, texts))
	data.add_section(_build_phases(gameplay, texts))
	data.add_section(_build_enrage(gameplay.phases, texts))
	data.add_section(_build_miss_heal(gameplay, texts))
	return data


static func _build_orb(config: WarlockArcaneOrbConfig, texts: WarlockInfoUiConfig) -> InfoSection:
	var section := InfoSection.create(texts.orb_heading, InfoSection.Category.BOSS_ATTACKS)
	section.add(
		InfoLine.create(texts.orb_description.format({"cooldown": _number(config.cooldown_s)}))
	)
	(
		section
		. add(
			(
				InfoLine
				. create(
					(
						texts
						. orb_damage_format
						. format(
							{
								"damage": _number(config.damage),
								"speed": _number(config.speed_px_per_sec),
								"range": _number(config.max_range_px),
							}
						)
					)
				)
			)
		)
	)
	if config.count > 1:
		section.add(
			InfoLine.create(
				texts.orb_fan_format.format(
					{"count": config.count, "spread": _number(config.spread_deg)}
				)
			)
		)
	if config.lead_factor > 0.0:
		section.add(
			InfoLine.create(
				texts.orb_lead_format.format({"lead": _number(config.lead_factor * 100.0)})
			)
		)
	section.add(_build_availability_line(config.min_phase, config.max_phase, texts))
	return section


static func _build_wall(config: WarlockSweepWallConfig, texts: WarlockInfoUiConfig) -> InfoSection:
	var section := InfoSection.create(texts.wall_heading, InfoSection.Category.BOSS_ATTACKS)
	(
		section
		. add(
			(
				InfoLine
				. create(
					(
						texts
						. wall_description_format
						. format(
							{
								"telegraph": _number(config.telegraph_s),
								"width": _number(config.width_px),
								"speed": _number(config.speed_px_per_sec),
							}
						)
					)
				)
			)
		)
	)
	section.add(
		InfoLine.create(texts.wall_damage_format.format({"damage": _number(config.damage)}))
	)
	section.add(InfoLine.create(texts.wall_dodge_text))
	if config.second_wall_in_phase_two:
		section.add(
			InfoLine.create(
				texts.wall_second_format.format({"delay": _number(config.second_wall_delay_s)}),
				InfoLine.Tone.WORSE
			)
		)
	if config.starts_ready:
		section.add(InfoLine.create(texts.wall_first_text))
	section.add(
		InfoLine.create(texts.wall_cooldown_format.format({"cooldown": _number(config.cooldown_s)}))
	)
	section.add(_build_availability_line(config.min_phase, 0, texts))
	return section


static func _build_beams(
	config: WarlockRotatingBeamsConfig, texts: WarlockInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.beams_heading, InfoSection.Category.BOSS_ATTACKS)
	(
		section
		. add(
			(
				InfoLine
				. create(
					(
						texts
						. beams_description_format
						. format(
							{
								"count": config.beam_count,
								"active": _number(config.active_sec),
								"telegraph": _number(config.telegraph_sec),
							}
						)
					)
				)
			)
		)
	)
	(
		section
		. add(
			(
				InfoLine
				. create(
					(
						texts
						. beams_speed_format
						. format(
							{
								"speed_start": _number(config.rotation_deg_per_sec),
								"speed_end": _number(config.rotation_deg_per_sec_max),
							}
						)
					)
				)
			)
		)
	)
	(
		section
		. add(
			(
				InfoLine
				. create(
					(
						texts
						. beams_damage_format
						. format(
							{
								"damage": _number(config.damage_per_hit),
								"hit_cooldown": _number(config.hit_cooldown_sec),
								"inner": _number(config.inner_safe_radius_px),
							}
						)
					)
				)
			)
		)
	)
	if config.change_direction:
		(
			section
			. add(
				(
					InfoLine
					. create(
						(
							texts
							. beams_direction_change_format
							. format(
								{
									"change_min": _number(config.direction_change_min_sec),
									"change_max": _number(config.direction_change_max_sec),
								}
							)
						)
					)
				)
			)
		)
	section.add(InfoLine.create(texts.beams_chance_text, InfoLine.Tone.BETTER))
	if not is_equal_approx(config.enrage_rotation_multiplier, 1.0):
		section.add(
			InfoLine.create(
				texts.beams_enrage_speed_format.format(
					{"factor": _number(config.enrage_rotation_multiplier)}
				),
				InfoLine.Tone.WORSE
			)
		)
	if not is_equal_approx(config.enrage_damage_taken_multiplier, 1.0):
		section.add(
			InfoLine.create(
				texts.beams_enrage_defense_format.format(
					{
						"percent":
						_number(roundf((1.0 - config.enrage_damage_taken_multiplier) * 100.0))
					}
				),
				InfoLine.Tone.WORSE
			)
		)
	if not is_equal_approx(config.boss_damage_taken_multiplier, 1.0):
		section.add(
			InfoLine.create(
				texts.beams_boss_multiplier_format.format(
					{"factor": _number(config.boss_damage_taken_multiplier)}
				),
				InfoLine.Tone.BETTER
			)
		)
	section.add(InfoLine.create(texts.beams_untargetable_text))
	section.add(
		InfoLine.create(
			texts.beams_cooldown_format.format({"cooldown": _number(config.cooldown_s)})
		)
	)
	section.add(_build_availability_line(config.min_phase, 0, texts))
	return section


## Die Phasen: welche Angriffe in welcher Phase kommen (aus `is_available_in` der Configs, also mit
## `enabled`, `min_phase` und `max_phase`).
static func _build_phases(
	gameplay: WarlockGameplayConfig, texts: WarlockInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.phases_heading, InfoSection.Category.BOSS_PHASES)
	var values := {
		"phase2_pct": _number(gameplay.phases.phase2_hp_ratio * 100.0),
		"enrage_pct": _number(gameplay.phases.enrage_hp_ratio * 100.0),
	}
	var phase_one := values.duplicate()
	phase_one["attacks"] = _list_attacks(gameplay, 1, false, texts)
	var phase_two := values.duplicate()
	phase_two["attacks"] = _list_attacks(gameplay, 2, false, texts)
	var enrage := values.duplicate()
	enrage["attacks"] = _list_attacks(gameplay, 3, true, texts)
	section.add(InfoLine.create(texts.phase_one_format.format(phase_one)))
	section.add(InfoLine.create(texts.phase_two_format.format(phase_two)))
	section.add(InfoLine.create(texts.phase_enrage_format.format(enrage), InfoLine.Tone.WORSE))
	return section


static func _build_enrage(config: WarlockPhasesConfig, texts: WarlockInfoUiConfig) -> InfoSection:
	var section := InfoSection.create(texts.enrage_heading, InfoSection.Category.BOSS_PHASES)
	section.add(
		InfoLine.create(
			texts.enrage_description_format.format(
				{"enrage_pct": _number(config.enrage_hp_ratio * 100.0)}
			)
		)
	)
	section.add(
		InfoLine.create(
			texts.enrage_cooldown_format.format(
				{"factor": _number(config.enrage_cooldown_multiplier)}
			),
			InfoLine.Tone.WORSE
		)
	)
	section.add(
		InfoLine.create(
			texts.enrage_cast_format.format(
				{"factor": _number(config.enrage_cast_speed_multiplier)}
			),
			InfoLine.Tone.WORSE
		)
	)
	section.add(
		InfoLine.create(
			texts.enrage_movement_format.format(
				{"factor": _number(config.enrage_movement_speed_multiplier)}
			),
			InfoLine.Tone.WORSE
		)
	)
	if not is_equal_approx(config.enrage_telegraph_multiplier, 1.0):
		section.add(
			InfoLine.create(
				texts.enrage_telegraph_format.format(
					{"factor": _number(config.enrage_telegraph_multiplier)}
				),
				InfoLine.Tone.WORSE
			)
		)
	return section


static func _build_miss_heal(
	gameplay: WarlockGameplayConfig, texts: WarlockInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.miss_heal_heading, InfoSection.Category.BOSS_PHASES)
	section.add(
		InfoLine.create(
			texts.miss_heal_format.format(
				{"percent": _number(gameplay.miss_heal_percent_of_max_hp)}
			)
		)
	)
	return section


## "Verfügbar: ab Phase 2, in der Wut immer" (oder "von Anfang an", oder ein Bereich).
static func _build_availability_line(
	min_phase: int, max_phase: int, texts: WarlockInfoUiConfig
) -> InfoLine:
	var availability := texts.availability_from_start_text
	if max_phase > 0:
		availability = texts.availability_range_format.format(
			{"min_phase": min_phase, "max_phase": max_phase}
		)
	elif min_phase > 1:
		availability = texts.availability_from_phase_format.format({"min_phase": min_phase})
	availability += texts.availability_enrage_suffix
	return InfoLine.create(texts.availability_line_format.format({"availability": availability}))


## Die Namen der Angriffe, die in dieser Phase kommen, durch den Trenner getrennt.
static func _list_attacks(
	gameplay: WarlockGameplayConfig, phase_number: int, is_enraged: bool, texts: WarlockInfoUiConfig
) -> String:
	var names: Array[String] = []
	if gameplay.arcane_orb.is_available_in(phase_number, is_enraged):
		names.append(texts.orb_heading)
	if gameplay.sweep_wall.is_available_in(phase_number, is_enraged):
		names.append(texts.wall_heading)
	if gameplay.rotating_beams.is_available_in(phase_number, is_enraged):
		names.append(texts.beams_heading)
	if names.is_empty():
		return texts.no_attacks_text
	return texts.attack_separator.join(names)


## Eine Zahl für die Anzeige: höchstens zwei Nachkommastellen, ohne überflüssige Nullen, mit Komma.
static func _number(value: float) -> String:
	var text := String.num(snappedf(value, 0.01), 2)
	if text.contains("."):
		text = text.rstrip("0").rstrip(".")
	return text.replace(".", ",")
