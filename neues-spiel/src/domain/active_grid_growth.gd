class_name ActiveGridGrowth
extends RefCounted
## Wie weit das aktive Raster durch Boss-Siege gewachsen ist (PRD Gold 3.4b, neu). Rein:
## Boss-Rekorde und Config kommen als Parameter; gespeichert wird nichts davon.


## Wie viele Bosse der Liste mindestens auf dieser Stufe geschafft sind.
static func count_cleared(
	records: Dictionary[String, BossRecord], tier: int, config: ActiveGridGrowthConfig
) -> int:
	var cleared_count := 0
	for boss_id in config.boss_ids:
		if records.has(boss_id) and records[boss_id].highest_cleared_tier >= tier:
			cleared_count += 1
	return cleared_count


## Die zusätzlichen Zeilen; ohne Config keine.
static func get_rows(
	records: Dictionary[String, BossRecord], config: ActiveGridGrowthConfig
) -> int:
	if config == null:
		return 0
	var rows := 0
	for tier in config.required_tiers:
		if count_cleared(records, tier, config) == config.boss_ids.size():
			rows += config.rows_per_goal
	return rows


## Der Fortschritt zum nächsten Ziel ("Bosse besiegt (ab 3 Bedingungen): 1 / 3 ..."); leer, wenn
## alle erreicht sind oder es keine gibt.
static func describe_next_goal(
	records: Dictionary[String, BossRecord],
	config: ActiveGridGrowthConfig,
	boss_conditions: BossConditionTextConfig
) -> String:
	if config == null:
		return ""
	for tier in config.required_tiers:
		var cleared_count := count_cleared(records, tier, config)
		if cleared_count < config.boss_ids.size():
			return config.progress_format.format(
				{
					"conditions": boss_conditions.describe_from_tier(tier),
					"done": cleared_count,
					"total": config.boss_ids.size(),
					"rows": config.rows_per_goal
				}
			)
	return ""
