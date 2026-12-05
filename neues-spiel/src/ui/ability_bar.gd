class_name AbilityBar
extends HBoxContainer
## Die Fähigkeitenleiste unten im Boss-Kampf: je Platz der `AbilityBarConfig` ein `AbilitySlot`
## (Symbol und Taste), von links nach rechts. Heute liegen der Start-Zauber (`fire`, mit dem Bild
## des Zaubers) und Blink (`blink`) darauf, auf Rechtsklick (`ability_secondary`) der gebundene
## Zauber eines Boss-Stabs mit der Sperrzeit seiner Auslöser-Rune (PRD Zauber, Auslöser, Runenwörter
## 5.1, Etappe 12); 1, 2, 3 (`ability_1` bis `ability_3`) sind frei und für spätere Fähigkeiten
## vorbereitet.
##
## Ein Baustein: Er kennt weder den `GameState` noch die Arena. Die Arena gibt ihm je Frame die
## Abklingzeit jeder Fähigkeit (`show_cooldown`); eine Fähigkeit ohne Platz wird übergangen. Er
## fängt keine Klicks.

## Die Plätze und ihr Aussehen.
@export var config: AbilityBarConfig
## Die Szene eines Platzes (`AbilitySlot`).
@export var slot_scene: PackedScene

var _slots: Array[AbilitySlot] = []
## Wie oft der Auslöser beim letzten Zeigen gezündet hatte (ein neues Mal lässt den Platz blitzen).
var _bound_fire_count: int = 0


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


## Zeigt auf dem Platz des Start-Zaubers das Bild dieses Zaubers und seine Abklingzeit.
func show_start_spell(ability_id: DungeonAbility.Id, cooldown: AbilityCooldown) -> void:
	var slot := find_slot(AbilityBarSlotDef.Ability.START_SPELL)
	if slot == null:
		return
	slot.show_icon(config.start_spell_icons.get(ability_id))
	slot.show_cooldown(cooldown.get_progress(), cooldown.get_remaining_ms())


## Zeigt die Abklingzeit dieser Fähigkeit auf ihrem Platz. Hat sie keinen, geschieht nichts.
func show_cooldown(ability: AbilityBarSlotDef.Ability, cooldown: AbilityCooldown) -> void:
	var slot := find_slot(ability)
	if slot == null:
		return
	slot.show_cooldown(cooldown.get_progress(), cooldown.get_remaining_ms())


## Zeigt auf dem Platz des gebundenen Zaubers sein Bild und die Sperrzeit seiner Auslöser-Rune
## (`trigger`); hat sie seit dem letzten Mal gezündet, blitzt der Platz. `null`: kein gebundener
## Zauber, der Platz sieht frei aus (`hide_unused_bound_slot`: ausgeblendet).
func show_bound_spell(trigger: TriggerRuneState) -> void:
	var slot := find_slot(AbilityBarSlotDef.Ability.BOUND_SPELL)
	if slot == null:
		return
	slot.visible = trigger != null or not config.hide_unused_bound_slot
	slot.set_available(trigger != null)
	if trigger == null:
		_bound_fire_count = 0
		return
	slot.show_icon(config.get_spell_icon(trigger.get_spell_id()))
	slot.show_cooldown(trigger.get_lockout_progress(), trigger.get_lockout_left_ms())
	if trigger.get_fire_count() > _bound_fire_count:
		var color := config.get_bound_flash_color(InterfaceService.is_flashing_reduced())
		slot.flash(color, config.bound_flash_ms)
	_bound_fire_count = trigger.get_fire_count()
