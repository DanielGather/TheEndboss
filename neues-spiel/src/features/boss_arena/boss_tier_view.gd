class_name BossTierView
extends RefCounted
## Was das Detailfenster der Boss-Auswahl zu den gewählten Bedingungen zeigt (PRD Boss-Bedingungen,
## Etappe 2): fertige Texte und Zahlen, die das Panel aus Bedingungen, Belohnung und Bewertung baut.
## Das Fenster rechnet nichts.

## Was die Bedingungen erhöhen (Leben, Schaden, Tempo).
var scaling_text: String = ""
## Die Belohnung: Beute-Bonus, Karten und Qualität.
var reward_text: String = ""
## Deine Stärke und die Zielstärke.
var power_text: String = ""
## Schaden pro Sekunde und effektives Leben (Tooltip der Stärke).
var power_tooltip: String = ""
## Die Stärke der Figur (Balken gegen das Ziel).
var power: float = 0.0
## Die Zielstärke mit den Bedingungen.
var target_power: float = 0.0
## Die Bewertung mit ihrem Vorsatz ("Bewertung: Schwer").
var rating_text: String = ""
## Die Bewertung als Wort allein ("Schwer"; Plakette der Kachel).
var rating_word: String = ""
## Die Farbe der Bewertung.
var rating_color: Color = Color.WHITE


## Die Anzeige des Bosses mit diesen Bedingungen für die Figur mit diesen Endwerten (Kampf ohne
## Gewichtung): Belohnung, Stärke, Zielstärke und Bewertung wie im Dungeon. Die Stärke rechnet ohne
## Talente: Sie wirken im Boss-Kampf noch nicht (PRD Feuerball-Talentbaum, Entscheidung
## „Boss-Kampf“; Entscheidung mit Daniel vom 14.11.2026, die Anbindung kommt später). Die
## Schlüsselknoten des Passivbaums (`passive_nodes`) wirken dort und zählen mit, ebenso Stab und
## Runen (`loadout`, `null` = ohne Stab).
static func build(
	encounter: BossEncounterConfig,
	conditions: BossConditionSet,
	content: GameContent,
	final_stats: FinalStats,
	ui: BossSelectUiConfig,
	passive_nodes: Array[PassiveNode] = [],
	loadout: StaffLoadout = null
) -> BossTierView:
	var view := BossTierView.new()
	view.reward_text = _describe_reward(encounter, conditions, content, ui)
	var modifiers := conditions.modifiers
	view.scaling_text = (
		ui
		. scaling_format
		. format(
			{
				"hp": _factor(modifiers.target_hp_multiplier),
				"damage": _factor(modifiers.damage_multiplier),
				"speed": _factor(modifiers.speed_multiplier),
			}
		)
	)
	var player := PlayerPower.compute(
		final_stats,
		CharacterStats.compute_final_stats([], content),
		content.dungeon.abilities.fireball,
		content.character_config,
		content.dungeon.power,
		[] as Array[MasteryNodeDef],
		passive_nodes,
		loadout
	)
	var target := conditions.recommended_power
	var rating := RecommendedPower.rate(player.power, target, content.dungeon.recommended_power)
	view.power = player.power
	view.target_power = target
	view.power_text = (
		ui
		. power_format
		. format(
			{
				"power": GermanNumberFormat.format_whole_number(player.power),
				"target": GermanNumberFormat.format_whole_number(target),
			}
		)
	)
	view.power_tooltip = (
		ui
		. rating_ui
		. power_tooltip_format
		. format(
			{
				"dps": GermanNumberFormat.format_whole_number(player.dps),
				"ehp": GermanNumberFormat.format_whole_number(player.ehp),
			}
		)
	)
	view.rating_word = ui.rating_ui.get_rating_text(rating)
	view.rating_text = ui.rating_ui.rating_format.format({"rating": view.rating_word})
	view.rating_color = ui.rating_ui.get_rating_color(rating)
	return view


## Ein Faktor mit zwei Nachkommastellen und Komma (z. B. "1,85").
static func _factor(factor: float) -> String:
	return ("%.2f" % factor).replace(".", ",")


static func _describe_reward(
	encounter: BossEncounterConfig,
	conditions: BossConditionSet,
	content: GameContent,
	ui: BossSelectUiConfig
) -> String:
	var tier_def := encounter.tiers.get_tier(conditions.tier)
	var parts: Array[String] = []
	if conditions.loot_multiplier > 1.0:
		var percent := roundi((conditions.loot_multiplier - 1.0) * 100.0)
		parts.append(ui.reward_bonus_format.format({"percent": str(percent)}))
	if tier_def.extra_offered_items == 1:
		parts.append(ui.reward_one_card_text)
	elif tier_def.extra_offered_items > 1:
		parts.append(ui.reward_cards_format.format({"count": str(tier_def.extra_offered_items)}))
	if tier_def.loot_quality != ItemQuality.Tier.NORMAL:
		var quality_name := content.quality_config.get_tier_def(tier_def.loot_quality).display_name
		parts.append(ui.reward_quality_format.format({"quality": quality_name}))
	if parts.is_empty():
		return ui.reward_none_text
	return ui.reward_format.format({"reward": ", ".join(parts)})
