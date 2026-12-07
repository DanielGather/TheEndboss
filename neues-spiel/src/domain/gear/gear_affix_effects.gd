class_name GearAffixEffects
extends RefCounted
## Was die Affixe der Ausrüstung im aktiven Raster außerhalb der Charakterwerte tun (PRD
## Item-Affixe 4.9): Fähigkeiten-Effekte (Schaden je Tag, Tempo, Stückzahl) und Regeln der Figur
## (Schaden je Zielart). Gleiche Affixe mehrerer Stücke zählen zusammen, je Affix entsteht ein
## Effekt; so addieren sie sich mit den Boni des Passivbaums. Tier-Werte gelten mal Qualität des
## Stücks, Stückzahlen nie. Ein Effekt verstärkt nur, was er nennt: `get_effects_for` gibt nur die
## zurück, die zu den Tags eines Zaubers passen (Daniel am 06.12.2026). Zur Laufzeit gebaut und nie
## validiert, deshalb hält jeder Wert hier seine Grenze selbst ein. Rein.

## Alle Fähigkeiten-Effekte der Affixe, ungefiltert.
var effects: Array[AbilityUpgradeEffect] = []
## Die Fähigkeiten-Effekte der Unikate im Raster, ungefiltert (PRD Boss-Ressourcen und Unikate
## 5.1): je Unikat einmal, auch wenn es zweimal im Raster liegt; mit fester Stärke, ohne Qualität.
var unique_effects: Array[AbilityUpgradeEffect] = []
## Die Unikate im Raster, je eines einmal, in der Reihenfolge des Rasters.
var unique_items: Array[GridEquipmentItemDef] = []
## Die Regeln der Figur: Schaden je Zielart, dann die Regeln der Unikate (je Unikat einmal).
var rules: Array[PassiveRuleDef] = []
## Je Effekt- und Regel-Affix die Summe über alle Stücke, mal Qualität, wie sie wirkt; in der
## Reihenfolge des ersten Vorkommens. Für die Anzeige „Weitere Boni“ im Charakter-Fenster.
var totals: Dictionary[StringName, float] = {}


## Die Effekte und Regeln aller gewürfelten Stücke in diesem Raster.
static func collect(
	active_grid: Array[GridItemEntry],
	gear: GearAffixStore,
	item_qualities: Dictionary[String, int],
	content: GameContent
) -> GearAffixEffects:
	var collected := GearAffixEffects.new()
	if gear == null or content == null or content.gear_affixes == null:
		return collected
	var config := content.gear_affixes
	# Affix-ID → Summe über alle Stücke, in der Reihenfolge des ersten Vorkommens.
	var totals: Dictionary[StringName, float] = {}
	for grid_entry in active_grid:
		var item_affixes := gear.get_affixes(grid_entry.instance_id)
		if item_affixes == null:
			continue
		var quality_factor := content.quality_config.get_stat_factor(
			ItemQuality.get_tier(item_qualities, grid_entry.instance_id)
		)
		for rolled in item_affixes.get_all():
			var affix := config.get_affix(rolled.affix_id)
			if affix == null or affix is StatGearAffixDef:
				continue
			var value := GearAffixValues.get_value(
				rolled, rolled == item_affixes.base_value, config
			)
			if affix.has_tiers():
				value *= quality_factor
			totals[affix.id] = totals.get(affix.id, 0.0) + value
	for affix_id in totals:
		collected._add(config.get_affix(affix_id), totals[affix_id])
	collected.totals = totals
	collected._add_uniques(active_grid, content)
	return collected


## Die Effekte, die einen Zauber mit diesen Tags verstärken: erst die der Unikate, dann die der
## Affixe. Der Effekt muss ihn zulassen (`applies_to_tags`), und der Zauber muss tragen, was der
## Effekt braucht (`get_needed_tags`: Geschoss-Eigenschaften brauchen Projektil, Sprünge Kette).
func get_effects_for(ability_tags: int) -> Array[AbilityUpgradeEffect]:
	var fitting := get_unique_effects_for(ability_tags)
	fitting.append_array(get_affix_effects_for(ability_tags))
	return fitting


