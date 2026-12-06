class_name GameContent
extends Resource
## Alle Configs des Spiels in einem Objekt. Domain-Funktionen bekommen dieses Objekt als Parameter
## und lesen nie selbst eine Config, einen Autoload oder eine Datei (Regel 5). Es ersetzt die
## einzelnen validate*-Aufrufe aus main.tsx in TheIdle: `validate()` prüft jede Config und die
## Verweise untereinander (doppelte IDs, unbekannte Items in Rezepten, Ausgabe-Art, Level-Bereich).
##
## Eine neue Config hat hier ein Feld und einen Teil in `validate()`. Eine neue .tres für ein Item
## oder Rezept muss in die jeweilige Liste eingetragen werden, sonst kennt das Spiel sie nicht.

@export_group("Charakter")
## Basiswerte und Grenzen aller Charakterwerte.
@export var character_config: CharacterConfig

@export_group("Spielablauf")
## Globale Zeitwerte (Deckel für das Frame-Delta der Echtzeit-Läufe).
@export var game_config: GameConfig

@export_group("Skills")
## Levelkurve des Schmelzens.
@export var smelting_skill: SkillConfig
## Levelkurve des Schmiedens.
@export var smithing_skill: SkillConfig
## Levelkurve des Juweliers.
@export var jewelcrafting_skill: SkillConfig

@export_group("Items")
## Alle Items: Rohstoffe, Barren und Ausrüstung.
@export var items: Array[ItemDef] = []

@export_group("Rezepte")
## Alle Schmelz-Rezepte.
@export var smelting_recipes: Array[SmeltingRecipeDef] = []
## Alle Schmiede-Rezepte.
@export var smithing_recipes: Array[SmithingRecipeDef] = []
## Alle Juwelier-Rezepte (Rahmen und Schmuck).
@export var jewelcrafting_recipes: Array[JewelcraftingRecipeDef] = []

@export_group("Inventar")
## Größen des aktiven Rasters und des Lagers sowie die Starter-Items.
@export var inventory_grid_config: InventoryGridConfig

@export_group("Stationen")
## Regeln des Schmelzofens (Glutkohle).
@export var smelter_config: SmelterConfig
## Qualitätschancen der Schmiede je Zusatz.
@export var forge_config: ForgeConfig
## Was Einschmelzen von Ausrüstung zurückgibt (PRD Einschmelzen). `null` = kein Einschmelzen (z. B.
## im kleinen Test-Inhalt).
@export var salvage_config: SalvageConfig
## Die Stufen der Essenzen (PRD Essenzen 2). `null` = keine Essenzen (z. B. im kleinen Test-Inhalt).
@export var essence_config: EssenceConfig
## Goldwerte beim Verkaufen (PRD Gold). `null` = kein Verkaufen (z. B. im kleinen Test-Inhalt).
@export var gold_config: GoldConfig
## Das Angebot des Shops (PRD Gold 3.3). `null` = kein Shop (z. B. im kleinen Test-Inhalt).
@export var shop_config: ShopConfig

@export_group("Upgrades")
## Stufen, Kosten und Stärke der Item-Upgrades (ein Eintrag je Ausrüstung).
@export var item_upgrade_config: ItemUpgradeConfig

@export_group("Bosse")
## Alle Bosse mit ID und Name, in der Reihenfolge der Boss-Auswahl. Ein Boss, der hier fehlt, ist
## dem Spiel unbekannt: Sein Ergebnis wird nicht gebucht (`GameState.record_boss_result`).
@export var boss_encounters: Array[BossEncounterConfig] = []
## Alle Boss-Affixe; die Stufen der Bosse nennen sie über ihre ID (PRD Balancing-Leiter 7.2).
@export var boss_affixes: BossAffixPoolConfig

@export_group("Beute")
## Die Beutetabellen der Bosse, eine je Boss. Die Beuteteile selbst stehen in `items`.
@export var boss_loot_tables: Array[BossLootTable] = []
## Rückmeldungen zur Beute (Einmal-Hinweis beim ersten Eisenerz, PRD_Beute_Fortschrittskette 6).
@export var loot_feedback: LootFeedbackConfig
## Die Verbrauchsgüter (PRD_Verbrauchsgueter_Verbannen 4.2); ihre IDs dürfen keine Items sein.
@export var consumables: ConsumableCatalog

@export_group("Relikte")
## Alle Relikte (PRD_Sockel_Praegen 4); jedes ist zugleich ein Item im Lager (`RelicItemDef`), seine
## ID darf kein Item und kein Verbrauchsgut sein.
@export var relics: RelicCatalog
## Wie viele Sockel ein Item trägt.
@export var socket_config: SocketConfig
## Prägen beim Juwelier: Kosten, XP, Texte.
@export var relic_imprint: RelicImprintConfig
## Die Typen der Rahmen, die der Juwelier beim Herstellen würfelt (PRD_Rahmen_Umrandung 3.2).
@export var frame_types: FrameTypeConfig

@export_group("Stäbe und Runen")
## Regeln für alle Stäbe: Runenplätze je Qualität, Starter-Stab (PRD Stäbe/Runen/Passivbaum 4.2).
## `null` = keine Stäbe (z. B. im kleinen Test-Inhalt).
@export var staff_config: StaffConfig
## Alle Runen; jede ist zugleich ein Item im Lager (`RuneItemDef`). `null` = keine Runen.
@export var runes: RuneCatalog

@export_group("Kampf")
## Die Elemente Feuer, Frost und Blitz mit Name, Beschreibung und Akzentfarbe (PRD Elemente und
## Zustände 4.2). `null` = keine (z. B. im kleinen Test-Inhalt).
@export var element_config: ElementConfig

