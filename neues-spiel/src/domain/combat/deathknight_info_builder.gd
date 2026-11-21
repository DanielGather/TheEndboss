class_name DeathknightInfoBuilder
extends RefCounted
## Baut den Inhalt des Boss-Regeln-Fensters für den Deathknight (Regel 12, PRD Boss2_Deathknight):
## eine Seite „Angriffe“ mit Verfolgen und je einem Abschnitt für Sturmangriff, Todesgriff und
## Frostnova, eine Seite „Phasen“ mit den Phasen, Schild und Flächenzauber und der Heilung bei
## Fehlschuss. Reine Rechnung (Regel 5): Alle Zahlen kommen aus der `DeathknightConfig`, alle Sätze
## aus der `DeathknightInfoUiConfig`; eine ausgeschaltete Fähigkeit erscheint nicht.


## Der Inhalt für diese Werte des Deathknight.
static func build(config: DeathknightConfig, texts: DeathknightInfoUiConfig) -> DungeonInfoData:
	var data := DungeonInfoData.new()
	data.title = texts.title
	data.add_section(_build_chase(config, texts))
	if config.charge.enabled:
		data.add_section(_build_charge(config.charge, texts))
	if config.death_grip.enabled:
		data.add_section(_build_grip(config, texts))
	if config.frost_nova.enabled:
		data.add_section(_build_nova(config.frost_nova, texts))
	data.add_section(_build_phases(config, texts))
	data.add_section(_build_shield(config, texts))
	data.add_section(_build_miss_heal(config, texts))
	return data


static func _build_chase(config: DeathknightConfig, texts: DeathknightInfoUiConfig) -> InfoSection:
	var section := InfoSection.create(texts.chase_heading, InfoSection.Category.BOSS_ATTACKS)
	section.add(
		InfoLine.create(texts.chase_format.format({"speed": _number(config.movement.speed)}))
	)
	return section


static func _build_charge(
	config: DeathknightChargeConfig, texts: DeathknightInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.charge_heading, InfoSection.Category.BOSS_ATTACKS)
	var values := {
		"cooldown": _number(config.cooldown_s),
		"windup": _number(config.windup_s),
		"distance": _number(config.max_distance),
		"damage": _number(config.damage),
	}
	section.add(InfoLine.create(texts.charge_description_format.format(values)))
	section.add(InfoLine.create(texts.charge_damage_format.format(values), InfoLine.Tone.WORSE))
	if config.enrage_hp_ratio > 0.0:
		var enrage := {
			"enrage_pct": _number(config.enrage_hp_ratio * 100.0),
			"min": config.enrage_min_count,
			"max": config.enrage_max_count,
			"step": _number(config.enrage_speed_step * 100.0),
		}
		section.add(InfoLine.create(texts.charge_enrage_format.format(enrage), InfoLine.Tone.WORSE))
	section.add(_build_availability_line(config.min_phase, texts))
	return section


## Der Todesgriff mit der Fessel der Wut (deren Schwelle und Sturm kommen vom Sturmangriff).
static func _build_grip(config: DeathknightConfig, texts: DeathknightInfoUiConfig) -> InfoSection:
	var grip := config.death_grip
	var section := InfoSection.create(texts.grip_heading, InfoSection.Category.BOSS_ATTACKS)
	var values := {
		"cooldown": _number(grip.cooldown_s),
		"aim": _number(grip.aim_s),
		"pull": _number(grip.pull_speed),
		"min_pull": _number(grip.min_pull_s),
		"damage": _number(grip.damage_per_s),
		"chain_hp": _number(grip.chain_hp),
		"rage": _number(config.charge.enrage_hp_ratio * 100.0),
		"min": str(grip.root_min_chains),
		"max": str(grip.root_max_chains),
		"windup": _number(grip.root_charge_windup_s),
		"charge": _number(config.charge.damage),
		"root_hp": _number(grip.root_chain_hp),
	}
	section.add(InfoLine.create(texts.grip_description_format.format(values)))
	section.add(InfoLine.create(texts.grip_hit_format.format(values), InfoLine.Tone.WORSE))
	section.add(InfoLine.create(texts.grip_escape_text))
	if config.charge.enrage_hp_ratio > 0.0:
		section.add(InfoLine.create(texts.grip_rage_format.format(values), InfoLine.Tone.WORSE))
	section.add(_build_availability_line(grip.min_phase, texts))
	return section


