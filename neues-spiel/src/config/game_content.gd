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

@export_group("Items")
## Alle Items: Rohstoffe, Barren und Ausrüstung.
@export var items: Array[ItemDef] = []

@export_group("Rezepte")
## Alle Schmelz-Rezepte.
@export var smelting_recipes: Array[SmeltingRecipeDef] = []
## Alle Schmiede-Rezepte.
@export var smithing_recipes: Array[SmithingRecipeDef] = []


## Das Item mit dieser ID, oder null, wenn es keins gibt.
func get_item(item_id: String) -> ItemDef:
	for item in items:
		if item != null and item.id == item_id:
			return item
	return null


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


func get_skill_config(skill_type: Skills.SkillType) -> SkillConfig:
	var skill_config: SkillConfig = null
	match skill_type:
		Skills.SkillType.SMELTING:
			skill_config = smelting_skill
		Skills.SkillType.SMITHING:
			skill_config = smithing_skill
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


## Prüft sich selbst und alle Verweise (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_validate_configs())
	problems.append_array(_validate_items())

	var smelting_recipe_list: Array[RecipeDef] = []
	smelting_recipe_list.assign(smelting_recipes)
	problems.append_array(_validate_recipes(smelting_recipe_list, "Schmelz-Rezept", smelting_skill))

	var smithing_recipe_list: Array[RecipeDef] = []
	smithing_recipe_list.assign(smithing_recipes)
	problems.append_array(
		_validate_recipes(smithing_recipe_list, "Schmiede-Rezept", smithing_skill)
	)
	return problems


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

	for skill_type: Skills.SkillType in Skills.SkillType.values():
		var skill_config := get_skill_config(skill_type)
		var skill_label := "Skill %s" % Skills.get_key_name(skill_type)
		if skill_config == null:
			problems.append("%s: Config fehlt." % skill_label)
		else:
			_append_prefixed(problems, skill_label, skill_config.validate())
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


func _append_prefixed(
	problems: Array[String], prefix: String, child_problems: Array[String]
) -> void:
	for child_problem in child_problems:
		problems.append("%s: %s" % [prefix, child_problem])
