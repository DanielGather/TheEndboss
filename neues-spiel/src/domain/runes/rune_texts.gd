class_name RuneTexts
extends RefCounted
## Was Runen und Stäbe dem Spieler über sich sagen (PRD Stäbe/Runen/Passivbaum 5.7): die Wirkung
## einer Rune je Stufe mit ihrem Preis, die Zeilen der Infokästen, der Satz, was der Stab gerade
## tut, und die Punkte der Runenplätze im Raster. Die Zahlen kommen aus den Runen, die Wortlaute aus
## der `RuneUiConfig`. Reine Funktionen (Regel 5).

const PERCENT: float = 100.0
const MS_PER_SECOND: float = 1000.0
## Farbe eines freien Runenplatzes in `build_pip_colors` (durchsichtig, wie bei den Sockeln).
const FREE_SLOT: Color = Color(0.0, 0.0, 0.0, 0.0)


## Die Wirkung dieser Rune auf dieser Stufe und dahinter ihr Preis, z. B. „+2 Geschosse im Fächer ·
## Preis: −30 % Schaden“. Die ersten Runen (Geschosse, Durchschlag, Explosion, Tempo, Schaden,
## Abklingzeit) beschreibt die `RuneUiConfig`, alle anderen ihr Effekt selbst (`describe_strength`,
## wie auf den Karten). `bonus` ist der Zusatzbonus einer verderbten Rune (`null` = keiner); mit
## Entfesselt steht die Wirkung ohne Abzüge da und statt des Preises, dass er entfällt.
static func describe_level(
	rune: SupportRuneDef, level: int, ui: RuneUiConfig, bonus: CorruptionBonusDef = null
) -> String:
	var is_unleashed := bonus != null and bonus.removes_rune_price()
	var effect := rune.get_effect(level)
	if is_unleashed:
		effect = effect.without_price()
	var parts: PackedStringArray = []
	if _is_classic(effect):
		parts = _describe_classic(effect, ui)
	else:
		parts.append(effect.describe_strength(UpgradeStrengthTexts.new()))
	var price := describe_price(rune, level, ui)
	if not price.is_empty() and is_unleashed:
		parts.append(ui.waived_price_format.format({"bonus": bonus.display_name}))
	elif not price.is_empty():
		parts.append(ui.price_format.format({"price": price}))
	return ui.part_separator.join(parts)


## Hat der Effekt nur Teile, die `_describe_classic` kennt? Genau diese Klassen, keine Unterklassen
## (Kalte Präzision ist ein Schadensbonus mit eigener Regel).
static func _is_classic(effect: AbilityUpgradeEffect) -> bool:
	var combined := effect as CombinedUpgradeEffect
	if combined != null:
		for part in combined.effects:
			if not _is_classic(part):
				return false
		return true
	var classic_scripts: Array[Script] = [
		AdditionalProjectilesEffect,
		DirectionalRingEffect,
		PiercingEffect,
		ExplosionOnImpactEffect,
		ProjectileSpeedBonusEffect,
		DamageBonusEffect,
		CooldownReductionEffect,
	]
	return classic_scripts.has(effect.get_script())


## Die Teile der Wirkung der ersten Runen aus ihrer Summe (Wortlaute aus der `RuneUiConfig`).
static func _describe_classic(effect: AbilityUpgradeEffect, ui: RuneUiConfig) -> PackedStringArray:
	var effects: Array[AbilityUpgradeEffect] = [effect]
	var tally := AbilityEffectTally.from_effects(effects)
	var parts: PackedStringArray = []
	var fan_count := tally.extra_projectile_count
	var ring_count := AbilityStats.build_projectile_plans(tally).size() - 1 - fan_count
	if fan_count > 0:
		parts.append(ui.fan_format.format({"count": str(fan_count)}))
	if ring_count > 0:
		parts.append(ui.ring_format.format({"count": str(ring_count)}))
	if tally.pierce_hit_limit == 1:
		parts.append(ui.pierce_one_text)
	elif tally.pierce_hit_limit > 1:
		parts.append(ui.pierce_many_format.format({"count": str(tally.pierce_hit_limit)}))
	if tally.explosion_radius_px > 0.0:
		(
			parts
			. append(
				(
					ui
					. explosion_format
					. format(
						{
							"radius": format_number(tally.explosion_radius_px),
							"percent": format_number(tally.explosion_damage_multiplier * PERCENT),
						}
					)
				)
			)
		)
	if tally.projectile_speed_bonus_percent > 0.0:
		parts.append(
			ui.speed_format.format({"percent": format_number(tally.projectile_speed_bonus_percent)})
		)
	if tally.damage_bonus_percent > 0.0:
		parts.append(
			ui.damage_bonus_format.format({"percent": format_number(tally.damage_bonus_percent)})
		)
	if tally.cooldown_multiplier < 1.0:
		parts.append(
			ui.cooldown_reduction_format.format(
				{"percent": format_number((1.0 - tally.cooldown_multiplier) * PERCENT)}
			)
		)
	return parts


