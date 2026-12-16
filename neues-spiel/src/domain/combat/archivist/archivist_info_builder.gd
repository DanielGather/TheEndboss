class_name ArchivistInfoBuilder
extends RefCounted
## Baut das Boss-Regeln-Fenster des Archivars (Regel 12): Runengeschoss, Runenfolge,
## Spiegelschild, Siegel, Zeichen, zerbrechende Arena, Korridor, Labyrinth, Dunkelheit, Phasen, Wut.
## Zahlen aus der `ArchivistGameplayConfig`, Sätze aus der `ArchivistUiConfig`.


static func build(gameplay: ArchivistGameplayConfig, texts: ArchivistUiConfig) -> DungeonInfoData:
	var info := DungeonInfoData.new()
	info.title = texts.title
	info.add_section(_build_bolt(gameplay, texts))
	info.add_section(_build_runes(gameplay, texts))
	info.add_section(_build_mirror(gameplay, texts))
	info.add_section(_build_seals(gameplay, texts))
	info.add_section(_build_sigil(gameplay, texts))
	info.add_section(_build_collapse(gameplay, texts))
	info.add_section(_build_corridor(gameplay, texts))
	info.add_section(_build_maze(gameplay, texts))
	info.add_section(_build_darkness(gameplay, texts))
	info.add_section(_build_phases(gameplay, texts))
	var enrage := InfoSection.create(texts.enrage_heading, InfoSection.Category.BOSS_STAGES)
	var timeline := gameplay.timeline
	var values := {
		"time": _clock(timeline.enrage_at_s), "warning": _number(timeline.enrage_warning_s)
	}
	enrage.add(InfoLine.create(texts.enrage_format.format(values), InfoLine.Tone.WORSE))
	info.add_section(enrage)
	info.add_section(_build_equipment(gameplay, texts))
	var colors := InfoSection.create(texts.colors_heading, InfoSection.Category.BOSS_ATTACKS)
	colors.add(InfoLine.create(texts.colors_text))
	info.add_section(colors)
	return info


static func _build_bolt(gameplay: ArchivistGameplayConfig, texts: ArchivistUiConfig) -> InfoSection:
	var section := InfoSection.create(texts.bolt_heading, InfoSection.Category.BOSS_ATTACKS)
	var first := gameplay.bolt.opening
	var values := {
		"count": first.count,
		"spread": _number(first.spread_deg),
		"damage": _number(first.damage),
	}
	section.add(InfoLine.create(texts.bolt_description_format.format(values)))
	for phase: ArchivistPhase.Phase in ArchivistPhase.Phase.values():
		var bolt := gameplay.bolt.get_for_phase(phase)
		if bolt == null or not bolt.enabled:
			continue
		var rhythm := {
			"section": texts.get_section_name(int(phase) as ArchivistSection.Section),
			"cooldown": _number(bolt.cooldown_s),
			"speed": _number(bolt.speed_px_per_sec),
		}
		section.add(InfoLine.create(texts.bolt_phase_format.format(rhythm)))
	return section


static func _build_runes(
	gameplay: ArchivistGameplayConfig, texts: ArchivistUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.rune_heading, InfoSection.Category.BOSS_ATTACKS)
	var runes := gameplay.rune_sequence
	var description := texts.rune_description_format.format({"gather": _number(runes.gather_s)})
	section.add(InfoLine.create(description, InfoLine.Tone.WORSE))
	var sections: Array[ArchivistSection.Section] = [
		ArchivistSection.Section.OPENING,
		ArchivistSection.Section.DECAY,
		ArchivistSection.Section.DARKNESS,
	]
	var reverse_chance := 0.0
	for index in runes.phases.size():
		var phase := runes.phases[index]
		reverse_chance = maxf(reverse_chance, phase.reverse_chance)
		var values := {
			"section": texts.get_section_name(sections[index]),
			"size": phase.grid_size,
			"length": phase.length,
			"gap": _number(phase.wave_gap_s),
		}
		section.add(InfoLine.create(texts.rune_phase_format.format(values)))
	var reverse := {"chance": _number(reverse_chance * 100.0)}
	section.add(InfoLine.create(texts.rune_reverse_format.format(reverse)))
	return section


static func _build_mirror(
	gameplay: ArchivistGameplayConfig, texts: ArchivistUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.mirror_heading, InfoSection.Category.BOSS_ATTACKS)
	var mirror := gameplay.mirror_shield
	var values := {
		"announce": _number(mirror.announce_s),
		"active": _number(mirror.active_s),
		"share": _number(mirror.reflect_hp_share * 100.0),
	}
	section.add(InfoLine.create(texts.mirror_description_format.format(values)))
	return section


static func _build_seals(
	gameplay: ArchivistGameplayConfig, texts: ArchivistUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.seal_heading, InfoSection.Category.BOSS_ATTACKS)
	var seals := gameplay.seals
	var values := {
		"count": seals.tiles.size(),
		"hits": seals.hits,
		"share": _number(seals.backlash_hp_share * 100.0),
		"limit": _number(gameplay.timeline.seals_limit_s),
	}
	var description := texts.seal_description_format.format(values)
	section.add(InfoLine.create(description, InfoLine.Tone.WORSE))
	return section


