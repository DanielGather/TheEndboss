class_name SoulShepherdInfoBuilder
extends RefCounted
## Baut das Boss-Regeln-Fenster des Seelenhirten (Regel 12, PRD Boss3_Seelenhirte, Abschnitt 10):
## „Angriffe“ (Knochenspeer, Grabfeld, Knochengefängnis, Seelenflut), „Adds und Ziele“ (Regel für
## Feuerbälle, Opferseele, Seelenhunger, Seelenanker, Schildträger), „Phasen“ (Phasen, Seelenernte,
## Berserker). Die Seite „Ausrüstung“ (die Regeln der Skalierung und die Faktoren dieses Kampfes aus
## dem Profil der Figur) steht seit dem 20.11.2026 im „i“ der Boss-Auswahl (Wunsch von Daniel:
## Kampf-Regeln nur Mechaniken); `BossTierInfoBuilder` hängt sie mit `add_equipment` an. Reine
## Rechnung (Regel 5): Zahlen aus der `SoulShepherdGameplayConfig`, Sätze aus der
## `SoulShepherdUiConfig`; eine ausgeschaltete Mechanik erscheint nicht.

const ATTACKS := InfoSection.Category.BOSS_ATTACKS
const ADDS := InfoSection.Category.BOSS_ADDS
const STAGES := InfoSection.Category.BOSS_STAGES
const EQUIPMENT := InfoSection.Category.BOSS_EQUIPMENT


## Der Inhalt für diese Werte.
static func build(
	gameplay: SoulShepherdGameplayConfig, texts: SoulShepherdUiConfig
) -> DungeonInfoData:
	var data := DungeonInfoData.new()
	data.title = texts.title
	data.add_section(_build_spear(gameplay.bone_spear, texts))
	if gameplay.grave_field.enabled:
		data.add_section(_build_grave(gameplay.grave_field, texts))
	if gameplay.bone_cage.enabled:
		data.add_section(_build_cage(gameplay.bone_cage, texts))
	if gameplay.soul_flood.enabled:
		data.add_section(_build_flood(gameplay, texts))
	data.add_section(
		_section(
			texts.targets_heading,
			ADDS,
			[InfoLine.create(texts.targets_text), InfoLine.create(texts.targets_no_miss_heal_text)]
		)
	)
	if gameplay.sacrifice_soul.enabled:
		data.add_section(_build_soul(gameplay.sacrifice_soul, texts))
	if gameplay.soul_hunger.enabled:
		data.add_section(_build_hunger(gameplay.soul_hunger, texts))
	if gameplay.soul_harvest.enabled:
		data.add_section(_build_anchor(gameplay.soul_harvest, texts))
	if gameplay.shield_bearer.enabled:
		data.add_section(_build_bearer(gameplay.shield_bearer, texts))
	data.add_section(_build_phases(gameplay, texts))
	if gameplay.soul_harvest.enabled:
		data.add_section(_build_harvest(gameplay, texts))
	if gameplay.berserk.enabled:
		data.add_section(_build_berserk(gameplay.berserk, texts))
	return data


static func _build_spear(
	spears: Array[WarlockArcaneOrbConfig], texts: SoulShepherdUiConfig
) -> InfoSection:
	var lines: Array[InfoLine] = [InfoLine.create(texts.spear_description)]
	for index in spears.size():
		var spear := spears[index]
		if not spear.enabled:
			continue
		var values := {
			"phase": index + 1,
			"count": spear.count,
			"spread": _number(spear.spread_deg),
			"cooldown": _number(spear.cooldown_s),
		}
		lines.append(_line(texts.spear_phase_format, values))
	var first := spears[0]
	var damage := {"damage": _number(first.damage), "speed": _number(first.speed_px_per_sec)}
	lines.append(_line(texts.spear_damage_format, damage))
	return _section(texts.spear_heading, ATTACKS, lines)