## Der Preis dieser Rune auf dieser Stufe (weniger Schaden, längere Abklingzeit); leer ohne Preis.
static func describe_price(rune: SupportRuneDef, level: int, ui: RuneUiConfig) -> String:
	var prices: PackedStringArray = []
	if rune.get_damage_cost_percent(level) > 0.0:
		prices.append(
			ui.damage_penalty_format.format(
				{"percent": format_number(rune.get_damage_cost_percent(level))}
			)
		)
	if rune.get_cooldown_cost_percent(level) > 0.0:
		prices.append(
			ui.cooldown_cost_format.format(
				{"percent": format_number(rune.get_cooldown_cost_percent(level))}
			)
		)
	return ui.price_separator.join(prices)


## Passt diese Unterstützungs-Rune zu dieser Fertigkeit (dieselbe Prüfung wie `StaffLoadout.build`)?
static func fits_skill(
	rune: SupportRuneDef, skill: SkillRuneDef, game_content: GameContent
) -> bool:
	var tags: int = game_content.dungeon.abilities.get_ability_tags().get(skill.ability_id, 0)
	return rune.fits_tags(tags)


## Der Hinweis, dass diese Rune mit dieser Fertigkeit nicht wirkt, z. B. „Wirkt nicht mit
## Kettenblitz (braucht Projektil)“ (PRD Kettenblitz/Pulsschlag 4.4).
static func describe_not_fitting(
	rune: SupportRuneDef, skill: SkillRuneDef, ui: RuneUiConfig
) -> String:
	return ui.inactive_format.format(
		{"skill": skill.display_name, "tags": ui.describe_tags(rune.required_tags)}
	)


## Die Zeilen im Infokasten einer Rune im Lager: ihre Art, bei einer Unterstützungs-Rune jede Stufe
## (die eigene markiert) und der Hinweis zum Stab und zum Verschmelzen. Mit `skill` (der
## Fertigkeit des Stabs im aktiven Raster) steht unter der Art, wenn die Rune mit ihr nicht wirkt.
static func build_item_lines(
	item: RuneItemDef, game_content: GameContent, ui: RuneUiConfig, skill: SkillRuneDef = null
) -> Array[String]:
	var lines: Array[String] = []
	if item.is_skill_rune():
		lines.append(ui.skill_kind_text)
		lines.append(item.skill_rune.description)
		return lines
	var rune := item.support_rune
	lines.append(_describe_support_kind(rune, ui))
	if skill != null and not fits_skill(rune, skill, game_content):
		lines.append(describe_not_fitting(rune, skill, ui))
	var config := game_content.runes.config
	for level in range(1, config.max_level + 1):
		var line := ui.level_line_format.format(
			{"level": str(level), "text": describe_level(rune, level, ui)}
		)
		lines.append(ui.own_level_mark + line if level == item.level else line)
	lines.append(ui.item_hint_format.format({"count": str(config.runes_per_merge)}))
	return lines


