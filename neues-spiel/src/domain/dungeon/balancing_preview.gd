class_name BalancingPreview
extends RefCounted
## Die Rechnung der Balancing-Vorschau (PRD_Dungeon_Skalierung 14.5): für jede Stufe eines Bereichs
## die Werte eines Gegners, Elite-Leben, Credits, Elite-Chance, empfohlene Stärke und, wie sich der
## aktuelle Charakter dagegen schlägt. Sie nutzt genau die Funktionen des Spiels
## (`DungeonValueResolver`, `EnemyStatMultipliers`, `DirectorRun`, `EliteRoll`, `TierAssessment`),
## keine Kopie der Formeln. Reine Funktion (Regel 5).


## Die Zeilen für die Stufen von `from_tier` bis `to_tier` (nur Stufen, die der Dungeon hat) für
## diesen Gegner zur Minute `minute`, mit den Endwerten `final_stats`, den Talenten
## `talent_nodes` und den vergebenen Knoten des Passivbaums `passive_nodes` des Charakters.
static func build_rows(
	content: DungeonContent,
	dungeon: DungeonDef,
	enemy_id: String,
	from_tier: int,
	to_tier: int,
	minute: float,
	final_stats: FinalStats,
	reference_stats: FinalStats,
	character_config: CharacterConfig,
	talent_nodes: Array[MasteryNodeDef] = [],
	passive_nodes: Array[PassiveNode] = []
) -> Array[BalancingRow]:
	var rows: Array[BalancingRow] = []
	var ui := content.balancing_ui
	var resolver := content.create_resolver()
	var enemy_def := content.get_enemy(enemy_id)
	var hit_damage := PlayerPower.get_expected_hit_damage(
		final_stats, content.abilities.fireball, character_config
	)
	for tier in range(from_tier, to_tier + 1):
		if not dungeon.has_tier(tier):
			continue
		var resolved := resolver.resolve(dungeon, enemy_def, tier)
		var normal_multipliers := EnemyStatMultipliers.compute(resolved.scaling, tier, minute)
		var elite_multipliers := EnemyStatMultipliers.compute(
			resolved.scaling, tier, minute, resolved.elite.multipliers
		)
		var normal := resolved.enemy_def.scaled(normal_multipliers, resolved.scaling.limits)
		var elite := resolved.enemy_def.scaled(elite_multipliers, resolved.scaling.limits)
		var assessment := TierAssessment.assess(
			content,
			dungeon,
			tier,
			final_stats,
			reference_stats,
			character_config,
			talent_nodes,
			passive_nodes
		)

		var row := BalancingRow.new()
		row.tier = tier
		row.hp = normal.hp
		row.damage = normal.get_hit_damage()
		row.move_speed = normal.move_speed_px
		row.elite_hp = elite.hp
		for credit_minute in ui.credit_minutes:
			row.credits_per_second.append(
				DirectorRun.compute_credits_per_second(resolved.director, tier, credit_minute)
			)
		for chance_minute in ui.elite_chance_minutes:
			row.elite_chances.append(EliteRoll.get_chance(resolved.elite, tier, chance_minute))
		row.recommended_power = assessment.recommended_power
		row.hits_to_kill = normal.hp / hit_damage
		row.hits_to_death = final_stats.max_hp.total / row.damage
		row.rating = assessment.rating
		row.hp_tooltip = _describe(ui, resolved, "scaling.hp", tier, minute, resolved.scaling.hp)
		row.damage_tooltip = _describe(
			ui, resolved, "scaling.damage", tier, minute, resolved.scaling.damage
		)
		row.speed_tooltip = _describe(
			ui, resolved, "scaling.move_speed", tier, minute, resolved.scaling.move_speed
		)
		rows.append(row)
	return rows


## Der Tooltip eines Werts: die beiden Faktoren und die Ebene, die die jeweilige Kurve zuletzt
## gesetzt hat.
static func _describe(
	ui: BalancingUiConfig,
	resolved: ResolvedValues,
	path: String,
	tier: int,
	minute: float,
	stat_scaling: StatScaling
) -> String:
	return (
		ui
		. tooltip_format
		. format(
			{
				"tier_factor": ui.format_number(stat_scaling.get_tier_multiplier(tier)),
				"tier_origin": ui.get_origin_name(resolved.get_origin(path + ".per_tier")),
				"time_factor": ui.format_number(stat_scaling.get_minute_multiplier(minute)),
				"time_origin": ui.get_origin_name(resolved.get_origin(path + ".per_minute")),
			}
		)
	)
