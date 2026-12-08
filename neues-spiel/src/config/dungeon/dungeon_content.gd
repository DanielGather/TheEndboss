class_name DungeonContent
extends Resource
## Alles, was zum Dungeon gehört, in einem Objekt: die Config des Laufs, die Dungeons mit ihren
## Stufen und Wellen, die globale Skalierung, die Fähigkeiten mit ihren Optionen, die Gegner und die
## Dev-Schalter. Es ist ein Teil des `GameContent` (Feld `dungeon`);
## `validate()` prüft die Teile und was einer allein nicht wissen kann: Die Gegner der Wellen
## existieren, Gegner-IDs sind eindeutig. Die Items der Drops prüft `GameContent`, denn nur dort
## gibt es die Items. Die Domain-Funktionen des Dungeons bekommen die einzelnen Teile als
## Parameter, nie dieses Objekt als Ganzes, wo ein Teil genügt (Beispiel:
## `AbilityStats.compute(ability_def, ...)`).

@export_group("Lauf")
## Welt, Leveling, Zielwahl, Beute (gilt für alle Dungeons).
@export var dungeon_config: DungeonConfig

@export_group("Dungeons")
## Alle Dungeons mit Stufen, Wellen und Endbedingung. Der erste nach `sort_order` ist der
## Standard-Dungeon.
@export var dungeons: Array[DungeonDef] = []

@export_group("Beute")
## Die Regeln des Pech-Ausgleichs (PRD_Beute_Fortschrittskette 5); die Beute-Tabellen der Dungeons
## verweisen über `pity_key` auf sie.
@export var pity_rules: PityRulesConfig
## Der Schatz-Goblin: wann er erscheint, er selbst und seine Spritzer (PRD 7).
@export var treasure_goblin: TreasureGoblinConfig
## Die Truhen: Drop, Stufen, die Truhe im Feld und das Öffnen am Ende (PRD 8); was darin ist, steht
## je Dungeon in seiner `DungeonLootConfig`.
@export var chests: ChestConfig

@export_group("Skalierung")
## Die globale Gegner-Skalierung (Ebene 1 der Override-Hierarchie).
@export var scaling: EnemyScalingConfig
## Der globale Director (Ebene 1).
@export var director: DirectorConfig
## Die globalen Elite-Werte (Ebene 1).
@export var elite: EliteConfig

@export_group("Affixe")
## Alle Affixe, die ein Elite bekommen kann (PRD_Dungeon_Skalierung 8.2).
@export var affixes: Array[AffixDef] = []

@export_group("Modifikatoren")
## Alle Modifikatoren (PRD_Dungeon_Skalierung 8.4); ein Dungeon nennt sie über ihre ID.
@export var modifiers: Array[DungeonModifierDef] = []
## Die globale Druckphase (Ebene 1); ausgeschaltet, ein Dungeon schaltet sie ein.
@export var overtime: OvertimeConfig

@export_group("Stärke")
## Die Formel der Spielerstärke.
@export var power: PowerConfig
## Die globale empfohlene Stärke und die Bewertung (Ebene 1).
@export var recommended_power: RecommendedPowerConfig

@export_group("Fähigkeiten")
## Feuerball, die drei freischaltbaren Fähigkeiten und alle Level-up-Optionen.
@export var abilities: DungeonAbilitiesConfig
## Regeln der Level-up-Auswahl: Kartenzahl, Seltenheit, Pity, Limits, Farben.
@export var upgrade_pool: UpgradePoolConfig
## Die Wegmarken alle 10 Level (PRD Karten, Builds und Entwicklungen 10); `null` = keine.
@export var waypoints: WaypointConfig

@export_group("Info-Box")
## Wie die Info-Box die Beute zeigt (Häufigkeit, Prozent, Zusammenfassung).
@export var drop_display: DropDisplayConfig
## Texte, Maße und Farben der Info-Box.
@export var info_ui: DungeonInfoUiConfig

@export_group("Zustände")
## Brand und die übrigen Zustände der Elemente (PRD Elemente und Zustände 6).
@export var status_effects: StatusEffectConfig

@export_group("Ausrüstung und Heilung")
## Wie stark Ausrüstungsboni im Dungeon zählen.
@export var stat_weights: DungeonStatWeights
## Regeln für Lebensraub im Dungeon: ob er wirkt und wie viel er höchstens heilt.
@export var lifesteal_rules: LifestealRules

@export_group("Gegner")
## Alle Gegner (Nahkämpfer, Schützen, Magier). Eine Welle nennt sie über die `id`.
@export var enemies: Array[EnemyDef] = []

