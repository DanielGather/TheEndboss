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

var _shown_signature: String = ""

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
	consumed_ids: Array[String] = [],
	notes: Dictionary[String, String] = {}
) -> void:
	var signature := _build_signature(options, stacks, consumed_ids) + str(notes)
	if signature == _shown_signature:
		return
	_shown_signature = signature
	for old_entry in _row.get_children():
		_row.remove_child(old_entry)
		old_entry.queue_free()
	for option in options:
		var entry := entry_scene.instantiate() as UpgradeBarEntry
		_row.add_child(entry)
		entry.show_upgrade(
			option, stacks.get(option.id, 1), consumed_ids.has(option.id), ui_config, upgrade_pool
		)
		if notes.has(option.id):
			entry.tooltip_text += "\n" + notes[option.id]


## Die gewählten Upgrades eines Laufs mit ihren Stufen, in der Reihenfolge der ersten Wahl (eine
## Verschmelzung ersetzt ihre Voraussetzungen und nimmt deren Platz in der Leiste).
func show_run_upgrades(upgrades: RunUpgradeState, abilities: DungeonAbilitiesConfig) -> void:
	var stacks := upgrades.get_pick_counts()
	var shown_options: Array[AbilityUpgradeOption] = []
	var consumed_ids: Array[String] = []
	for option_id in stacks:
		var option := abilities.get_upgrade(option_id)
		if option == null or upgrades.is_replaced(option_id):
			continue
		shown_options.append(
			CardLabels.resolve(option, abilities, upgrades.build.get_start_element())
		)
		if (
			upgrades.is_effect_consumed(option.effect)
			or _is_kept_effect_consumed(option, upgrades, abilities)
		):
			consumed_ids.append(option_id)
	var notes: Dictionary[String, String] = {}
	if upgrades.phoenix_recharge_remaining_ms > 0.0:
		var seconds := ceili(upgrades.phoenix_recharge_remaining_ms / 1000.0)
		for option in shown_options:
			if option.keeps_required_effects:
				notes[option.id] = ui_config.recharge_note_format.format({"seconds": str(seconds)})
	show_upgrades(shown_options, stacks, consumed_ids, notes)


## Eine Verschmelzung, die die Wirkung ihrer Voraussetzungen behält (Ewige Glut), gilt als
## verbraucht, solange einer ihrer Effekte verbraucht ist (die Phönixasche lädt auf).
static func _is_kept_effect_consumed(
	option: AbilityUpgradeOption, upgrades: RunUpgradeState, abilities: DungeonAbilitiesConfig
) -> bool:
	if not option.keeps_required_effects:
		return false
	for required_id in option.fusion_requires_ids:
		var required := abilities.get_upgrade(required_id)
		if required != null and upgrades.is_effect_consumed(required.effect):
			return true
	return false


## Die Einträge von links nach rechts.
func get_entries() -> Array[UpgradeBarEntry]:
	var entries: Array[UpgradeBarEntry] = []
	for child in _row.get_children():
		entries.append(child as UpgradeBarEntry)
	return entries


## Wodurch sich die gezeigten Einträge unterscheiden. Die Welt fragt jedes Bild; neu gebaut wird nur
## bei einer Änderung.
func _build_signature(
	options: Array[AbilityUpgradeOption],
	stacks: Dictionary[String, int],
	consumed_ids: Array[String]
) -> String:
	var parts: Array[String] = []
	for option in options:
		parts.append(
			"%s:%d:%s" % [option.id, stacks.get(option.id, 1), consumed_ids.has(option.id)]
		)
	return ",".join(parts)
