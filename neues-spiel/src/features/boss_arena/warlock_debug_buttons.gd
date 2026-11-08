class_name WarlockDebugButtons
extends HBoxContainer
## Kleine Knöpfe unten rechts im Boss-Kampf gegen den Warlock (nur im Debug-Build): Sie lösen
## Arkankugel, Feuerwand, Strahlenkreuz und Wut sofort aus, wie die Debug-Tasten. Die Knöpfe nehmen
## keinen Fokus (Leertaste blinkt weiter) und melden nur den Wunsch (Call down, signal up).

## Ein Knopf wurde gedrückt.
signal trigger_requested(trigger: WarlockBoss.DebugTrigger)

## Beschriftung je Auslöser.
const LABELS: Dictionary[WarlockBoss.DebugTrigger, String] = {
	WarlockBoss.DebugTrigger.ORB: "Kugel",
	WarlockBoss.DebugTrigger.WALL: "Wand",
	WarlockBoss.DebugTrigger.BEAMS: "Kreuz",
	WarlockBoss.DebugTrigger.ENRAGE: "Wut",
}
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
	for trigger: WarlockBoss.DebugTrigger in LABELS:
		var button := Button.new()
		button.text = LABELS[trigger]
		button.focus_mode = Control.FOCUS_NONE
		button.theme_type_variation = &"SecondaryButton"
		button.pressed.connect(trigger_requested.emit.bind(trigger))
		add_child(button)
