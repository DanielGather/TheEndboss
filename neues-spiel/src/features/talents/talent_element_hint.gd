class_name TalentElementHint
extends RefCounted
## Der Hinweis an einem Talent, das mit dem Element des Zaubers nicht wirkt (PRD Elemente und
## Zustände 6.2): Brand und Lauffeuer verstärken nur Feuer; wandelt eine Wechsel-Rune den Feuerball
## in Frost oder Blitz, steht am Talent „Wirkt nicht: Dein Zauber ist nicht Feuer.“


## Der Hinweis für `node`, wenn der Zauber in `converted_element` umgewandelt ist (`NONE` = nicht
## umgewandelt); leer, wenn das Talent wirkt.
static func describe(
	node: MasteryNodeDef,
	converted_element: Element.Kind,
	elements: ElementConfig,
	ui_config: MasteryUiConfig
) -> String:
	var required := node.get_required_element()
	if required == Element.Kind.NONE or converted_element == Element.Kind.NONE:
		return ""
	if converted_element == required:
		return ""
	var element_def := elements.get_element(required) if elements != null else null
	var element_name := element_def.display_name if element_def != null else ""
	return ui_config.element_mismatch_format.format({"element": element_name})


## Das Element, in das die Wechsel-Rune im Stab den Zauber umwandelt (`NONE` = keine).
static func get_converted_element() -> Element.Kind:
	var loadout := GameState.get_staff_loadout() as StaffLoadout
	return loadout.converted_element if loadout != null else Element.Kind.NONE


## Der Hinweis an den Talenten des Baums `tree_ability_id`, wenn ein anderer Start-Zauber im Stab
## steckt (PRD Kettenblitz/Pulsschlag 4.4: Feuerball-Talente wirken nicht mit dem Kettenblitz);
## leer, wenn der Baum zum Zauber im Stab gehört, auch als gebundener Zauber mit Auslöser (PRD
## Talentbäume der Zauber 4), oder kein Stab im aktiven Raster liegt.
static func describe_other_start_spell(
	tree_ability_id: StringName, ui_config: MasteryUiConfig
) -> String:
	var loadout := GameState.get_staff_loadout() as StaffLoadout
	if loadout == null or loadout.skill_rune.id == tree_ability_id:
		return ""
	if loadout.has_bound_spell() and loadout.bound_skill_rune.id == tree_ability_id:
		return ""
	var tree_rune := GameState.game_content.runes.get_skill_rune(tree_ability_id)
	# Ein Baum ohne eigene Fertigkeits-Rune (später z. B. Feuerwelle) hängt nicht am Start-Zauber.
	if tree_rune == null:
		return ""
	return (
		ui_config
		. other_start_spell_format
		. format(
			{
				"skill": loadout.skill_rune.display_name,
				"ability": tree_rune.display_name,
			}
		)
	)