## Die Zeilen im Infokasten einer Auslöser-Rune im Lager (PRD Zauber, Auslöser, Runenwörter 5.3):
## ihre Art, ihre Beschreibung, jede Stufe (die eigene markiert) und der Hinweis zum Verschmelzen.
static func build_trigger_item_lines(
	item: TriggerRuneItemDef, game_content: GameContent, ui: RuneUiConfig
) -> Array[String]:
	var lines: Array[String] = [ui.trigger_kind_text, item.trigger_rune.description]
	var config := game_content.runes.config
	for level in range(1, item.trigger_rune.lockout_ms_by_level.size() + 1):
		var line := ui.level_line_format.format(
			{"level": str(level), "text": item.trigger_rune.describe_level(level)}
		)
		lines.append(ui.own_level_mark + line if level == item.level else line)
	lines.append(ui.item_hint_format.format({"count": str(config.runes_per_merge)}))
	return lines


## Die Zeilen im Infokasten einer verderbten Rune (PRD Barriere/Schwarzglut/Verderben 6.6): wozu sie
## passt und ihre Wirkung auf ihrer Stufe (ein Einzelstück verschmilzt nicht, deshalb nur diese).
static func build_corrupted_item_lines(
	item: CorruptedRuneItemDef, ui: RuneUiConfig, bonus: CorruptionBonusDef = null
) -> Array[String]:
	return [
		_describe_support_kind(item.support_rune, ui),
		(
			ui
			. level_line_format
			. format(
				{
					"level": str(item.level),
					"text": describe_level(item.support_rune, item.level, ui, bonus),
				}
			)
		),
	]


## Was der Zusatzbonus einer verderbten Rune genau tut (Infokasten mit Alt, Runen-Fenster), z. B.
## „Entfesselt: Die Rune hat keinen Preis mehr …“; bei Entfesselt dahinter der Preis, den diese
## Rune auf dieser Stufe sonst hätte. Leer ohne Bonus.
static func build_corrupted_detail_lines(
	rune: SupportRuneDef, level: int, bonus: CorruptionBonusDef, game_content: GameContent
) -> Array[String]:
	if bonus == null:
		return [] as Array[String]
	var corruption := game_content.runes.corruption
	var lines: Array[String] = [
		corruption.bonus_detail_format.format(
			{"bonus": bonus.display_name, "text": bonus.describe()}
		)
	]
	var price := describe_price(rune, level, game_content.runes.ui)
	if bonus.removes_rune_price() and not price.is_empty():
		lines.append(corruption.waived_price_detail_format.format({"price": price}))
	return lines


## Der Name einer verderbten Rune: der des Items, mit Zusatzbonus nach
## `RuneCorruptionConfig.bonus_name_format` („Verderbte Rune: Durchbohren (Stufe 4) – Entfesselt“).
## `piece` sind die Daten des Stücks (`null` = ohne Bonus).
static func describe_corrupted_name(
	item: CorruptedRuneItemDef, piece: CorruptedRune, game_content: GameContent
) -> String:
	var bonus := find_bonus(piece, game_content)
	if bonus == null:
		return item.display_name
	return game_content.runes.corruption.bonus_name_format.format(
		{"name": item.display_name, "bonus": bonus.display_name}
	)


## Der Hinweis, dass Gebändigte Glut (Runenmeister, `staff_rules`) den Nachteil des zweischneidigen
## Zusatzbonus `bonus` aufhebt; leer ohne Bonus, bei einem gewöhnlichen Bonus oder ohne die Regel.
static func describe_tamed_hint(
	bonus: CorruptionBonusDef, staff_rules: StaffRuneRules, ui: RuneUiConfig
) -> String:
	if bonus == null or not bonus.is_double_edged:
		return ""
	if staff_rules == null or not staff_rules.tames_corruption:
		return ""
	return ui.tamed_bonus_hint_format.format({"bonus": bonus.display_name})


## Der Zusatzbonus dieses Stücks, oder `null` (kein Stück, kein Bonus oder unbekannt).
static func find_bonus(piece: CorruptedRune, game_content: GameContent) -> CorruptionBonusDef:
	var corruption := game_content.runes.corruption
	if piece == null or not piece.has_bonus() or corruption == null:
		return null
	return corruption.get_bonus(piece.bonus_id)