static func _build_grave(config: GraveFieldConfig, texts: SoulShepherdUiConfig) -> InfoSection:
	var zone := {
		"radius": _number(config.radius),
		"warning": _number(config.warning_s),
		"active": _number(config.active_s),
	}
	var damage := {"damage": _number(config.damage), "max_zones": config.max_zones}
	var lines: Array[InfoLine] = [
		_line(texts.grave_description_format, zone),
		_line(texts.grave_damage_format, damage),
		_rhythm(config.cooldown_s_by_phase, texts),
		_line(texts.grave_harvest_format, {"cooldown": _number(config.cooldown_s_in_harvest)}),
	]
	if config.pauses_while_player_caged:
		lines.append(InfoLine.create(texts.grave_cage_text, InfoLine.Tone.BETTER))
	return _section(texts.grave_heading, ATTACKS, lines)


static func _build_cage(config: BoneCageConfig, texts: SoulShepherdUiConfig) -> InfoSection:
	var cast := {"cast": _number(config.cast_s), "radius": _number(config.radius)}
	var blast := {
		"fuse": _number(config.fuse_s),
		"damage": _number(config.blast_damage),
		"blast_radius": _number(config.blast_radius),
	}
	var lines: Array[InfoLine] = [
		_line(texts.cage_description_format, cast),
		_line(texts.cage_blast_format, blast, InfoLine.Tone.WORSE),
		_line(texts.cage_escape_format, {"hp": _number(config.hp)}),
		_rhythm(config.cooldown_s_by_phase, texts),
	]
	return _section(texts.cage_heading, ATTACKS, lines)


static func _build_flood(
	gameplay: SoulShepherdGameplayConfig, texts: SoulShepherdUiConfig
) -> InfoSection:
	var config := gameplay.soul_flood
	var wall := {
		"telegraph": _number(config.telegraph_s),
		"width": _number(config.width_px),
		"speed": _number(config.speed_px_per_sec),
	}
	var phases: Array[float] = []
	for phase in 3:
		phases.append(config.cooldown_s if phase + 1 >= config.min_phase else 0.0)
	var lines: Array[InfoLine] = [
		_line(texts.flood_description_format, wall),
		_line(texts.flood_damage_format, {"damage": _number(config.damage)}),
		_rhythm(phases, texts),
	]
	var gap_s := gameplay.min_gap_between_big_mechanics_s
	if gap_s > 0.0 and gameplay.bone_cage.enabled:
		lines.append(_line(texts.flood_gap_format, {"gap": _number(gap_s)}))
	return _section(texts.flood_heading, ATTACKS, lines)


static func _build_soul(config: SacrificeSoulConfig, texts: SoulShepherdUiConfig) -> InfoSection:
	var portal := {
		"portal": _number(config.portal_s),
		"distance": _number(config.min_spawn_distance),
		"speed": _number(config.speed),
	}
	var arrival := {"hp": _number(config.hp), "heal": _number(config.heal_percent_of_max_hp)}
	var lines: Array[InfoLine] = [
		_line(texts.soul_description_format, portal),
		_line(texts.soul_arrival_format, arrival, InfoLine.Tone.WORSE),
		_line(texts.soul_first_format, {"first": _number(config.first_spawn_s)}),
		_rhythm(config.cooldown_s_by_phase, texts),
	]
	if config.pair_in_phase_three:
		lines.append(_line(texts.soul_pair_format, {"delay": _number(config.pair_delay_s)}))
	return _section(texts.soul_heading, ADDS, lines)


static func _build_hunger(config: SoulHungerConfig, texts: SoulShepherdUiConfig) -> InfoSection:
	var values := {
		"factor": _number(config.cooldown_multiplier_per_stack),
		"bonus": _number(config.spear_speed_bonus_per_stack * 100.0),
		"max_stacks": config.max_stacks,
	}
	var lines: Array[InfoLine] = [_line(texts.hunger_format, values, InfoLine.Tone.WORSE)]
	return _section(texts.hunger_heading, ADDS, lines)