@export_group("Balancing")
## Texte, Spalten und Zahlenformat der Balancing-Vorschau (nur Debug-Build).
@export var balancing_ui: BalancingUiConfig

@export_group("Testen")
## Schalter zum lokalen Testen; wirken nur im Debug-Build.
@export var dev_config: DungeonDevConfig

var _debug_dummy: DungeonDef = null


## Der Gegner mit dieser ID, oder `null`, wenn es keinen gibt.
func get_enemy(enemy_id: String) -> EnemyDef:
	for enemy_def in enemies:
		if enemy_def != null and enemy_def.id == enemy_id:
			return enemy_def
	return null


## Die Heilungsreduktion, die der erste Magier der Inhalte mit seinem Strahl auslöst (Dev-Panel:
## Geisterbrand), oder `null`, wenn keiner eine hat.
func find_first_on_hit_debuff() -> HealingReductionDef:
	for enemy_def in enemies:
		var mage := enemy_def as MageEnemyDef
		if mage != null and mage.on_hit_debuff != null:
			return mage.on_hit_debuff
	return null


## Der Modifikator mit dieser ID, oder `null`, wenn es keinen gibt.
func get_modifier(modifier_id: String) -> DungeonModifierDef:
	for modifier in modifiers:
		if modifier != null and modifier.id == modifier_id:
			return modifier
	return null


## Die Modifikatoren zu diesen IDs (unbekannte werden übersprungen; `validate` meldet sie).
func find_modifiers(modifier_ids: PackedStringArray) -> Array[DungeonModifierDef]:
	var found: Array[DungeonModifierDef] = []
	for modifier_id in modifier_ids:
		var modifier := get_modifier(modifier_id)
		if modifier != null:
			found.append(modifier)
	return found


## Die Modifikatoren, die der Spieler vor einem Lauf zuschalten darf, in der Reihenfolge der Liste.
func get_selectable_modifiers() -> Array[DungeonModifierDef]:
	var selectable: Array[DungeonModifierDef] = []
	for modifier in modifiers:
		if modifier != null and modifier.is_selectable:
			selectable.append(modifier)
	return selectable


## Die Modifikatoren eines Laufs: die festen des Dungeons und der Stufe, dann die gewählten
## (`chosen_ids`). Unbekannte und nicht wählbare IDs der Wahl werden übersprungen, jeder
## Modifikator zählt einmal.
func find_active_modifiers(
	dungeon: DungeonDef, tier: int, chosen_ids: PackedStringArray
) -> Array[DungeonModifierDef]:
	var active := find_modifiers(dungeon.get_modifier_ids(tier))
	for modifier_id in chosen_ids:
		var modifier := get_modifier(modifier_id)
		if modifier == null or not modifier.is_selectable or active.has(modifier):
			continue
		active.append(modifier)
	return active


## Der Affix mit dieser ID, oder `null`, wenn es keinen gibt.
func get_affix(affix_id: String) -> AffixDef:
	for affix in affixes:
		if affix != null and affix.id == affix_id:
			return affix
	return null


## Der Dungeon mit dieser ID, oder `null`, wenn es keinen gibt. Ist der Dummy-Dungeon eingeschaltet
## (`DungeonDevConfig.show_dummy_dungeon`), findet sie auch ihn.
func get_dungeon(dungeon_id: String) -> DungeonDef:
	for dungeon in dungeons:
		if dungeon != null and dungeon.id == dungeon_id:
			return dungeon
	if dev_config != null and dev_config.show_dummy_dungeon:
		var dummy := get_debug_dummy()
		if dummy != null and dummy.id == dungeon_id:
			return dummy
	return null


## Der Dummy-Dungeon (PRD_Beute_Fortschrittskette 13): eine Kopie des ersten Dungeons mit ID und
## Name aus der `DungeonDevConfig`, den der dort genannte Boss freischaltet. Ob er in der Auswahl
## steht, entscheidet `DungeonSelection` (nur Debug-Build und mit Schalter).
func get_debug_dummy() -> DungeonDef:
	if _debug_dummy != null or dev_config == null or get_first_dungeon() == null:
		return _debug_dummy
	_debug_dummy = get_first_dungeon().duplicate() as DungeonDef
	_debug_dummy.id = dev_config.dummy_dungeon_id
	_debug_dummy.display_name = dev_config.dummy_dungeon_name
	_debug_dummy.sort_order = get_first_dungeon().sort_order + 1000
	var requirement := DungeonUnlockRequirement.new()
	requirement.kind = DungeonUnlockRequirement.Kind.BOSS_DEFEATED
	requirement.boss_id = dev_config.dummy_unlock_boss_id
	_debug_dummy.unlock_requirement = requirement
	return _debug_dummy