@export_group("Dungeon")
## Alles des Dungeons: Config des Laufs, Fähigkeiten mit Optionen, Gegner und Dev-Schalter.
@export var dungeon: DungeonContent

@export_group("Ausrüstung")
## Affixe der Ausrüstung und Pools je Item-Art (PRD Item-Affixe 4). `null` = Ausrüstung würfelt
## keine Affixe (z. B. im kleinen Test-Inhalt).
@export var gear_affixes: GearAffixConfig

@export_group("Crafting-Qualität")
## Stufen, Chancen und Mitleids-Zähler der Crafting-Qualität.
@export var quality_config: QualityConfig
## Der Pool, aus dem ein Kunstwerk seinen Effekt zieht (jeder Effekt mit Gewicht und Werten).
@export var artwork_effect_pool: ArtworkEffectPool
## Der Pool der Kunstwerke aus der Schmiede (PRD Schmiede-Kunstwerke 2), getrennt vom Juwelier.
## `null` = ein Kunstwerk aus der Schmiede bekommt keinen Effekt.
@export var forge_artwork_effect_pool: ArtworkEffectPool

@export_group("Talente")
## Die Talentbäume der Fähigkeiten (erst der Feuerball), freigeschaltet durch ihre Kills.
@export var mastery: MasteryPoolConfig

@export_group("Meta-Progression")
## Was die Reset-Knöpfe mit Charakter-Level und Passivbaum machen.
@export var meta_progression: MetaProgressionConfig
## Charakter-Level und Passivbaum (Wunsch von Daniel vom 15.11.2026).
@export var passive_tree: PassiveTreeConfig

@export_group("Balancing")
## Die Balancing-Leiter: Referenzfiguren für Dev-Tabelle und Tests (PRD Balancing-Leiter). Im Spiel
## wirkt nichts davon; `null` = keine Balancing-Daten (z. B. im kleinen Test-Inhalt).
@export var balancing: BalancingLadderConfig
## Die Annahmen der Balancing-Simulation (PRD Balancing-Simulation): Durchläufe, Zeitschritt,
## Ausweich-Chancen. Nur für das Dev-Werkzeug; `null` = keine Simulation.
@export var simulation: SimulationAssumptionsConfig

@export_group("Features")
## Welche Feature-Module in der Navigation erscheinen (features.config.ts in TheIdle).
@export var feature_flags: FeatureFlags


## Der Kunstwerk-Effekt mit dieser Kennung aus dem Pool des Juweliers oder der Schmiede, oder null.
func find_artwork_effect(effect_id: String) -> ArtworkEffectDef:
	var effect: ArtworkEffectDef = null
	if artwork_effect_pool != null:
		effect = artwork_effect_pool.get_effect(effect_id)
	if effect == null and forge_artwork_effect_pool != null:
		effect = forge_artwork_effect_pool.get_effect(effect_id)
	return effect


## Das Item mit dieser ID (auch ein Relikt im Lager), oder null, wenn es keins gibt.
func get_item(item_id: String) -> ItemDef:
	for item in items:
		if item != null and item.id == item_id:
			return item
	var relic_item := relics.get_item(item_id) if relics != null else null
	if relic_item != null or runes == null:
		return relic_item
	return runes.find_item(item_id)


func get_smelting_recipe(recipe_id: String) -> SmeltingRecipeDef:
	for recipe in smelting_recipes:
		if recipe != null and recipe.id == recipe_id:
			return recipe
	return null


func get_smithing_recipe(recipe_id: String) -> SmithingRecipeDef:
	for recipe in smithing_recipes:
		if recipe != null and recipe.id == recipe_id:
			return recipe
	return null


func get_jewelcrafting_recipe(recipe_id: String) -> JewelcraftingRecipeDef:
	for recipe in jewelcrafting_recipes:
		if recipe != null and recipe.id == recipe_id:
			return recipe
	return null


## Der Boss mit dieser ID, oder null, wenn es keinen gibt.
## Der Name eines Items oder Verbrauchsguts (für Hinweise wie „Lager voll“); die ID, wenn es keins
## gibt.
func get_display_name(item_id: String) -> String:
	var item := get_item(item_id)
	if item != null:
		return item.display_name
	var consumable := consumables.get_consumable(item_id) if consumables != null else null
	return consumable.display_name if consumable != null else item_id


## Die Namen der Bosse (Boss-ID -> Name), z. B. für den Sperrtext eines Dungeons.
func get_boss_names() -> Dictionary[String, String]:
	var names: Dictionary[String, String] = {}
	for encounter in boss_encounters:
		if encounter != null:
			names[encounter.boss_id] = encounter.display_name
	return names


func get_boss_encounter(boss_id: String) -> BossEncounterConfig:
	for encounter in boss_encounters:
		if encounter != null and encounter.boss_id == boss_id:
			return encounter
	return null


## Die Beutetabelle dieses Bosses, oder null, wenn er keine hat (ein Boss ohne Tabelle lässt
## nichts fallen).
func get_boss_loot_table(boss_id: String) -> BossLootTable:
	for loot_table in boss_loot_tables:
		if loot_table != null and loot_table.boss_id == boss_id:
			return loot_table
	return null


func get_skill_config(skill_type: Skills.SkillType) -> SkillConfig:
	var skill_config: SkillConfig = null
	match skill_type:
		Skills.SkillType.SMELTING:
			skill_config = smelting_skill
		Skills.SkillType.SMITHING:
			skill_config = smithing_skill
		Skills.SkillType.JEWELCRAFTING:
			skill_config = jewelcrafting_skill
		_:
			assert(false, "Unbekannter SkillType: %d" % skill_type)
	return skill_config