static func _describe_support_kind(rune: SupportRuneDef, ui: RuneUiConfig) -> String:
	if rune.required_tags == 0:
		return ui.support_kind_any_text
	return ui.support_kind_format.format({"tags": ui.describe_tags(rune.required_tags)})


## Der Satz, was der Stab gerade tut: Geschosse, Durchschlag, Abklingzeit. `stats` sind die
## effektiven Werte der Fertigkeit mit den Effekten des Aufbaus. Ohne `has_projectiles`
## (Kettenblitz, Pulsschlag) fehlen Geschosse und Durchschlag.
static func describe_summary(
	loadout: StaffLoadout, stats: EffectiveAbilityStats, ui: RuneUiConfig, has_projectiles := true
) -> String:
	var parts: PackedStringArray = []
	if has_projectiles and stats.projectiles.size() == 1:
		parts.append(ui.projectiles_one_text)
	elif has_projectiles:
		parts.append(ui.projectiles_many_format.format({"count": str(stats.projectiles.size())}))
	if has_projectiles and stats.pierce_hit_limit > 0:
		parts.append(ui.summary_pierce_format.format({"count": str(stats.pierce_hit_limit)}))
	var seconds := ("%.2f" % (stats.cooldown_ms / MS_PER_SECOND)).replace(".", ",")
	parts.append(ui.summary_cooldown_format.format({"seconds": seconds}))
	return ui.summary_format.format(
		{"skill": loadout.skill_rune.display_name, "parts": ui.summary_separator.join(parts)}
	)


## Wie sich der Schaden pro Sekunde durch die Runen gegenüber dem leeren Stab ändert (die
## gemessenen Faktoren der wirkenden Runen); leer ohne wirkende Rune.
static func describe_dps_change(loadout: StaffLoadout, ui: RuneUiConfig) -> String:
	var active_runes := loadout.get_active_runes()
	if active_runes.is_empty():
		return ""
	var factor := 1.0
	for loadout_rune in active_runes:
		factor *= loadout_rune.rune.get_power_dps_factor(loadout_rune.level)
	var percent := roundi((factor - 1.0) * PERCENT)
	return ui.dps_change_format.format(
		{"sign": "+" if percent >= 0 else "−", "percent": str(absi(percent))}
	)


## Die Zeilen im Infokasten eines Stabs: sein Angriffsschaden, seine Runenplätze, die
## Fertigkeits-Rune und was in den
## Plätzen der Unterstützungs-Runen steckt. Die Eigenschaft steht in eigener Farbe darüber
## (`StaffTexts.describe_trait`). `staff_rune_rules`: die Regeln der Figur am Stab (`null` =
## keine; Fünfter Platz, Gebändigte Glut).
static func build_staff_lines(
	staff: StaffItemDef,
	quality: ItemQuality.Tier,
	rune_set: StaffRuneSet,
	game_content: GameContent,
	ui: RuneUiConfig,
	instance_id: String = "",
	corrupted_runes: CorruptedRunes = null,
	staff_rune_rules: StaffRuneRules = null
) -> Array[String]:
	var catalog := game_content.runes
	var slot_count := StaffRules.support_slot_count_for(
		staff,
		quality,
		game_content.staff_config,
		instance_id,
		StaffRuneRules.get_extra_slots(staff_rune_rules)
	)
	var levels := StaffLoadout.derive_slot_levels(
		staff, slot_count, rune_set, catalog, corrupted_runes, staff_rune_rules
	)
	var blocked := VoraciousSlots.get_blocked_slots(
		rune_set, corrupted_runes, catalog, staff_rune_rules
	)
	var lines: Array[String] = [
		StaffTexts.describe_damage(
			staff, game_content.staff_config, game_content.quality_config.get_stat_factor(quality)
		),
		StaffTexts.format_slots(slot_count, game_content.staff_config),
	]
	var skill := catalog.get_skill_rune(rune_set.skill_rune_id)
	if skill == null:
		lines.append(ui.staff_no_skill_text)
	else:
		lines.append(ui.staff_skill_format.format({"name": skill.display_name}))
	var slots: PackedStringArray = []
	for slot_index in slot_count:
		var socketed := rune_set.get_support(slot_index)
		var rune := catalog.get_support_rune(socketed.rune_id) if socketed != null else null
		if rune == null:
			slots.append(ui.slot_blocked_text if blocked.has(slot_index) else ui.slot_free_text)
			continue
		var effective := levels[slot_index].effective_level
		var slot_format := (
			ui.slot_filled_format if effective == socketed.level else ui.slot_boosted_format
		)
		(
			slots
			. append(
				(
					slot_format
					. format(
						{
							"name": rune.display_name,
							"level": str(socketed.level),
							"effective": str(effective),
						}
					)
				)
			)
		)
	if not slots.is_empty():
		lines.append(ui.staff_support_format.format({"slots": ui.slot_separator.join(slots)}))
	return lines


