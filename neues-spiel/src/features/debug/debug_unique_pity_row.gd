class_name DebugUniquePityRow
extends HFlowContainer
## Die Zeile „Pech-Ausgleich der Unikate“ im Debug-Item-Geber (PRD Boss-Ressourcen und Unikate 7):
## je Unikat ein Feld mit seinem Zähler (Siege auf seiner Stufe ohne Fund) und „Setzen“
## (`GameState.debug_set_loot_pity`). Steht der Zähler auf dem Wert der Regel, ist der nächste Sieg
## ein sicherer Fund. Nur im Debug-Build: Der Geber, der die Zeile anlegt, entfernt sich sonst
## selbst.

var _fields: Dictionary[String, SpinBox] = {}


func _ready() -> void:
	var rules := GameState.game_content.dungeon.pity_rules
	for item in GameState.game_content.items:
		var equipment := item as GridEquipmentItemDef
		if equipment == null or not equipment.is_unique():
			continue
		var rule := rules.find_rule(equipment.id)
		if rule == null:
			continue
		var caption := Label.new()
		caption.text = (
			"Pech-Ausgleich %s (%d = nächster Sieg sicher):"
			% [item.display_name, rule.guarantee_after]
		)
		add_child(caption)
		var field := SpinBox.new()
		field.min_value = 0
		field.max_value = rule.guarantee_after
		field.value = GameState.get_meta_progression().loot_pity.get(equipment.id, 0)
		add_child(field)
		_fields[equipment.id] = field
		var set_button := Button.new()
		set_button.text = "Setzen"
		set_button.theme_type_variation = &"SecondaryButton"
		set_button.pressed.connect(func() -> void: set_misses(equipment.id, int(field.value)))
		add_child(set_button)


## Setzt den Zähler dieses Unikats (auch für Tests).
func set_misses(item_id: String, misses: int) -> Outcome:
	if _fields.has(item_id):
		_fields[item_id].set_value_no_signal(misses)
	return GameState.debug_set_loot_pity(item_id, misses)