static func _build_nova(config: FrostNovaConfig, texts: DeathknightInfoUiConfig) -> InfoSection:
	var section := InfoSection.create(texts.nova_heading, InfoSection.Category.BOSS_ATTACKS)
	var values := {
		"cooldown": _number(config.cooldown_s),
		"frozen": _number(config.frozen_share * 100.0),
		"warning": _number(config.warning_s),
		"percent": _number(config.damage_percent_of_max_hp),
		"hold": _number(config.hold_s),
	}
	section.add(InfoLine.create(texts.nova_format.format(values)))
	if config.bolt_count > 0:
		var bolts := {
			"count": str(config.bolt_count),
			"percent": _number(config.bolt_damage_percent_of_max_hp),
		}
		section.add(InfoLine.create(texts.nova_bolts_format.format(bolts)))
	section.add(_build_availability_line(config.min_phase, texts))
	return section


## Die Phasen: bis wann sie gehen und welche Fähigkeiten in ihnen kommen.
static func _build_phases(config: DeathknightConfig, texts: DeathknightInfoUiConfig) -> InfoSection:
	var section := InfoSection.create(texts.phases_heading, InfoSection.Category.BOSS_STAGES)
	(
		section
		. add(
			(
				InfoLine
				. create(
					(
						texts
						. phase_one_format
						. format(
							{
								"until_pct": _number(config.phase_two_hp_ratio * 100.0),
								"attacks": _list_attacks(config, BossPhase.Phase.ONE, texts),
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
						. phase_two_format
						. format(
							{
								"until_pct": _number(config.phase_three_hp_ratio * 100.0),
								"attacks": _list_attacks(config, BossPhase.Phase.TWO, texts),
							}
						)
					)
				)
			)
		)
	)
	section.add(
		InfoLine.create(
			texts.phase_three_format.format(
				{"attacks": _list_attacks(config, BossPhase.Phase.THREE, texts)}
			),
			InfoLine.Tone.WORSE
		)
	)
	return section


## Schild und Flächenzauber: wie viel das Schild abfängt, bei welchem Leben es wiederkommt und wie
## lange der Zauber dauert.
static func _build_shield(config: DeathknightConfig, texts: DeathknightInfoUiConfig) -> InfoSection:
	var section := InfoSection.create(texts.shield_heading, InfoSection.Category.BOSS_STAGES)
	var shield := config.shield
	section.add(InfoLine.create(texts.shield_format.format({"shield": _number(shield.max_shield)})))
	if shield.regen_mode == BossShieldConfig.RegenMode.AT_HP_PERCENT:
		var thresholds: PackedStringArray = []
		for percent in shield.regen_hp_percent_thresholds:
			thresholds.append(texts.threshold_format.format({"percent": _number(percent)}))
		section.add(
			InfoLine.create(
				texts.shield_regen_format.format(
					{"thresholds": texts.threshold_separator.join(thresholds)}
				)
			)
		)
	if config.area_cast.is_enabled:
		var cast_s := config.area_cast.cast_duration_ms / 1000.0
		section.add(
			InfoLine.create(
				texts.cast_format.format({"cast": _number(cast_s)}), InfoLine.Tone.WORSE
			)
		)
	return section


static func _build_miss_heal(
	config: DeathknightConfig, texts: DeathknightInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.miss_heal_heading, InfoSection.Category.BOSS_STAGES)
	section.add(
		InfoLine.create(
			texts.miss_heal_format.format({"percent": _number(config.miss_heal_percent_of_max_hp)})
		)
	)
	return section


## „Verfügbar: ab Phase 2“ (oder „von Anfang an“).
static func _build_availability_line(min_phase: int, texts: DeathknightInfoUiConfig) -> InfoLine:
	var availability := texts.availability_from_start_text
	if min_phase > 1:
		availability = texts.availability_from_phase_format.format({"min_phase": min_phase})
	return InfoLine.create(texts.availability_line_format.format({"availability": availability}))


## Die Namen der Fähigkeiten, die in dieser Phase kommen (Verfolgen immer), durch den Trenner
## getrennt.
static func _list_attacks(
	config: DeathknightConfig, phase: BossPhase.Phase, texts: DeathknightInfoUiConfig
) -> String:
	var names: PackedStringArray = [texts.chase_heading]
	if config.charge.is_available_in(phase):
		names.append(texts.charge_heading)
	if config.death_grip.is_available_in(phase):
		names.append(texts.grip_heading)
	if config.frost_nova.is_available_in(phase):
		names.append(texts.nova_heading)
	return texts.attack_separator.join(names)


## Eine Zahl für die Anzeige: höchstens zwei Nachkommastellen, ohne überflüssige Nullen, mit Komma.
static func _number(value: float) -> String:
	var text := String.num(snappedf(value, 0.01), 2)
	if text.contains("."):
		text = text.rstrip("0").rstrip(".")
	return text.replace(".", ",")