## Die Herleitung der wirkenden Stufe für den Tooltip eines Platzes („Stufe 3 + 1 Lehrmeister + 1
## Aderlass = Stufe 5“); leer ohne Zuschläge. Über der höchsten Stufe mit Werten folgt der Hinweis,
## als welche Stufe sie wirkt.
static func describe_level_derivation(derivation: RuneLevel, ui: RuneUiConfig) -> String:
	if derivation == null or derivation.bonuses.is_empty():
		return ""
	var parts: PackedStringArray = []
	for bonus in derivation.bonuses:
		(
			parts
			. append(
				(
					ui
					. level_bonus_format
					. format(
						{
							"sign": "+" if bonus.amount >= 0 else "−",
							"amount": str(absi(bonus.amount)),
							"source": bonus.source_name,
						}
					)
				)
			)
		)
	var text := (
		ui
		. level_derivation_format
		. format(
			{
				"level": str(derivation.item_level),
				"bonuses": " ".join(parts),
				"sum": str(maxi(derivation.uncapped_level, derivation.effective_level)),
			}
		)
	)
	if derivation.is_capped():
		text += "\n" + ui.level_capped_format.format({"max": str(derivation.effective_level)})
	return text


## Je Runenplatz eine Farbe für die Punkte am Stab im Raster (wie `SocketPips`): erst der Platz
## der Fertigkeits-Rune, dann die der Unterstützungs-Runen; frei = `FREE_SLOT`, belegt = die
## Akzentfarbe der Rune.
static func build_pip_colors(
	staff: StaffItemDef,
	quality: ItemQuality.Tier,
	rune_set: StaffRuneSet,
	game_content: GameContent,
	instance_id: String = "",
	extra_slots: int = 0
) -> PackedColorArray:
	var catalog := game_content.runes
	var colors := PackedColorArray()
	var skill := catalog.get_skill_rune(rune_set.skill_rune_id)
	colors.append(skill.accent_color if skill != null else FREE_SLOT)
	for slot_index in StaffRules.support_slot_count_for(
		staff, quality, game_content.staff_config, instance_id, extra_slots
	):
		var socketed := rune_set.get_support(slot_index)
		var rune := catalog.get_support_rune(socketed.rune_id) if socketed != null else null
		colors.append(rune.accent_color if rune != null else FREE_SLOT)
	return colors


## Was ein Verschmelzen kostet, z. B. „1 × Kupferbarren“.
static func describe_merge_cost(game_content: GameContent, ui: RuneUiConfig) -> String:
	var config := game_content.runes.config
	return (
		ui
		. merge_cost_format
		. format(
			{
				"quantity": str(config.merge_cost_quantity),
				"item": game_content.get_display_name(config.merge_cost_item_id),
			}
		)
	)


## Der Tooltip des Knopfs „Verschmelzen“ an einer Rune der Stufe `level` (Unterstützungs- oder
## Auslöser-Rune).
static func describe_merge(level: int, game_content: GameContent, ui: RuneUiConfig) -> String:
	var config := game_content.runes.config
	return (
		ui
		. merge_tooltip_format
		. format(
			{
				"count": str(config.runes_per_merge),
				"level": str(level + 1),
				"cost": describe_merge_cost(game_content, ui),
			}
		)
	)


## Eine Zahl ohne Nachkommastellen, wenn sie ganz ist, sonst mit einer und Komma.
static func format_number(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(roundi(value))
	return ("%.1f" % value).replace(".", ",")