static func _build_sigil(
	gameplay: ArchivistGameplayConfig, texts: ArchivistUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.sigil_heading, InfoSection.Category.BOSS_ATTACKS)
	var sigil := gameplay.sigil
	var values := {
		"delay": _number(sigil.delay_s),
		"count": sigil.crystal_count,
		"window": _number(sigil.window_s),
		"hits": sigil.hits,
	}
	var description := texts.sigil_description_format.format(values)
	section.add(InfoLine.create(description, InfoLine.Tone.WORSE))
	return section


static func _build_collapse(
	gameplay: ArchivistGameplayConfig, texts: ArchivistUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.collapse_heading, InfoSection.Category.BOSS_ATTACKS)
	var collapse := gameplay.floor_collapse
	var values := {
		"interval": _number(collapse.interval_s),
		"count": collapse.plates_per_strike,
		"warning": _number(collapse.warning_s),
		"share": _number(collapse.fall_hp_share * 100.0),
		"rebuild": _number(collapse.rebuild_from_s),
		"plates": collapse.rebuild_plates,
	}
	section.add(InfoLine.create(texts.collapse_description_format.format(values)))
	return section


static func _build_corridor(
	gameplay: ArchivistGameplayConfig, texts: ArchivistUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.corridor_heading, InfoSection.Category.BOSS_ATTACKS)
	var corridor := gameplay.corridor
	var values := {
		"seconds": _number(gameplay.timeline.corridor_s),
		"void": _number(corridor.void_hp_share_per_s * 100.0),
		"share": _number(corridor.hit_hp_share * 100.0),
	}
	section.add(InfoLine.create(texts.corridor_description_format.format(values)))
	return section


static func _build_maze(gameplay: ArchivistGameplayConfig, texts: ArchivistUiConfig) -> InfoSection:
	var section := InfoSection.create(texts.maze_heading, InfoSection.Category.BOSS_ATTACKS)
	var values := {
		"delay": _number(gameplay.maze.beam_delay_s),
		"share": _number(gameplay.maze.beam_hp_share * 100.0),
		"limit": _number(gameplay.timeline.maze_limit_s),
	}
	var description := texts.maze_description_format.format(values)
	section.add(InfoLine.create(description, InfoLine.Tone.WORSE))
	return section


static func _build_darkness(
	gameplay: ArchivistGameplayConfig, texts: ArchivistUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.darkness_heading, InfoSection.Category.BOSS_ATTACKS)
	var darkness := gameplay.darkness
	var values := {
		"player": _number(darkness.player_light_radius),
		"boss": _number(darkness.boss_light_radius),
		"lantern": _number(darkness.lantern_light_radius),
		"count": darkness.lantern_tiles.size(),
		"burn": _number(darkness.burn_s),
		"cooldown": _number(darkness.cooldown_s),
	}
	section.add(InfoLine.create(texts.darkness_description_format.format(values)))
	return section


static func _build_phases(
	gameplay: ArchivistGameplayConfig, texts: ArchivistUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.phases_heading, InfoSection.Category.BOSS_STAGES)
	for phase: ArchivistPhase.Phase in [
		ArchivistPhase.Phase.OPENING, ArchivistPhase.Phase.DECAY, ArchivistPhase.Phase.DARKNESS
	]:
		var values := {
			"section": texts.get_section_name(int(phase) as ArchivistSection.Section),
			"start": _clock(gameplay.timeline.get_phase_start_s(phase)),
		}
		section.add(InfoLine.create(texts.phase_format.format(values)))
	var floors := {
		"first": _number(gameplay.life.phase_floors[0] * 100.0),
		"second": _number(gameplay.life.phase_floors[1] * 100.0),
	}
	section.add(InfoLine.create(texts.floor_format.format(floors)))
	section.add(InfoLine.create(texts.immune_rule_text))
	return section


static func _build_equipment(
	gameplay: ArchivistGameplayConfig, texts: ArchivistUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.equipment_heading, InfoSection.Category.BOSS_EQUIPMENT)
	var life := gameplay.life
	var strength := texts.fixed_strength_text
	if life.hp_scaling_share > 0.0 or life.damage_scaling_share > 0.0:
		strength = (
			texts
			. scaling_format
			. format(
				{
					"hp": _number(life.hp_scaling_share * 100.0),
					"damage": _number(life.damage_scaling_share * 100.0),
				}
			)
		)
	section.add(InfoLine.create(strength))
	section.add(InfoLine.create(texts.percent_rule_text))
	section.add(InfoLine.create(texts.lethal_rule_text, InfoLine.Tone.WORSE))
	section.add(InfoLine.create(texts.hits_rule_text))
	return section


static func _number(amount: float) -> String:
	var text := String.num(amount, 2)
	if text.contains("."):
		text = text.rstrip("0").rstrip(".")
	return text.replace(".", ",")


static func _clock(seconds: float) -> String:
	return "%d:%02d" % [floori(seconds / 60.0), roundi(seconds) % 60]