## Die Levelkurve des Skills (skillLevelCurves.ts in TheIdle, dort curveForSkill).
func get_level_curve(skill_type: Skills.SkillType) -> LevelCurve:
	return get_skill_config(skill_type).build_level_curve()


## Ordnet jeder Ausrüstungs-ID ihre flachen Boni zu (Eingabe für `StatCalculator.compute_stats`).
func get_equipment_stats_by_item_id() -> Dictionary[String, StatBlock]:
	var stats_by_item_id: Dictionary[String, StatBlock] = {}
	for item in items:
		if item is GridEquipmentItemDef and item.stats != null:
			stats_by_item_id[item.id] = item.stats
	return stats_by_item_id


## Ordnet jeder Ausrüstungs-ID ihre Form zu (getItemShape in TheIdle; Eingabe für `InventoryGrid`).
## Rohstoffe haben keine Form, sie lassen sich nie ins Raster legen. Eine ungültige Form steht
## trotzdem drin, `InventoryGrid` behandelt sie wie "keine Form".
func get_equipment_shapes_by_item_id() -> Dictionary[String, ItemShape]:
	var shape_by_item_id: Dictionary[String, ItemShape] = {}
	for item in items:
		if item is GridEquipmentItemDef and item.shape != null:
			shape_by_item_id[item.id] = item.shape
	return shape_by_item_id


## Ordnet jedem Item, das ein Feld im Container belegen kann, seine Form zu: Ausrüstung und
## Taschen mit ihrer Form, Material (Stapel) als ein Feld. Eingabe für `ItemContainer`.
func get_item_shapes_by_item_id() -> Dictionary[String, ItemShape]:
	var shape_by_item_id: Dictionary[String, ItemShape] = get_equipment_shapes_by_item_id()
	for item in items:
		if (item is BagItemDef or item is StationItemDef) and item.shape != null:
			shape_by_item_id[item.id] = item.shape
		elif item is StackableItemDef:
			shape_by_item_id[item.id] = item.get_shape()
	if relics != null:
		for relic in relics.relics:
			if relic != null:
				shape_by_item_id[relic.id] = relics.get_item(relic.id).get_shape()
	if runes != null:
		shape_by_item_id.merge(runes.get_item_shapes(), true)
	return shape_by_item_id


## Ordnet jedem Rahmen-Item (Juwelier) seine Boni zu (Eingabe für `FrameBonusCalc`).
func get_frames_by_item_id() -> Dictionary[String, FrameDef]:
	var frame_by_item_id: Dictionary[String, FrameDef] = {}
	for item in items:
		if item is GridEquipmentItemDef and item.frame != null:
			frame_by_item_id[item.id] = item.frame
	return frame_by_item_id


## Prüft sich selbst und alle Verweise (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_validate_configs())
	problems.append_array(_validate_items())
	problems.append_array(_validate_inventory_grid())
	problems.append_array(_validate_stations())
	problems.append_array(_validate_salvage())
	problems.append_array(_validate_essences())
	problems.append_array(_validate_gold())
	problems.append_array(_validate_item_upgrades())
	problems.append_array(_validate_boss_encounters())
	problems.append_array(_validate_boss_loot())
	problems.append_array(_validate_dungeon())
	problems.append_array(_validate_quality())
	if mastery == null:
		problems.append("mastery fehlt.")
	else:
		_append_prefixed(problems, "mastery", mastery.validate())
	if meta_progression == null:
		problems.append("meta_progression fehlt.")
	else:
		_append_prefixed(problems, "meta_progression", meta_progression.validate())
	if passive_tree == null:
		problems.append("passive_tree fehlt.")
	else:
		_append_prefixed(problems, "passive_tree", passive_tree.validate())
	if frame_types == null:
		problems.append("frame_types fehlt.")
	else:
		_append_prefixed(problems, "frame_types", frame_types.validate())
	if balancing != null:
		_append_prefixed(problems, "balancing", balancing.validate())
		problems.append_array(_validate_reference_characters())
	if simulation != null:
		_append_prefixed(problems, "simulation", simulation.validate())

	var smelting_recipe_list: Array[RecipeDef] = []
	smelting_recipe_list.assign(smelting_recipes)
	problems.append_array(_validate_recipes(smelting_recipe_list, "Schmelz-Rezept", smelting_skill))

	var smithing_recipe_list: Array[RecipeDef] = []
	smithing_recipe_list.assign(smithing_recipes)
	problems.append_array(
		_validate_recipes(smithing_recipe_list, "Schmiede-Rezept", smithing_skill)
	)

	var jewelcrafting_recipe_list: Array[RecipeDef] = []
	jewelcrafting_recipe_list.assign(jewelcrafting_recipes)
	problems.append_array(
		_validate_recipes(jewelcrafting_recipe_list, "Juwelier-Rezept", jewelcrafting_skill)
	)
	return problems


## Die Regeln des Schmelzofens, und dass die Glutkohle ein Material ist, das es gibt.
func _validate_stations() -> Array[String]:
	var problems: Array[String] = []
	if smelter_config == null:
		if _has_stations():
			problems.append("smelter_config fehlt (es gibt Stationen).")
	else:
		_append_prefixed(problems, "smelter_config", smelter_config.validate())
		if not get_item(smelter_config.coal_item_id) is StackableItemDef:
			problems.append(
				'smelter_config: coal_item_id "%s" ist kein Material.' % smelter_config.coal_item_id
			)
	if forge_config == null:
		if _has_stations():
			problems.append("forge_config fehlt (es gibt Stationen).")
		return problems
	_append_prefixed(problems, "forge_config", forge_config.validate())
	for additive_item_id in forge_config.get_additive_item_ids():
		if not get_item(additive_item_id) is StackableItemDef:
			problems.append('forge_config: Zusatz "%s" ist kein Material.' % additive_item_id)
	return problems


