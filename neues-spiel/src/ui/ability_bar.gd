class_name AbilityBar
extends HBoxContainer
## Die Fähigkeitenleiste unten im Boss-Kampf: je Platz der `AbilityBarConfig` ein `AbilitySlot`
## (Symbol und Taste), von links nach rechts. Heute liegen Feuerball (`fire`) und Blink (`blink`)
## darauf; Rechtsklick (`ability_secondary`) und 1, 2, 3 (`ability_1` bis `ability_3`) sind frei und
## für spätere Fähigkeiten vorbereitet.
##
## Ein Baustein: Er kennt weder den `GameState` noch die Arena. Die Arena gibt ihm je Frame die
## Abklingzeit jeder Fähigkeit (`show_cooldown`); eine Fähigkeit ohne Platz wird übergangen. Er
## fängt keine Klicks.

## Die Plätze und ihr Aussehen.
@export var config: AbilityBarConfig
## Die Szene eines Platzes (`AbilitySlot`).
@export var slot_scene: PackedScene

var _slots: Array[AbilitySlot] = []


func _ready() -> void:
	for slot_def in config.slots:
		var slot := slot_scene.instantiate() as AbilitySlot
		slot.show_slot(slot_def, config)
		add_child(slot)
		_slots.append(slot)


## Die Plätze von links nach rechts.
func get_slots() -> Array[AbilitySlot]:
	return _slots.duplicate()


## Der Platz dieser Fähigkeit (`null`, wenn sie keinen hat; `NONE` ist keine Fähigkeit).
func find_slot(ability: AbilityBarSlotDef.Ability) -> AbilitySlot:
	if ability == AbilityBarSlotDef.Ability.NONE:
		return null
	for slot in _slots:
		if slot.get_slot_def().ability == ability:
			return slot
	return null


## Zeigt die Abklingzeit dieser Fähigkeit auf ihrem Platz. Hat sie keinen, geschieht nichts.
func show_cooldown(ability: AbilityBarSlotDef.Ability, cooldown: AbilityCooldown) -> void:
	var slot := find_slot(ability)
	if slot == null:
		return
	slot.show_cooldown(cooldown.get_progress(), cooldown.get_remaining_ms())
