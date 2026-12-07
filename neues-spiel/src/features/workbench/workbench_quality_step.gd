class_name WorkbenchQualityStep
extends WorkbenchStep
## „Qualität neu würfeln“ (PRD Item-Umschmieden 5.2): kostet Knochenstaub und würfelt mit den
## Chancen des Funds. Die Werkbank zeigt die jetzige Qualität und die Chancen; ab Meisterwerk
## fragt sie vorher nach, weil die neue Qualität schlechter sein kann.


func describe(piece_id: String) -> Array[String]:
	var quality_config := GameState.game_content.quality_config
	var parts := PackedStringArray()
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		(
			parts
			. append(
				(
					ui_config
					. quality_chance_part_format
					. format(
						{
							"quality": quality_config.get_tier_def(tier).display_name,
							"percent": format_percent(quality_config.get_find_chance(tier)),
						}
					)
				)
			)
		)
	return (
		[
			ui_config.quality_current_format.format(
				{"quality": _quality_name(_quality_of(piece_id))}
			),
			ui_config.quality_chances_format.format(
				{"chances": ui_config.chance_separator.join(parts)}
			),
		]
		as Array[String]
	)


func get_cost(_piece_id: String) -> Dictionary[String, int]:
	return GameState.get_quality_cost()


func check(piece_id: String) -> Outcome:
	return GameState.check_reroll_quality(piece_id)


func run(piece_id: String) -> Outcome:
	return GameState.reroll_quality(piece_id)


func needs_confirmation(piece_id: String) -> bool:
	return GameState.needs_quality_reroll_confirmation(piece_id)


func get_confirmation_text(piece_id: String) -> String:
	return ui_config.quality_confirm_format.format(
		{"quality": _quality_name(_quality_of(piece_id))}
	)


func describe_result(plan: ReforgePlan) -> String:
	var lines := PackedStringArray(
		[
			(
				ui_config
				. result_quality_format
				. format(
					{
						"before": _quality_name(plan.quality_before),
						"after": _quality_name(plan.quality_after),
					}
				)
			)
		]
	)
	if plan.artwork_effect_after != plan.artwork_effect_before:
		if not plan.artwork_effect_after.is_empty():
			lines.append(
				ui_config.result_effect_gained_format.format(
					{"effect": _effect_name(plan.artwork_effect_after)}
				)
			)
		if not plan.artwork_effect_before.is_empty():
			lines.append(
				ui_config.result_effect_lost_format.format(
					{"effect": _effect_name(plan.artwork_effect_before)}
				)
			)
	return "\n".join(lines)


func _quality_of(piece_id: String) -> ItemQuality.Tier:
	if piece_id.is_empty():
		return ItemQuality.Tier.NORMAL
	return ItemQuality.get_tier(GameState.save_data.item_qualities, piece_id)


func _quality_name(tier: ItemQuality.Tier) -> String:
	return GameState.game_content.quality_config.get_tier_def(tier).display_name


func _effect_name(effect_id: String) -> String:
	var effect := GameState.game_content.find_artwork_effect(effect_id)
	return effect.display_name if effect != null else effect_id