static func _build_anchor(config: SoulHarvestConfig, texts: SoulShepherdUiConfig) -> InfoSection:
	var focus := {"hp": _number(config.anchor_hp), "regen": _number(config.anchor_regen_delay_s)}
	var bolt := {
		"cooldown": _number(config.anchor_bolt.cooldown_s),
		"damage": _number(config.anchor_bolt.damage),
	}
	var lines: Array[InfoLine] = [
		_line(texts.anchor_focus_format, focus),
		_line(texts.anchor_bolt_format, bolt),
	]
	return _section(texts.anchor_heading, ADDS, lines)


static func _build_bearer(config: ShieldBearerConfig, texts: SoulShepherdUiConfig) -> InfoSection:
	var arrival := {
		"warning": _number(config.spawn_warning_s),
		"guard": _number(config.guard_distance_from_boss),
	}
	var phases: Array[String] = []
	for index in config.cooldown_s_by_phase.size():
		var cooldown_s := config.cooldown_s_by_phase[index]
		if cooldown_s <= 0.0:
			continue
		var values := {
			"phase": index + 1,
			"cooldown": _number(cooldown_s),
			"max": config.max_alive_by_phase[index],
		}
		phases.append(texts.bearer_phase_format.format(values))
	var lines: Array[InfoLine] = [
		_line(texts.bearer_description_format, arrival),
		_line(
			texts.bearer_stats_format, {"hp": _number(config.hp), "speed": _number(config.speed)}
		),
		_line(texts.rhythm_format, {"phases": texts.phase_separator.join(phases)}),
	]
	return _section(texts.bearer_heading, ADDS, lines)


static func _build_phases(
	gameplay: SoulShepherdGameplayConfig, texts: SoulShepherdUiConfig
) -> InfoSection:
	var values := _threshold_values(gameplay)
	var lines: Array[InfoLine] = [
		_line(texts.phase_one_format, values),
		_line(texts.phase_two_format, values),
		_line(texts.phase_three_format, values, InfoLine.Tone.WORSE),
		_line(texts.boss_hp_format, {"max_hp": _number(gameplay.max_hp)}),
	]
	return _section(texts.phases_heading, STAGES, lines)


static func _build_harvest(
	gameplay: SoulShepherdGameplayConfig, texts: SoulShepherdUiConfig
) -> InfoSection:
	var config := gameplay.soul_harvest
	var lines: Array[InfoLine] = [
		_line(texts.harvest_description_format, _threshold_values(gameplay))
	]
	for index in config.cast_s.size():
		var values := {
			"number": texts.harvest_numbers[index],
			"count": config.anchor_count[index],
			"cast": _number(config.cast_s[index]),
		}
		lines.append(_line(texts.harvest_round_format, values))
	lines.append(InfoLine.create(texts.harvest_lethal_text, InfoLine.Tone.WORSE))
	if config.flood_in_second_harvest and gameplay.soul_flood.enabled:
		var flood := {"percent": _number(config.flood_at_cast_fraction * 100.0)}
		lines.append(_line(texts.harvest_flood_format, flood, InfoLine.Tone.WORSE))
	var exhausted := {
		"exhausted": _number(config.exhausted_s),
		"bonus": _number((config.exhausted_damage_taken_multiplier - 1.0) * 100.0),
	}
	lines.append(_line(texts.harvest_exhausted_format, exhausted, InfoLine.Tone.BETTER))
	return _section(texts.harvest_heading, STAGES, lines)


static func _build_berserk(config: BerserkConfig, texts: SoulShepherdUiConfig) -> InfoSection:
	var values := {
		"after": _number(config.berserk_after_s),
		"minutes": _number(config.berserk_after_s / 60.0),
		"cast": _number(config.cast_s),
	}
	var lines: Array[InfoLine] = [_line(texts.berserk_format, values, InfoLine.Tone.WORSE)]
	return _section(texts.berserk_heading, STAGES, lines)


