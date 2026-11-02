class_name UpgradeBar
extends Control
## Die Leiste der gewählten Upgrades am linken unteren Rand des Dungeons (PRD Fähigkeiten-Upgrades
## 12.2): je Upgrade ein `UpgradeBarEntry` in der Reihenfolge der ersten Wahl. Ein Baustein: Er
## kennt weder Spiel noch Welt; die Welt gibt ihm die Optionen mit Stufe. Er fängt nur Klicks auf
## die Einträge (für den Tooltip), der Rest des Bildschirms bleibt frei.

## Texte, Maße und Farben der Einträge.
@export var ui_config: DungeonUiConfig
## Farben der Seltenheiten.
@export var upgrade_pool: UpgradePoolConfig
## Die Szene eines Eintrags.
@export var entry_scene: PackedScene

@onready var _margin: MarginContainer = %Margin
@onready var _row: HFlowContainer = %Row


func _ready() -> void:
	for side: StringName in [&"margin_left", &"margin_bottom"]:
		_margin.add_theme_constant_override(side, ui_config.upgrade_bar_margin_px)
	_row.add_theme_constant_override(&"h_separation", ui_config.upgrade_bar_gap_px)
	_row.add_theme_constant_override(&"v_separation", ui_config.upgrade_bar_gap_px)


## Zeigt diese Upgrades mit ihren Stufen (Option-ID → Stufe). `consumed_ids` sind die verbrauchten.
func show_upgrades(
	options: Array[AbilityUpgradeOption],
	stacks: Dictionary[String, int],
	consumed_ids: Array[String] = []
) -> void:
	for old_entry in _row.get_children():
		_row.remove_child(old_entry)
		old_entry.queue_free()
	for option in options:
		var entry := entry_scene.instantiate() as UpgradeBarEntry
		_row.add_child(entry)
		entry.show_upgrade(
			option, stacks.get(option.id, 1), consumed_ids.has(option.id), ui_config, upgrade_pool
		)


## Die Einträge von links nach rechts.
func get_entries() -> Array[UpgradeBarEntry]:
	var entries: Array[UpgradeBarEntry] = []
	for child in _row.get_children():
		entries.append(child as UpgradeBarEntry)
	return entries