## Das Einschmelzen, wenn es eine Config gibt: Sie prüft sich selbst, und jede Essenz ist ein
## Material, das es gibt.
func _validate_salvage() -> Array[String]:
	var problems: Array[String] = []
	if salvage_config == null:
		return problems
	_append_prefixed(problems, "salvage_config", salvage_config.validate())
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		var essence_id := salvage_config.get_essence_item_id(tier)
		if not get_item(essence_id) is StackableItemDef:
			problems.append('salvage_config: Essenz "%s" ist kein Material.' % essence_id)
	return problems


## Die Goldwerte, wenn es eine Config gibt: Ihre Items gibt es, und jede Ausrüstung hat einen Wert
## (aus ihrem Rezept oder einen eigenen).
func _validate_gold() -> Array[String]:
	var problems: Array[String] = []
	if shop_config != null:
		_append_prefixed(problems, "shop_config", shop_config.validate())
		_append_prefixed(problems, "shop_config", shop_config.find_content_problems(self))
	if gold_config == null:
		return problems
	_append_prefixed(problems, "gold_config", gold_config.validate())
	for item_id: String in gold_config.material_values.keys() + gold_config.loot_values.keys():
		if get_item(item_id) == null:
			problems.append('gold_config: Das Item "%s" gibt es nicht.' % item_id)
	for item in items:
		if not item is GridEquipmentItemDef or gold_config.loot_values.has(item.id):
			continue
		var recipe := ItemSalvage.find_recipe(item.id, self)
		if recipe == null:
			problems.append('gold_config: "%s" hat weder Rezept noch Wert.' % item.id)
			continue
		for recipe_input in recipe.inputs:
			if not gold_config.material_values.has(recipe_input.item_id):
				problems.append('gold_config: "%s" hat keinen Wert.' % recipe_input.item_id)
	return problems


## Die Essenzen, wenn es eine Config gibt: Sie prüft sich selbst, und jede Stufe ist ein Material.
func _validate_essences() -> Array[String]:
	var problems: Array[String] = []
	if essence_config == null:
		return problems
	_append_prefixed(problems, "essence_config", essence_config.validate())
	for essence in essence_config.essences:
		if essence != null and not get_item(essence.item_id) is StackableItemDef:
			problems.append('essence_config: Essenz "%s" ist kein Material.' % essence.item_id)
	var no_additive := forge_config.get_additive("") if forge_config != null else null
	for essence in essence_config.essences:
		if essence == null or no_additive == null:
			continue
		var total := 0.0
		var base_chances := no_additive.get_chances()
		var bonuses := essence.get_quality_bonuses()
		for tier in bonuses:
			total += base_chances[tier] + bonuses[tier]
		if total > 1.0 + 0.000001:
			problems.append(
				'essence_config: "%s" mit "kein Zusatz" über 1 (%s).' % [essence.item_id, total]
			)
	if not get_item(essence_config.merge_bag_item_id) is BagItemDef:
		problems.append('essence_config: "%s" ist keine Tasche.' % essence_config.merge_bag_item_id)
	return problems


func _has_stations() -> bool:
	for item in items:
		if item is StationItemDef:
			return true
	return false


func _validate_configs() -> Array[String]:
	var problems: Array[String] = []
	if character_config == null:
		problems.append("character_config fehlt.")
	else:
		_append_prefixed(problems, "character_config", character_config.validate())

	if game_config == null:
		problems.append("game_config fehlt.")
	else:
		_append_prefixed(problems, "game_config", game_config.validate())

	if feature_flags == null:
		problems.append("feature_flags fehlt.")
	else:
		_append_prefixed(problems, "feature_flags", feature_flags.validate())

	if loot_feedback == null:
		problems.append("loot_feedback fehlt.")
	else:
		_append_prefixed(problems, "loot_feedback", loot_feedback.validate())
		var iron_id := loot_feedback.first_iron_item_id
		if not iron_id.is_empty() and get_item(iron_id) == null:
			problems.append('loot_feedback: "%s" ist ein unbekanntes Item.' % iron_id)
	problems.append_array(_validate_relics())
	problems.append_array(RuneContentCheck.find_problems(self))
	problems.append_array(GearContentCheck.find_problems(self))
	if element_config != null:
		_append_prefixed(problems, "element_config", element_config.validate())
	if consumables == null:
		problems.append("consumables fehlt.")
	else:
		_append_prefixed(problems, "consumables", consumables.validate())
		for consumable in consumables.consumables:
			if consumable != null and get_item(consumable.id) != null:
				problems.append(
					(
						'consumables: "%s" ist zugleich ein Item (eine ID gehört in einen Katalog).'
						% consumable.id
					)
				)

	for skill_type: Skills.SkillType in Skills.SkillType.values():
		var skill_config := get_skill_config(skill_type)
		var skill_label := "Skill %s" % Skills.get_key_name(skill_type)
		if skill_config == null:
			problems.append("%s: Config fehlt." % skill_label)
		else:
			_append_prefixed(problems, skill_label, skill_config.validate())
	return problems