## Alle Dungeons nach `sort_order`, der kleinste zuerst (bei gleicher Zahl wie in `dungeons`).
func get_dungeons_sorted() -> Array[DungeonDef]:
	var sorted_dungeons: Array[DungeonDef] = []
	for dungeon in dungeons:
		if dungeon != null:
			sorted_dungeons.append(dungeon)
	sorted_dungeons.sort_custom(
		func(a: DungeonDef, b: DungeonDef) -> bool: return a.sort_order < b.sort_order
	)
	return sorted_dungeons


## Der Dungeon mit der kleinsten `sort_order` (der Standard), oder `null` ohne Dungeons.
func get_first_dungeon() -> DungeonDef:
	var first_dungeon: DungeonDef = null
	for dungeon in dungeons:
		if (
			dungeon != null
			and (first_dungeon == null or dungeon.sort_order < first_dungeon.sort_order)
		):
			first_dungeon = dungeon
	return first_dungeon


## Ein Resolver über die globalen Configs (`DungeonValueResolver`).
func create_resolver() -> DungeonValueResolver:
	return DungeonValueResolver.create(
		scaling, director, elite, recommended_power, overtime, stat_weights
	)


## Nennen die Ersatzkarten des Pools Optionen, die es gibt?
func _find_filler_problems() -> Array[String]:
	var problems: Array[String] = []
	if abilities == null:
		return problems
	for filler_id in upgrade_pool.filler_upgrade_ids:
		if abilities.get_upgrade(filler_id) == null:
			problems.append('upgrade_pool: filler_upgrade_ids "%s" nennt keine Option.' % filler_id)
	return problems


## Prüft sich selbst und die Verweise untereinander (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if dungeon_config == null:
		problems.append("dungeon_config fehlt.")
	else:
		_append_prefixed(problems, "dungeon_config", dungeon_config.validate())
	if abilities == null:
		problems.append("abilities fehlt.")
	else:
		_append_prefixed(problems, "abilities", abilities.validate())
	if upgrade_pool == null:
		problems.append("upgrade_pool fehlt.")
	else:
		_append_prefixed(problems, "upgrade_pool", upgrade_pool.validate())
		problems.append_array(_find_filler_problems())
	# Ohne Wegmarken ist ein Inhalt gültig (die Fixtures der Tests); die echten hat
	# `dungeon_content.tres` (geprüft in `test_waypoint_config.gd`).
	if waypoints != null:
		_append_prefixed(problems, "waypoints", waypoints.validate())
	if drop_display == null:
		problems.append("drop_display fehlt.")
	else:
		_append_prefixed(problems, "drop_display", drop_display.validate())
	if info_ui == null:
		problems.append("info_ui fehlt.")
	else:
		_append_prefixed(problems, "info_ui", info_ui.validate())
	if stat_weights == null:
		problems.append("stat_weights fehlt.")
	else:
		_append_prefixed(problems, "stat_weights", stat_weights.validate())
	if status_effects == null:
		problems.append("status_effects fehlt.")
	else:
		_append_prefixed(problems, "status_effects", status_effects.validate())
	if lifesteal_rules == null:
		problems.append("lifesteal_rules fehlt.")
	else:
		_append_prefixed(problems, "lifesteal_rules", lifesteal_rules.validate())
	if pity_rules == null:
		problems.append("pity_rules fehlt.")
	else:
		_append_prefixed(problems, "pity_rules", pity_rules.validate())
	problems.append_array(_find_treasure_goblin_problems())
	if chests == null:
		problems.append("chests fehlt.")
	else:
		_append_prefixed(problems, "chests", chests.validate())
		if pity_rules != null and pity_rules.find_rule(chests.pity_key) == null:
			problems.append('chests: pity_key "%s" hat keine Regel.' % chests.pity_key)
	if dev_config == null:
		problems.append("dev_config fehlt.")
	else:
		_append_prefixed(problems, "dev_config", dev_config.validate())

	if balancing_ui == null:
		problems.append("balancing_ui fehlt.")
	else:
		_append_prefixed(problems, "balancing_ui", balancing_ui.validate())
	problems.append_array(_find_scaling_problems())
	problems.append_array(_find_affix_problems())
	problems.append_array(_find_modifier_problems())
	problems.append_array(_find_dungeon_problems())
	problems.append_array(_find_enemy_problems())
	problems.append_array(_find_dungeon_reference_problems())
	return problems


