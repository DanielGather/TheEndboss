@abstract class_name RecipeDef
extends Resource
## Basis aller Rezepte. Schmelzen und Schmieden haben je eine eigene Klasse (Regel 4):
## `SmeltingRecipeDef` (Menge Rohstoff -> Menge Barren) und `SmithingRecipeDef` (Barren -> genau
## ein Ausrüstungsstück). Welcher Skill ein Rezept herstellt, ergibt sich aus der Klasse.
##
## Beide stellen sofort her, es gibt keine Produktionszeit (Umplanung "kein Idle-Spiel"). Wie
## viele Stat-Boni das Ergebnis hat, steht am Ausrüstungs-Item selbst, nicht im Rezept.

@export_group("Rezept")
## Eindeutige ID des Rezepts (z. B. "smelt_ingot_copper").
@export var id: String = ""
## ID des hergestellten Items.
@export var output_item_id: String = ""
## Benötigtes Level im Skill des Rezepts. Mindestens 1.
@export var required_level: int = 1
## XP, die ein Herstellen im Skill gibt. Ganze Zahl größer als 0 (kein Centi-XP).
@export var xp_reward: int = 0
## Benötigte Zutaten. Mindestens eine.
@export var inputs: Array[RecipeInput] = []

## Der Skill, in dem dieses Rezept hergestellt wird.
@abstract func get_skill_type() -> Skills.SkillType

## Wie viele Stück ein Herstellen ergibt.
@abstract func get_output_quantity() -> int

## Warum `output_item` als Ergebnis dieses Rezepts nicht taugt, oder ein leerer Text, wenn es
## passt. `GameContent` ruft das auf, sobald das Item zur `output_item_id` gefunden ist.
@abstract func describe_output_problem(output_item: ItemDef) -> String


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Items existieren, doppelte IDs und
## ob das Level in den Skill passt, prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id.is_empty():
		problems.append("id fehlt.")
	if output_item_id.is_empty():
		problems.append("output_item_id fehlt.")
	if required_level < 1:
		problems.append("required_level muss mindestens 1 sein (ist %d)." % required_level)
	if xp_reward <= 0:
		problems.append("xp_reward muss größer als 0 sein (ist %d)." % xp_reward)

	if inputs.is_empty():
		problems.append("inputs ist leer: ein Rezept braucht mindestens eine Zutat.")
	for input_index in inputs.size():
		var recipe_input := inputs[input_index]
		if recipe_input == null:
			problems.append("inputs[%d] fehlt." % input_index)
			continue
		for input_problem in recipe_input.validate():
			problems.append("inputs[%d]: %s" % [input_index, input_problem])
	return problems