## Relikte und Sockel: der Katalog prüft sich, keine Relikt-ID ist zugleich Item oder Verbrauchsgut.
func _validate_relics() -> Array[String]:
	var problems: Array[String] = []
	if socket_config == null:
		problems.append("socket_config fehlt.")
	else:
		_append_prefixed(problems, "socket_config", socket_config.validate())
	if relic_imprint == null:
		problems.append("relic_imprint fehlt.")
	else:
		_append_prefixed(problems, "relic_imprint", relic_imprint.validate())
	if relics == null:
		problems.append("relics fehlt.")
		return problems
	_append_prefixed(problems, "relics", relics.validate())
	for relic in relics.relics:
		if relic == null:
			continue
		var is_item := items.any(
			func(item: ItemDef) -> bool: return item != null and item.id == relic.id
		)
		if is_item or (consumables != null and consumables.has_consumable(relic.id)):
			problems.append('relics: "%s" ist zugleich ein Item oder Verbrauchsgut.' % relic.id)
	return problems


func _validate_items() -> Array[String]:
	var problems: Array[String] = []
	var seen_ids: Dictionary[String, bool] = {}
	for item_index in items.size():
		var item := items[item_index]
		if item == null:
			problems.append("items[%d] fehlt." % item_index)
			continue
		_append_prefixed(problems, 'Item "%s"' % item.id, item.validate())
		if seen_ids.has(item.id):
			problems.append('doppelte Item-ID "%s".' % item.id)
		seen_ids[item.id] = true
	return problems


## Das Raster-Setup (validateInventoryGridConfig in TheIdle): die Config selbst, jedes Starter-Item
## ist eine Ausrüstung und jede Form passt in ein leeres Raster. Ohne einen Tippfehler in der Form
## wäre das Item unsichtbar und gefertigte Teile fänden keinen Platz. Dass jede Ausrüstung eine
## gültige Form hat, prüft schon `GridEquipmentItemDef.validate()`.
func _validate_inventory_grid() -> Array[String]:
	var problems: Array[String] = []
	if inventory_grid_config == null:
		problems.append("inventory_grid_config fehlt.")
		return problems

	var config_problems := inventory_grid_config.validate()
	if inventory_grid_config.active_grid_growth != null:
		config_problems.append_array(
			inventory_grid_config.active_grid_growth.find_content_problems(self)
		)
	_append_prefixed(problems, "inventory_grid_config", config_problems)
	for starter_item_id in inventory_grid_config.starter_storage_item_ids:
		if not get_item(starter_item_id) is GridEquipmentItemDef:
			problems.append('Starter-Item "%s" ist kein Ausrüstungs-Item.' % starter_item_id)
	for starter_bag_id in inventory_grid_config.starter_bag_item_ids:
		if not get_item(starter_bag_id) is BagItemDef:
			problems.append('Starter-Tasche "%s" ist keine Tasche.' % starter_bag_id)
	for starter_station_id in inventory_grid_config.starter_station_item_ids:
		if not get_item(starter_station_id) is StationItemDef:
			problems.append('Starter-Station "%s" ist keine Station.' % starter_station_id)
	problems.append_array(_find_bag_nesting_problems())
	if config_problems.is_empty():
		problems.append_array(_find_shape_fit_problems())
	return problems


## Taschen in Taschen (PRD Inventar 2, Entscheidung 3, hier erweitert): Eine Tasche darf andere
## Taschen annehmen, die ihr Filter einzeln nennt. Das müssen Taschen sein (keine Stationen), nie
## sie selbst, und es darf keinen Kreis geben (A nimmt B, B nimmt A).
func _find_bag_nesting_problems() -> Array[String]:
	var problems: Array[String] = []
	for item in items:
		var bag := item as BagItemDef
		if bag == null or bag.container_def == null:
			continue
		for accepted_id in bag.container_def.accepted_item_ids:
			var accepted_item := get_item(accepted_id)
			if (
				accepted_item == null
				or not ItemCategory.is_container_kind(ItemCategory.of(accepted_item))
			):
				continue
			if not accepted_item is BagItemDef:
				problems.append(
					'Tasche "%s" nimmt "%s" an, aber das ist keine Tasche.' % [bag.id, accepted_id]
				)
			elif _can_reach_bag(accepted_item as BagItemDef, bag.id, []):
				problems.append(
					'Tasche "%s" nimmt "%s" an: Das ergibt einen Kreis.' % [bag.id, accepted_id]
				)
	return problems


## Kann man von dieser Tasche aus über angenommene Taschen die Tasche `target_id` erreichen
## (oder ist sie es selbst)?
func _can_reach_bag(bag: BagItemDef, target_id: String, visited: Array[String]) -> bool:
	if bag.id == target_id:
		return true
	if visited.has(bag.id) or bag.container_def == null:
		return false
	visited.append(bag.id)
	for accepted_id in bag.container_def.accepted_item_ids:
		var accepted_bag := get_item(accepted_id) as BagItemDef
		if accepted_bag != null and _can_reach_bag(accepted_bag, target_id, visited):
			return true
	return false


## Jede gültige Form muss in das leere aktive Raster und in das leere Lager passen.
func _find_shape_fit_problems() -> Array[String]:
	var problems: Array[String] = []
	var shape_by_item_id := get_equipment_shapes_by_item_id()
	var empty_grids: Dictionary[String, Vector2i] = {
		"aktive Raster": inventory_grid_config.active_grid_size,
		"Lager": inventory_grid_config.storage_grid_size,
	}
	for item_id in shape_by_item_id:
		if shape_by_item_id[item_id].get_cells().is_empty():
			continue  # ungültige Form: schon als Item-Problem gemeldet
		for grid_label in empty_grids:
			var grid_size := empty_grids[grid_label]
			if InventoryGrid.find_first_fit([], grid_size, shape_by_item_id, item_id) == null:
				problems.append(
					(
						'Item "%s": passt nicht in das leere %s (%d x %d).'
						% [item_id, grid_label, grid_size.x, grid_size.y]
					)
				)
	return problems


