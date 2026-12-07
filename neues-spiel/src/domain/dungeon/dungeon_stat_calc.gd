class_name DungeonStatCalc
extends RefCounted
## Die Werte des Charakters im Dungeon (PRD Fähigkeiten-Upgrades 10.1): Ausrüstungsboni zählen mit
## ihrem Gewicht (`DungeonStatWeights`), die Basiswerte immer voll. Reine Rechnung (Regel 5); der
## gespeicherte Charakter bleibt unverändert.


## Die Endwerte im Dungeon: je Wert `Basis + (Wert mit Ausrüstung - Basis) mal Gewicht`, begrenzt
## auf Minimum und Maximum des Werts aus der `CharacterConfig`. `base_stats` sind die Endwerte ohne
## Ausrüstung; weicht die Basis der Figur davon ab (Angriffsschaden ihres Stabs), zählt die
## Abweichung voll. Die Aufschlüsselung behält die Basis und gewichtet den Ausrüstungsbonus. Ein
## Prozent-Bonus (Passivbaum) wirkt danach voll auf den gewichteten Wert.
static func apply_weights(
	base_stats: FinalStats,
	final_stats: FinalStats,
	weights: DungeonStatWeights,
	character_config: CharacterConfig
) -> FinalStats:
	var dungeon_stats := FinalStats.new()
	for definition in Stats.get_definitions():
		var reference := base_stats.get_breakdown(definition.key)
		var full := final_stats.get_breakdown(definition.key)
		# Der Grundwert des Stabs zählt wie die Basis immer voll, gewichtet wird nur, was
		# Ausrüstung und Passivbaum darauf legen.
		var base_total := reference.total + (full.base - reference.base)
		var weight := weights.get_weight(definition.key)
		var stat_range := character_config.get_range(definition.key)
		# Gewichtet wird nur der flache Bonus; Prozent-Boni des Passivbaums (Glaskanone: -40 %
		# Leben) wirken immer voll (Wunsch von Daniel vom 15.11.2026).
		var flat_total := clampf(
			full.base + full.flat_bonus, stat_range.min_value, stat_range.max_value
		)
		var weighted_total := (
			(base_total + (flat_total - base_total) * weight) * (1.0 + full.percent_bonus)
		)
		if definition.key == Stats.StatKey.ATTACK_DAMAGE:
			# Prozente auf den Stab (PRD Schadensrechnung wie in PoE): gewichtet die Prozente.
			weighted_total = StatCalculator.combine(
				definition.key, base_total, full.flat_bonus * weight, full.percent_bonus
			)
		var clamped_total := clampf(weighted_total, stat_range.min_value, stat_range.max_value)
		dungeon_stats.set_breakdown(
			definition.key,
			StatBreakdown.create(
				full.base,
				full.flat_bonus * weight,
				full.percent_bonus,
				clamped_total,
				0.0,
				full.passive_bonus * weight
			)
		)
	return dungeon_stats


## Die Endwerte des Charakters im Dungeon aus seinen Endwerten (`final_stats`): die Basiswerte ohne
## Ausrüstung kommen aus den Inhalten. Eine Stelle für den Lauf, die Auswahl und die Bewertung.
## Mit `dungeon` gelten die Überschreibungen der Gewichtung dieses Dungeons und dieser Stufe,
## ohne die globale Gewichtung.
static func compute_dungeon_stats(
	final_stats: FinalStats, game_content: GameContent, dungeon: DungeonDef = null, tier: int = 1
) -> FinalStats:
	var weights := game_content.dungeon.stat_weights
	if dungeon != null:
		weights = game_content.dungeon.create_resolver().resolve(dungeon, null, tier).stat_weights
	return apply_weights(
		CharacterStats.compute_final_stats([], game_content),
		final_stats,
		weights,
		game_content.character_config
	)