## Nur die Effekte der Unikate für einen Zauber mit diesen Tags. Sie stehen vor den Runen des
## Stabs, damit eine Krit-Regel eines Unikats jeder Rune vorgeht (PRD 5.2).
func get_unique_effects_for(ability_tags: int) -> Array[AbilityUpgradeEffect]:
	return _filter(unique_effects, ability_tags)


## Nur die Effekte der Affixe für einen Zauber mit diesen Tags.
func get_affix_effects_for(ability_tags: int) -> Array[AbilityUpgradeEffect]:
	return _filter(effects, ability_tags)


## Die Unikate im aktiven Raster: Effekte und Regeln je Unikat einmal (PRD 5.1: „Dasselbe Unikat
## wirkt im aktiven Raster nur einmal. Zwei verschiedene Unikate wirken beide.“).
func _add_uniques(active_grid: Array[GridItemEntry], content: GameContent) -> void:
	for grid_entry in active_grid:
		var equipment := content.get_item(grid_entry.item_id) as GridEquipmentItemDef
		if equipment == null or not equipment.is_unique() or unique_items.has(equipment):
			continue
		unique_items.append(equipment)
		unique_effects.append_array(equipment.unique.effects)
		rules.append_array(equipment.unique.rules)


static func _filter(
	all_effects: Array[AbilityUpgradeEffect], ability_tags: int
) -> Array[AbilityUpgradeEffect]:
	var fitting: Array[AbilityUpgradeEffect] = []
	for effect in all_effects:
		var needed_tags := effect.get_needed_tags()
		if needed_tags != 0 and not AbilityTag.matches_any(ability_tags, needed_tags):
			continue
		if effect.applies_to_tags(ability_tags):
			fitting.append(effect)
	return fitting


func _add(affix: GearAffixDef, total: float) -> void:
	if affix is TagDamageGearAffixDef:
		var damage := DamageBonusEffect.new()
		damage.percent = minf(total, DamageBonusEffect.MAX_PERCENT)
		damage.affected_tags = (affix as TagDamageGearAffixDef).affected_tags
		effects.append(damage)
	elif affix is TargetDamageGearAffixDef:
		var target := affix as TargetDamageGearAffixDef
		var rule := TargetKindDamageRule.new()
		rule.normal_damage_percent = total if target.applies_to_normal else 0.0
		rule.elite_damage_percent = total if target.applies_to_elite else 0.0
		rule.boss_damage_percent = total if target.applies_to_boss else 0.0
		rules.append(rule)
	elif affix is SpeedGearAffixDef:
		_add_speed(affix as SpeedGearAffixDef, minf(total, SpeedGearAffixDef.MAX_PERCENT))
	elif affix is CountGearAffixDef:
		_add_count(affix as CountGearAffixDef, roundi(total))


func _add_speed(affix: SpeedGearAffixDef, percent: float) -> void:
	if affix.kind == SpeedGearAffixDef.Kind.AURA_TICK_SPEED:
		var tick := AuraTickSpeedEffect.new()
		tick.percent = percent
		effects.append(tick)
		return
	var speed := ProjectileSpeedBonusEffect.new()
	speed.percent = percent
	effects.append(speed)


func _add_count(affix: CountGearAffixDef, count: int) -> void:
	match affix.kind:
		CountGearAffixDef.Kind.PIERCE:
			var pierce := PiercingEffect.new()
			pierce.additional_hits = count
			effects.append(pierce)
		CountGearAffixDef.Kind.CHAIN_JUMP:
			var jumps := ExtraJumpsEffect.new()
			jumps.extra_jumps = count
			effects.append(jumps)
		CountGearAffixDef.Kind.PROJECTILE:
			var projectiles := AdditionalProjectilesEffect.new()
			projectiles.count = count
			projectiles.angle_offset_deg = affix.angle_offset_deg
			projectiles.damage_multiplier = affix.extra_projectile_damage_percent / 100.0
			effects.append(projectiles)