## Die Upgrade-Config gegen die Item-Liste (validateItemUpgradesConfig in TheIdle): jeder Eintrag
## gehört zu einer Ausrüstung, jede Zutat zu einem bekannten Item, und jede Ausrüstung hat einen
## Eintrag (`steps` leer heißt "nicht verbesserbar"), damit kein Item ungewollt ohne Balancing
## bleibt. Doppelte Einträge meldet schon `ItemUpgradeConfig.validate()`.
func _validate_item_upgrades() -> Array[String]:
	var problems: Array[String] = []
	if item_upgrade_config == null:
		problems.append("item_upgrade_config fehlt.")
		return problems

	_append_prefixed(problems, "item_upgrade_config", item_upgrade_config.validate())
	for upgrade_def in item_upgrade_config.upgrades:
		if upgrade_def != null:
			problems.append_array(_find_upgrade_reference_problems(upgrade_def))
	for item in items:
		if item is GridEquipmentItemDef and item_upgrade_config.get_upgrade_def(item.id) == null:
			problems.append(
				(
					'Item "%s": hat keinen Upgrade-Eintrag (steps leer heißt "nicht verbesserbar").'
					% item.id
				)
			)
	return problems


func _find_upgrade_reference_problems(upgrade_def: ItemUpgradeDef) -> Array[String]:
	var problems: Array[String] = []
	var prefix := 'Upgrade "%s"' % upgrade_def.item_id
	if (
		not upgrade_def.item_id.is_empty()
		and not get_item(upgrade_def.item_id) is GridEquipmentItemDef
	):
		problems.append("%s: kein Ausrüstungs-Item." % prefix)

	for step_index in upgrade_def.steps.size():
		var step := upgrade_def.steps[step_index]
		if step == null:
			continue
		for cost_entry in step.cost:
			if cost_entry == null or cost_entry.item_id.is_empty():
				continue
			if get_item(cost_entry.item_id) == null:
				problems.append(
					(
						'%s, Schritt %d: Kosten-Item "%s" ist unbekannt.'
						% [prefix, step_index + 1, cost_entry.item_id]
					)
				)
	return problems


## Die Bosse: jede ID kommt nur einmal vor, jeder Eintrag prüft sich selbst.
func _validate_boss_encounters() -> Array[String]:
	var problems: Array[String] = []
	var seen_boss_ids: Dictionary[String, bool] = {}
	for encounter_index in boss_encounters.size():
		var encounter := boss_encounters[encounter_index]
		if encounter == null:
			problems.append("boss_encounters[%d] fehlt." % encounter_index)
			continue
		for problem in encounter.validate():
			problems.append('Boss "%s": %s' % [encounter.boss_id, problem])
		if seen_boss_ids.has(encounter.boss_id):
			problems.append('doppelte boss_id "%s" in boss_encounters.' % encounter.boss_id)
		seen_boss_ids[encounter.boss_id] = true
		problems.append_array(_find_boss_affix_problems(encounter))
		if encounter.material_loot != null:
			problems.append_array(
				_find_loot_table_reference_problems(
					encounter.material_loot, 'Boss "%s": material_loot' % encounter.boss_id, null
				)
			)
	if boss_affixes != null:
		_append_prefixed(problems, "boss_affixes", boss_affixes.validate())
	return problems


## Jede Affix-ID der Stufen eines Bosses steht im Pool.
func _find_boss_affix_problems(encounter: BossEncounterConfig) -> Array[String]:
	var problems: Array[String] = []
	if encounter.tiers == null:
		return problems
	for tier in range(1, encounter.tiers.get_tier_count() + 1):
		var tier_def := encounter.tiers.get_tier(tier)
		if tier_def == null:
			continue
		for affix_id in tier_def.affix_ids:
			if boss_affixes == null or boss_affixes.get_affix(affix_id) == null:
				problems.append(
					(
						'Boss "%s", Stufe %d: Affix "%s" gibt es nicht.'
						% [encounter.boss_id, tier, affix_id]
					)
				)
	return problems


## Die Beutetabellen gegen die Item-Liste (validateBossLootTables in TheIdle plus "jedes Boss-Item
## steht in ITEM_DEFS und hat Stat-Werte"): jede `boss_id` kommt nur einmal vor und gehört zu einem
## Boss aus `boss_encounters` (ein Boss darf aber ohne Tabelle sein), jedes Beuteteil kommt nur
## einmal vor, und jedes Beuteteil ist eine Ausrüstung aus `items` (damit hat es Form und Stats als
## Pflichtfelder). Was eine Tabelle allein prüfen kann, steht in `BossLootTable.validate()`.
func _validate_boss_loot() -> Array[String]:
	var problems: Array[String] = []
	var seen_boss_ids: Dictionary[String, bool] = {}
	var table_by_item_id: Dictionary[String, String] = {}
	for table_index in boss_loot_tables.size():
		var loot_table := boss_loot_tables[table_index]
		if loot_table == null:
			problems.append("boss_loot_tables[%d] fehlt." % table_index)
			continue
		var prefix := 'Beute "%s"' % loot_table.boss_id
		_append_prefixed(problems, prefix, loot_table.validate())
		if seen_boss_ids.has(loot_table.boss_id):
			problems.append('doppelte boss_id "%s".' % loot_table.boss_id)
		seen_boss_ids[loot_table.boss_id] = true
		if get_boss_encounter(loot_table.boss_id) == null:
			problems.append("%s: der Boss steht nicht in boss_encounters." % prefix)

		for drop in loot_table.drops:
			if drop == null or drop.item_id.is_empty():
				continue
			if not get_item(drop.item_id) is GridEquipmentItemDef:
				problems.append('%s: "%s" ist kein Ausrüstungs-Item.' % [prefix, drop.item_id])
			var first_boss_id: String = table_by_item_id.get(drop.item_id, loot_table.boss_id)
			if first_boss_id != loot_table.boss_id:
				problems.append(
					(
						'%s: "%s" steht schon in der Beute von "%s".'
						% [prefix, drop.item_id, first_boss_id]
					)
				)
			table_by_item_id[drop.item_id] = first_boss_id
	return problems


