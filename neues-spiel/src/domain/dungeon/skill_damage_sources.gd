class_name SkillDamageSources
extends RefCounted
## Sammelt die Quellen des Schadens pro Treffer (`SkillDamageSource`) aus dem, was der Spieler
## hat: die Runen im Stab, die vergebenen Knoten des Passivbaums, die gewählten Talente und die
## Relikte. Jede Quelle rechnet mit denselben Effekten wie der Kampf. Die Wortlaute kommen aus der
## `SkillDamageUiConfig`. Reine Funktionen (Regel 5).


## Je wirkender Rune eine Quelle: ihr Zuschlag auf der Stufe, auf der sie in diesem Stab wirkt, und
## ihr Schadens-Preis, wie der Kampf ihn rechnet (`StaffLoadout.get_rune_effects`: Entfesselt
## ohne Preis, Kopien, Gebändigte Glut). Was die Effekte des Aufbaus darüber hinaus am Schaden
## ändern, kommt von der Stabeigenschaft (Salve) und steht als eigene Quelle dahinter. Alle wirken
## im Dungeon und im Boss-Kampf.
static func from_loadout(
	loadout: StaffLoadout, ui: SkillDamageUiConfig
) -> Array[SkillDamageSource]:
	var sources: Array[SkillDamageSource] = []
	for loadout_rune in loadout.get_active_runes():
		sources.append(
			SkillDamageSource.from_effects(
				ui.describe_rune(loadout_rune), loadout.get_rune_effects(loadout_rune), false
			)
		)
	if loadout.staff.staff_trait != null:
		sources.append(_trait_source(loadout, sources, ui))
	return sources


## Der Rest zwischen allen Effekten des Aufbaus und den Quellen seiner Runen.
static func _trait_source(
	loadout: StaffLoadout, rune_sources: Array[SkillDamageSource], ui: SkillDamageUiConfig
) -> SkillDamageSource:
	var whole := SkillDamageSource.from_effects("", loadout.effects, false)
	var percent := whole.damage_percent
	var flat := whole.flat_damage
	var price := whole.price_factor
	for rune_source in rune_sources:
		percent -= rune_source.damage_percent
		flat -= rune_source.flat_damage
		price /= rune_source.price_factor
	return SkillDamageSource.create(
		ui.trait_format.format({"name": loadout.staff.staff_trait.display_name}),
		0.0 if is_zero_approx(percent) else percent,
		0.0 if is_zero_approx(flat) else flat,
		1.0 if is_equal_approx(price, 1.0) else price,
		false
	)


## Je Name eine Quelle für die vergebenen Knoten, deren Effekte zu den Tags der Fertigkeit passen;
## gleichnamige Knoten (kleine Knoten eines Clusters) stehen zusammen in einer Quelle mit ihrer
## Anzahl. Sie wirken im Dungeon und im Boss-Kampf.
static func from_passive_nodes(
	nodes: Array[PassiveNode], ability_tags: int, ui: SkillDamageUiConfig
) -> Array[SkillDamageSource]:
	var effects_by_name: Dictionary[String, Array] = {}
	var count_by_name: Dictionary[String, int] = {}
	for node in nodes:
		var fitting := AbilityStats.filter_by_tags(node.effects, ability_tags)
		if not SkillDamageSource.from_effects("", fitting, false).has_damage():
			continue
		if not effects_by_name.has(node.display_name):
			effects_by_name[node.display_name] = [] as Array[AbilityUpgradeEffect]
		effects_by_name[node.display_name].append_array(fitting)
		count_by_name[node.display_name] = count_by_name.get(node.display_name, 0) + 1
	var sources: Array[SkillDamageSource] = []
	for node_name in effects_by_name:
		var effects: Array[AbilityUpgradeEffect] = []
		effects.assign(effects_by_name[node_name])
		sources.append(
			SkillDamageSource.from_effects(
				ui.describe_passive(node_name, count_by_name[node_name]), effects, false
			)
		)
	return sources


## Eine Quelle für eine Gruppe von Effekten (Affixe der Ausrüstung, Berufung), die im Dungeon und
## im Boss-Kampf wirkt; leer, wenn sie den Schaden nicht ändert.
static func from_effect_group(
	label: String, effects: Array[AbilityUpgradeEffect]
) -> Array[SkillDamageSource]:
	var source := SkillDamageSource.from_effects(label, effects, false)
	if not source.has_damage():
		return [] as Array[SkillDamageSource]
	return [source] as Array[SkillDamageSource]


## Je gewähltem Talent eine Quelle. Talente wirken nur im Dungeon.
static func from_mastery_nodes(
	nodes: Array[MasteryNodeDef], ui: SkillDamageUiConfig
) -> Array[SkillDamageSource]:
	var sources: Array[SkillDamageSource] = []
	for node in nodes:
		sources.append(
			SkillDamageSource.from_effects(
				ui.talent_format.format({"name": node.display_name}), node.effects, true
			)
		)
	return sources


## Je wirkendem Relikt eine Quelle mit seinem Schadensbonus für diese Fähigkeit. Relikte wirken
## nur im Dungeon.
static func from_relics(
	relics: RelicEffectSet, ability_id: DungeonAbility.Id, ui: SkillDamageUiConfig
) -> Array[SkillDamageSource]:
	var sources: Array[SkillDamageSource] = []
	for active in relics.get_active():
		var single := RelicEffectSet.create_empty()
		single.relics.append(active)
		var modifiers := RunModifiers.create_neutral()
		single.apply_to(modifiers)
		var effect: DamageBonusEffect = modifiers.get_damage_effects().get(ability_id, null)
		if effect == null:
			continue
		var effects: Array[AbilityUpgradeEffect] = [effect]
		sources.append(
			SkillDamageSource.from_effects(
				ui.relic_format.format({"name": active.relic.display_name}), effects, true
			)
		)
	return sources
