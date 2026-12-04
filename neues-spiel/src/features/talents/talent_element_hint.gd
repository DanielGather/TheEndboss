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
