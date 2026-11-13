class_name SoulShepherdDebugControls
extends VBoxContainer
## Debug-Tasten und kleine Knöpfe unten rechts im Kampf gegen den Seelenhirten (nur im Debug-Build,
## PRD Boss3_Seelenhirte, Abschnitt 13), wie die des Warlock, aber untereinander (acht in einer
## Reihe verdecken die Fähigkeitenleiste): Opferseele, Knochengefängnis, Schildträger, Seelenflut,
## nächste Seelenernte, Phase 3, Berserker und „Spieler unverwundbar“. Tasten und Knöpfe melden nur
## den Wunsch (Call down, signal up); die Knöpfe nehmen keinen Fokus (Leertaste blinkt weiter). Die
## Tasten sind Actions der InputMap; F1 bis F8 steuern im Godot-Editor das laufende Spiel, deshalb
## liegen sie auf Buchstaben.

## Ein Knopf oder eine Taste löst eine Mechanik aus.
signal trigger_requested(trigger: SoulShepherdBoss.DebugTrigger)
## Der Knopf oder die Taste „Spieler unverwundbar“ wurde gedrückt.
signal invulnerability_toggle_requested

## Action und Beschriftung je Auslöser, in der Reihenfolge der Knöpfe.
const ACTIONS: Dictionary[SoulShepherdBoss.DebugTrigger, StringName] = {
	SoulShepherdBoss.DebugTrigger.SOUL: &"debug_shepherd_soul",
	SoulShepherdBoss.DebugTrigger.CAGE: &"debug_shepherd_cage",
	SoulShepherdBoss.DebugTrigger.BEARER: &"debug_shepherd_bearer",
	SoulShepherdBoss.DebugTrigger.FLOOD: &"debug_shepherd_flood",
	SoulShepherdBoss.DebugTrigger.HARVEST: &"debug_shepherd_harvest",
	SoulShepherdBoss.DebugTrigger.PHASE_THREE: &"debug_shepherd_phase_three",
	SoulShepherdBoss.DebugTrigger.BERSERK: &"debug_shepherd_berserk",
}
const LABELS: Dictionary[SoulShepherdBoss.DebugTrigger, String] = {
	SoulShepherdBoss.DebugTrigger.SOUL: "Seele (U)",
	SoulShepherdBoss.DebugTrigger.CAGE: "Käfig (I)",
	SoulShepherdBoss.DebugTrigger.BEARER: "Schildträger (O)",
	SoulShepherdBoss.DebugTrigger.FLOOD: "Flut (P)",
	SoulShepherdBoss.DebugTrigger.HARVEST: "Ernte (J)",
	SoulShepherdBoss.DebugTrigger.PHASE_THREE: "Phase 3 (K)",
	SoulShepherdBoss.DebugTrigger.BERSERK: "Berserker (L)",
}
const INVULNERABLE_ACTION: StringName = &"debug_invulnerable"
const INVULNERABLE_LABEL: String = "Unverwundbar (G)"
## Abstand zum Rand des Fensters in Pixeln.
const MARGIN_PX: float = 16.0


func _ready() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_right = -MARGIN_PX
	offset_bottom = -MARGIN_PX
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	for trigger: SoulShepherdBoss.DebugTrigger in LABELS:
		_add_button(LABELS[trigger]).pressed.connect(trigger_requested.emit.bind(trigger))
	_add_button(INVULNERABLE_LABEL).pressed.connect(invulnerability_toggle_requested.emit)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(INVULNERABLE_ACTION):
		get_viewport().set_input_as_handled()
		invulnerability_toggle_requested.emit()
		return
	for trigger: SoulShepherdBoss.DebugTrigger in ACTIONS:
		if event.is_action_pressed(ACTIONS[trigger]):
			get_viewport().set_input_as_handled()
			trigger_requested.emit(trigger)
			return


func _add_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.theme_type_variation = &"SecondaryButton"
	add_child(button)
	return button