## Die Seite „Ausrüstung“: die Regeln der Skalierung (Ziele, Mechaniken, Heilung) und die Faktoren
## dieses Kampfes mit dem Profil der Figur (für das „i“ der Boss-Auswahl).
static func add_equipment(
	data: DungeonInfoData,
	scaling: SoulShepherdScalingConfig,
	profile: PlayerCombatProfile,
	texts: SoulShepherdUiConfig
) -> void:
	var fight := {"hp_factor": "1", "damage_factor": "1", "healing": "100"}
	if not scaling.enabled:
		data.add_section(
			_section(texts.scaling_heading, EQUIPMENT, [InfoLine.create(texts.scaling_off_text)])
		)
		data.add_section(
			_section(texts.fight_heading, EQUIPMENT, [_line(texts.fight_format, fight)])
		)
		return
	var target_share := {"share": _number(scaling.target_hp_scaling_share * 100.0)}
	var damage_share := {"share": _number(scaling.damage_scaling_share * 100.0)}
	(
		data
		. add_section(
			_section(
				texts.scaling_heading,
				EQUIPMENT,
				[
					_line(texts.scaling_targets_format, target_share),
					_line(texts.scaling_damage_format, damage_share),
				]
			)
		)
	)
	var burn := {
		"seconds": _number(scaling.soulburn_s),
		"percent": _number(scaling.soulburn_healing_multiplier * 100.0),
	}
	(
		data
		. add_section(
			_section(
				texts.healing_heading,
				EQUIPMENT,
				[
					_line(
						texts.healing_cold_format,
						{"percent": _number(scaling.healing_multiplier * 100.0)}
					),
					_line(texts.healing_burn_format, burn),
				]
			)
		)
	)
	fight["hp_factor"] = _number(
		EncounterScaling.scale_target_hp(1.0, profile, scaling.target_hp_scaling_share)
	)
	fight["damage_factor"] = _number(
		EncounterScaling.scale_damage(1.0, profile, scaling.damage_scaling_share)
	)
	fight["healing"] = _number(scaling.healing_multiplier * 100.0)
	data.add_section(_section(texts.fight_heading, EQUIPMENT, [_line(texts.fight_format, fight)]))


## „Takt: Phase 1: alle 30 s · Phase 2: …“; Phasen mit 0 (nicht verfügbar) fehlen.
static func _rhythm(cooldowns_s: Array[float], texts: SoulShepherdUiConfig) -> InfoLine:
	var phases: Array[String] = []
	for index in cooldowns_s.size():
		if cooldowns_s[index] <= 0.0:
			continue
		var values := {"phase": index + 1, "cooldown": _number(cooldowns_s[index])}
		phases.append(texts.phase_cooldown_format.format(values))
	return _line(texts.rhythm_format, {"phases": texts.phase_separator.join(phases)})


static func _threshold_values(gameplay: SoulShepherdGameplayConfig) -> Dictionary:
	return {
		"harvest_one": _number(gameplay.harvest_one_hp_ratio * 100.0),
		"harvest_two": _number(gameplay.harvest_two_hp_ratio * 100.0),
	}


static func _section(
	heading: String, category: InfoSection.Category, lines: Array[InfoLine]
) -> InfoSection:
	var section := InfoSection.create(heading, category)
	for line in lines:
		section.add(line)
	return section


static func _line(
	template: String, values: Dictionary, tone: InfoLine.Tone = InfoLine.Tone.NORMAL
) -> InfoLine:
	return InfoLine.create(template.format(values), tone)


## Eine Zahl für die Anzeige: höchstens zwei Nachkommastellen, ohne überflüssige Nullen, mit Komma.
static func _number(value: float) -> String:
	var text := String.num(snappedf(value, 0.01), 2)
	if text.contains("."):
		text = text.rstrip("0").rstrip(".")
	return text.replace(".", ",")