## Die Crafting-Qualität (PRD Crafting-Qualität): Stufen-Config und Effekt-Pool prüfen sich selbst.
func _validate_quality() -> Array[String]:
	var problems: Array[String] = []
	if quality_config == null:
		problems.append("quality_config fehlt.")
	else:
		_append_prefixed(problems, "quality_config", quality_config.validate())

	if artwork_effect_pool == null:
		problems.append("artwork_effect_pool fehlt.")
	else:
		_append_prefixed(problems, "artwork_effect_pool", artwork_effect_pool.validate())
	if forge_artwork_effect_pool != null:
		_append_prefixed(
			problems, "forge_artwork_effect_pool", forge_artwork_effect_pool.validate()
		)
		if artwork_effect_pool != null:
			for entry in forge_artwork_effect_pool.entries:
				if entry != null and entry.effect != null:
					if artwork_effect_pool.get_effect(entry.effect.id) != null:
						problems.append(
							'Kunstwerk-Effekt "%s" steht in beiden Pools.' % entry.effect.id
						)
	return problems


## Der Dungeon (`validateEnemyDrops` in dungeon-enemies.config.ts in TheIdle): `DungeonContent`
## prüft sich und die Verweise seiner Teile; hier die Verweise auf die Items. Jeder Drop eines
## Gegners nennt ein Item, das es gibt, und keine Ausrüstung: Ausrüstung liegt nur in den Rastern,
## das Mengen-Inventar nimmt nur Rohstoffe und Barren. Dass Chance und Menge stimmen, prüft
## `ItemDropDef.validate()`.
func _validate_dungeon() -> Array[String]:
	var problems: Array[String] = []
	if dungeon == null:
		problems.append("dungeon fehlt.")
		return problems

	_append_prefixed(problems, "dungeon", dungeon.validate())
	for enemy_def in dungeon.enemies:
		if enemy_def != null:
			problems.append_array(_find_drop_reference_problems(enemy_def))
	for dungeon_def in dungeon.dungeons:
		var requirement := dungeon_def.unlock_requirement if dungeon_def != null else null
		if (
			requirement != null
			and requirement.kind == DungeonUnlockRequirement.Kind.BOSS_DEFEATED
			and not requirement.boss_id.is_empty()
			and get_boss_encounter(requirement.boss_id) == null
		):
			problems.append(
				(
					'dungeon: Dungeon "%s": unlock_requirement: Boss "%s" ist unbekannt.'
					% [dungeon_def.id, requirement.boss_id]
				)
			)
	for dungeon_def in dungeon.dungeons:
		if dungeon_def == null or dungeon_def.loot == null:
			continue
		var named_tables := dungeon_def.loot.get_named_tables()
		for table_name in named_tables:
			problems.append_array(
				_find_loot_table_reference_problems(
					named_tables[table_name],
					'dungeon: Dungeon "%s": %s' % [dungeon_def.id, table_name],
					dungeon.pity_rules
				)
			)
	if dungeon.treasure_goblin != null and dungeon.treasure_goblin.spill_table != null:
		problems.append_array(
			_find_loot_table_reference_problems(
				dungeon.treasure_goblin.spill_table, "dungeon: treasure_goblin: spill_table", null
			)
		)
	return problems


## Die Einträge einer Beute-Tabelle: bekannte Items, keine Ausrüstung (wie die Gegner-Drops), und
## jeder `pity_key` hat eine Regel in `pity_rules` (`null` = hier gibt es keinen Pech-Ausgleich).
func _find_loot_table_reference_problems(
	table: LootTableDef, prefix: String, pity_rules: PityRulesConfig
) -> Array[String]:
	var problems: Array[String] = []
	for entry in table.get_all_entries():
		if entry.item_id.is_empty():
			continue
		if consumables != null and consumables.has_consumable(entry.item_id):
			continue
		var dropped_item := get_item(entry.item_id)
		if dropped_item == null:
			problems.append('%s: "%s" ist ein unbekanntes Item.' % [prefix, entry.item_id])
		elif dropped_item is GridEquipmentItemDef:
			problems.append(
				'%s: "%s" ist Ausrüstung; nur Rohstoffe können droppen.' % [prefix, entry.item_id]
			)
		if entry.pity_key.is_empty():
			continue
		if pity_rules == null or pity_rules.find_rule(entry.pity_key) == null:
			problems.append('%s: pity_key "%s" hat keine Regel.' % [prefix, entry.pity_key])
	return problems