func _find_scaling_problems() -> Array[String]:
	var problems: Array[String] = []
	var global_configs: Dictionary[String, Object] = {
		"scaling": scaling,
		"director": director,
		"elite": elite,
		"power": power,
		"recommended_power": recommended_power,
	}
	for config_name in global_configs:
		var global_config := global_configs[config_name]
		if global_config == null:
			problems.append("%s fehlt." % config_name)
			continue
		_append_prefixed(problems, config_name, global_config.validate())
	return problems


func _find_affix_problems() -> Array[String]:
	var problems: Array[String] = []
	var seen_ids: Dictionary[String, bool] = {}
	for affix_index in affixes.size():
		var affix := affixes[affix_index]
		if affix == null:
			problems.append("affixes[%d] fehlt." % affix_index)
			continue
		_append_prefixed(problems, 'Affix "%s"' % affix.id, affix.validate())
		if seen_ids.has(affix.id):
			problems.append('doppelte Affix-ID "%s".' % affix.id)
		seen_ids[affix.id] = true
	for affix in affixes:
		if affix == null:
			continue
		for other_id in affix.incompatible_with:
			if get_affix(other_id) == null:
				problems.append(
					(
						'Affix "%s": incompatible_with nennt "%s", den es nicht gibt.'
						% [affix.id, other_id]
					)
				)
	return problems


func _find_modifier_problems() -> Array[String]:
	var problems: Array[String] = []
	if overtime == null:
		problems.append("overtime fehlt.")
	else:
		_append_prefixed(problems, "overtime", overtime.validate())
	var seen_ids: Dictionary[String, bool] = {}
	for modifier_index in modifiers.size():
		var modifier := modifiers[modifier_index]
		if modifier == null:
			problems.append("modifiers[%d] fehlt." % modifier_index)
			continue
		_append_prefixed(problems, 'Modifikator "%s"' % modifier.id, modifier.validate())
		if seen_ids.has(modifier.id):
			problems.append('doppelte Modifikator-ID "%s".' % modifier.id)
		seen_ids[modifier.id] = true
	return problems


func _find_dungeon_problems() -> Array[String]:
	var problems: Array[String] = []
	if dungeons.is_empty():
		problems.append("dungeons ist leer.")
	var seen_ids: Dictionary[String, bool] = {}
	for dungeon_index in dungeons.size():
		var dungeon := dungeons[dungeon_index]
		if dungeon == null:
			problems.append("dungeons[%d] fehlt." % dungeon_index)
			continue
		_append_prefixed(problems, 'Dungeon "%s"' % dungeon.id, dungeon.validate())
		if seen_ids.has(dungeon.id):
			problems.append('doppelte Dungeon-ID "%s".' % dungeon.id)
		seen_ids[dungeon.id] = true
	return problems


func _find_enemy_problems() -> Array[String]:
	var problems: Array[String] = []
	var seen_ids: Dictionary[String, bool] = {}
	for enemy_index in enemies.size():
		var enemy_def := enemies[enemy_index]
		if enemy_def == null:
			problems.append("enemies[%d] fehlt." % enemy_index)
			continue
		_append_prefixed(problems, 'Gegner "%s"' % enemy_def.id, enemy_def.validate())
		if seen_ids.has(enemy_def.id):
			problems.append('doppelte Gegner-ID "%s".' % enemy_def.id)
		seen_ids[enemy_def.id] = true
	return problems


## Jeder Eintrag jeder Welle und jede Überschreibung nennt einen Gegner, den es gibt, und die
## Basisfelder einer Überschreibung gibt es an diesem Gegner.
func _find_dungeon_reference_problems() -> Array[String]:
	var problems: Array[String] = []
	for dungeon in dungeons:
		if dungeon == null:
			continue
		var prefix := 'Dungeon "%s"' % dungeon.id
		for wave_index in dungeon.scripted_waves.size():
			var wave := dungeon.scripted_waves[wave_index]
			if wave == null:
				continue
			for entry_index in wave.spawns.size():
				var entry := wave.spawns[entry_index]
				if entry == null or entry.enemy_id.is_empty() or get_enemy(entry.enemy_id) != null:
					continue
				problems.append(
					(
						'%s: scripted_waves[%d].spawns[%d]: Gegner "%s" ist unbekannt.'
						% [prefix, wave_index, entry_index, entry.enemy_id]
					)
				)
		_append_unlock_reference_problems(problems, prefix, dungeon)
		_append_modifier_reference_problems(problems, prefix, dungeon)
		_append_pool_reference_problems(problems, prefix, dungeon.enemy_pool)
		_append_enemy_override_problems(problems, prefix, dungeon.enemy_overrides)
		for tier_override in dungeon.tier_overrides:
			if tier_override != null:
				_append_pool_reference_problems(
					problems,
					"%s: Stufe %d" % [prefix, tier_override.tier],
					tier_override.enemy_pool
				)
				_append_enemy_override_problems(
					problems,
					"%s: Stufe %d" % [prefix, tier_override.tier],
					tier_override.enemy_overrides
				)
	return problems


