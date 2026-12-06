class_name RecipeUnlockCheck
extends RefCounted
## Was die Freischaltung eines Rezepts (`RecipeDef.unlock_requirement`) nur zusammen mit dem
## übrigen Inhalt prüfen kann: die Voraussetzung selbst, ihr Text (ein Rezept hat keinen
## Standardtext wie die Dungeon-Auswahl) und ob es den genannten Dungeon mit dieser Stufe oder den
## genannten Boss gibt. Aus `GameContent.validate()` je Rezept aufgerufen.


static func find_problems(recipe: RecipeDef, content: GameContent) -> Array[String]:
	var problems: Array[String] = []
	var requirement := recipe.unlock_requirement
	if requirement == null:
		return problems
	for problem in requirement.validate():
		problems.append("unlock_requirement: %s" % problem)
	if requirement.locked_text.strip_edges().is_empty():
		problems.append("unlock_requirement: locked_text fehlt.")

	if requirement.kind == DungeonUnlockRequirement.Kind.BOSS_DEFEATED:
		if (
			not requirement.boss_id.strip_edges().is_empty()
			and content.get_boss_encounter(requirement.boss_id) == null
		):
			problems.append('unlock_requirement: Boss "%s" ist unbekannt.' % requirement.boss_id)
		return problems

	if requirement.dungeon_id.is_empty() or content.dungeon == null:
		return problems
	var required_dungeon := content.dungeon.get_dungeon(requirement.dungeon_id)
	if required_dungeon == null:
		problems.append('unlock_requirement: Dungeon "%s" ist unbekannt.' % requirement.dungeon_id)
	elif not required_dungeon.has_tier(requirement.tier):
		problems.append(
			(
				'unlock_requirement: Dungeon "%s" hat keine Stufe %d.'
				% [requirement.dungeon_id, requirement.tier]
			)
		)
	return problems