func _find_drop_reference_problems(enemy_def: EnemyDef) -> Array[String]:
	var problems: Array[String] = []
	for drop_index in enemy_def.drops.size():
		var drop := enemy_def.drops[drop_index]
		if drop == null or drop.item_id.is_empty():
			continue
		var prefix := 'dungeon: Gegner "%s": drops[%d]' % [enemy_def.id, drop_index]
		var dropped_item := get_item(drop.item_id)
		if dropped_item == null:
			problems.append('%s: "%s" ist ein unbekanntes Item.' % [prefix, drop.item_id])
		elif dropped_item is GridEquipmentItemDef:
			problems.append(
				'%s: "%s" ist Ausrüstung; nur Rohstoffe können droppen.' % [prefix, drop.item_id]
			)
	return problems


## Prüft eine Rezept-Liste: leere Einträge, das Rezept selbst, doppelte IDs, die Items der Ausgabe
## und der Zutaten sowie das benötigte Level gegen das Höchstlevel des Skills.
func _validate_recipes(
	recipes: Array[RecipeDef], recipe_label: String, skill_config: SkillConfig
) -> Array[String]:
	var problems: Array[String] = []
	var seen_ids: Dictionary[String, bool] = {}
	for recipe_index in recipes.size():
		var recipe := recipes[recipe_index]
		if recipe == null:
			problems.append("%s[%d] fehlt." % [recipe_label, recipe_index])
			continue
		var prefix := '%s "%s"' % [recipe_label, recipe.id]
		_append_prefixed(problems, prefix, recipe.validate())
		_append_prefixed(problems, prefix, _find_reference_problems(recipe, skill_config))
		if seen_ids.has(recipe.id):
			problems.append('doppelte %s-ID "%s".' % [recipe_label, recipe.id])
		seen_ids[recipe.id] = true
	return problems


func _find_reference_problems(recipe: RecipeDef, skill_config: SkillConfig) -> Array[String]:
	var problems: Array[String] = []
	if not recipe.output_item_id.is_empty():
		var output_item := get_item(recipe.output_item_id)
		if output_item == null:
			problems.append('output_item_id "%s" ist kein bekanntes Item.' % recipe.output_item_id)
		else:
			var output_problem := recipe.describe_output_problem(output_item)
			if not output_problem.is_empty():
				problems.append(output_problem)

	for input_index in recipe.inputs.size():
		var recipe_input := recipe.inputs[input_index]
		if recipe_input == null or recipe_input.item_id.is_empty():
			continue
		if get_item(recipe_input.item_id) == null:
			problems.append(
				'inputs[%d]: Item "%s" ist unbekannt.' % [input_index, recipe_input.item_id]
			)

	if skill_config != null and recipe.required_level > skill_config.max_level:
		problems.append(
			(
				"required_level (%d) liegt über dem Höchstlevel %d des Skills."
				% [recipe.required_level, skill_config.max_level]
			)
		)
	return problems


## Jedes Teil einer Referenzfigur ist Ausrüstung ohne Rahmen und hat seine Upgrade-Stufe, jeder
## Rahmen ist ein Rahmen mit bekanntem Typ, jeder Talent-Knoten steht im Baum.
func _validate_reference_characters() -> Array[String]:
	var problems: Array[String] = []
	for figure in balancing.reference_characters:
		if figure == null:
			continue
		var prefix := 'Referenzfigur "%s"' % figure.display_name
		for gear_def in figure.gear:
			if gear_def == null:
				continue
			var equipment := get_item(gear_def.item_id) as GridEquipmentItemDef
			if equipment == null or equipment.frame != null:
				problems.append(
					'%s: "%s" ist keine Ausrüstung ohne Rahmen.' % [prefix, gear_def.item_id]
				)
				continue
			var steps: Array[ItemUpgradeStepDef] = []
			if item_upgrade_config != null:
				steps = item_upgrade_config.get_steps(gear_def.item_id)
			if gear_def.upgrade_level > steps.size():
				problems.append(
					(
						'%s: "%s" hat nur %d Upgrade-Stufen (verlangt %d).'
						% [prefix, gear_def.item_id, steps.size(), gear_def.upgrade_level]
					)
				)
		for frame_def in figure.frames:
			var frame_item := get_item(frame_def.item_id) as GridEquipmentItemDef
			if frame_item == null or frame_item.frame == null:
				problems.append('%s: "%s" ist kein Rahmen.' % [prefix, frame_def.item_id])
			if frame_types == null or frame_types.get_type(frame_def.type_id) == null:
				problems.append('%s: Rahmen-Typ "%s" gibt es nicht.' % [prefix, frame_def.type_id])
		for node_id in figure.talent_node_ids:
			if mastery == null or mastery.find_node(node_id) == null:
				problems.append('%s: Talent-Knoten "%s" gibt es nicht.' % [prefix, node_id])
		problems.append_array(_find_passive_node_problems(prefix, figure.passive_nodes))
	return problems


## Die Knoten des Passivbaums einer Referenzfigur müssen existieren und mit dem Start verbunden
## sein.
func _find_passive_node_problems(prefix: String, node_ids: PackedStringArray) -> Array[String]:
	var problems: Array[String] = []
	if passive_tree == null:
		return problems
	var tree := PassiveTree.build(passive_tree)
	var connected := PassiveAllocation.keep_connected(tree, node_ids)
	for node_id in node_ids:
		if not connected.has(node_id):
			problems.append(
				'%s: Knoten "%s" gibt es nicht oder er hängt nicht am Start.' % [prefix, node_id]
			)
	return problems


func _append_prefixed(
	problems: Array[String], prefix: String, child_problems: Array[String]
) -> void:
	for child_problem in child_problems:
		problems.append("%s: %s" % [prefix, child_problem])