func _append_modifier_reference_problems(
	problems: Array[String], prefix: String, dungeon: DungeonDef
) -> void:
	var named_ids: Array[PackedStringArray] = [dungeon.modifiers]
	for tier_override in dungeon.tier_overrides:
		if tier_override != null:
			named_ids.append(tier_override.add_modifiers)
	for ids in named_ids:
		for modifier_id in ids:
			if get_modifier(modifier_id) == null:
				problems.append('%s: Modifikator "%s" ist unbekannt.' % [prefix, modifier_id])


func _append_unlock_reference_problems(
	problems: Array[String], prefix: String, dungeon: DungeonDef
) -> void:
	var requirement := dungeon.unlock_requirement
	if (
		requirement == null
		or requirement.kind != DungeonUnlockRequirement.Kind.DUNGEON_TIER_REACHED
		or requirement.dungeon_id.is_empty()
	):
		return
	var required_dungeon := get_dungeon(requirement.dungeon_id)
	if required_dungeon == null:
		problems.append(
			'%s: unlock_requirement: Dungeon "%s" ist unbekannt.' % [prefix, requirement.dungeon_id]
		)
	elif not required_dungeon.has_tier(requirement.tier):
		problems.append(
			(
				'%s: unlock_requirement: Dungeon "%s" hat keine Stufe %d.'
				% [prefix, requirement.dungeon_id, requirement.tier]
			)
		)


func _append_pool_reference_problems(
	problems: Array[String], prefix: String, pool: Array[EnemyPoolEntry]
) -> void:
	for entry_index in pool.size():
		var entry := pool[entry_index]
		if entry == null or entry.enemy_id.is_empty() or get_enemy(entry.enemy_id) != null:
			continue
		problems.append(
			'%s: enemy_pool[%d]: Gegner "%s" ist unbekannt.' % [prefix, entry_index, entry.enemy_id]
		)


func _append_enemy_override_problems(
	problems: Array[String], prefix: String, enemy_overrides: Array[DungeonEnemyOverride]
) -> void:
	for enemy_override in enemy_overrides:
		if enemy_override == null or enemy_override.enemy_id.is_empty():
			continue
		var enemy_def := get_enemy(enemy_override.enemy_id)
		if enemy_def == null:
			problems.append(
				(
					'%s: enemy_overrides: Gegner "%s" ist unbekannt.'
					% [prefix, enemy_override.enemy_id]
				)
			)
			continue
		if enemy_override.base == null:
			continue
		for base_problem in enemy_override.base.find_problems(enemy_def):
			problems.append(
				(
					'%s: enemy_overrides "%s": base: %s'
					% [prefix, enemy_override.enemy_id, base_problem]
				)
			)


## Der Schatz-Goblin: Config selbst, sein Referenzgegner muss es geben, sein Schlüssel im
## Pech-Ausgleich auch.
func _find_treasure_goblin_problems() -> Array[String]:
	var problems: Array[String] = []
	if treasure_goblin == null:
		problems.append("treasure_goblin fehlt.")
		return problems
	_append_prefixed(problems, "treasure_goblin", treasure_goblin.validate())
	var goblin := treasure_goblin.goblin
	if goblin != null and get_enemy(goblin.hp_reference_enemy_id) == null:
		problems.append(
			(
				'treasure_goblin: hp_reference_enemy_id "%s" ist kein Gegner.'
				% goblin.hp_reference_enemy_id
			)
		)
	if pity_rules != null and pity_rules.find_rule(treasure_goblin.pity_key) == null:
		problems.append(
			'treasure_goblin: pity_key "%s" hat keine Regel.' % treasure_goblin.pity_key
		)
	return problems


func _append_prefixed(
	problems: Array[String], prefix: String, child_problems: Array[String]
) -> void:
	for child_problem in child_problems:
		problems.append("%s: %s" % [prefix, child_problem])
