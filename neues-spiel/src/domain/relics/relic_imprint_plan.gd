class_name RelicImprintPlan
extends Outcome
## Ein gültiges Prägen oder Umprägen (`RelicImprint`): wohin, welches Relikt mit welchem Wurf,
## woher (Lager-Instanz oder Sockel eines anderen Items), Kosten und XP.

## Das Item, das das Relikt bekommt.
var item_instance_id: String
## Das Relikt mit seinen Würfen.
var minted: MintedRelic
## Die Lager-Instanz des Relikts beim Prägen (leer beim Umprägen).
var relic_instance_id: String
## Überprägen: das geprägte Relikt an dieser Stelle wird ersetzt (-1 = an freie Sockel).
var replaced_index: int
## Umprägen: das Item, von dem das Relikt kommt (leer beim Prägen), und seine Stelle dort.
var source_instance_id: String = ""
var source_index: int = -1
## Kosten und Juwelier-XP.
var cost: Array[RecipeInput] = []
var xp: int


func _init() -> void:
	super(true, "", "")


static func create(
	target_instance_id: String,
	new_minted: MintedRelic,
	new_relic_instance_id: String,
	new_replaced_index: int,
	new_cost: Array[RecipeInput],
	new_xp: int
) -> RelicImprintPlan:
	var plan := RelicImprintPlan.new()
	plan.item_instance_id = target_instance_id
	plan.minted = new_minted
	plan.relic_instance_id = new_relic_instance_id
	plan.replaced_index = new_replaced_index
	plan.cost = new_cost
	plan.xp = new_xp
	return plan
