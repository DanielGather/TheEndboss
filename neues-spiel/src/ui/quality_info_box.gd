class_name QualityInfoBox
extends PanelContainer
## Die Infobox im Juwelier-Fenster (PRD Crafting-Qualität 7.1): die Qualitätsstufen mit Bonus und
## den aktuellen Chancen des gewählten Rezepts, der Mitleids-Stand und alle Kunstwerk-Effekte mit
## den echten Zahlen aus ihren Configs. Eine Szene für Tooltip und angepinntes Fenster. Alle Texte
## stehen in der `QualityConfig`, die Effekt-Erklärungen in den Effekt-Configs. Beim Juwelier
## stehen darunter die Rahmen-Typen mit Chance und Wirkung (Daniel 23.11.2026, Texte in der
## `FrameTypeConfig`, `FrameTypeTexts`).

## Kein Rezept gewählt: die Tabelle zeigt nur die Boni, keine Chancen.
const NO_RECIPE: int = -1

## Im Tooltip: die Effekte nur mit Name und Chance, keine Rahmen-Typen, dazu ein Hinweis aufs
## Fenster (sonst würde der Tooltip höher als der Bildschirm). Vor `show_info` setzen.
var is_compact: bool = false

var _tier_rows: Array[Array] = []
var _effect_entries: Array[Array] = []
var _frame_type_entries: Array[Array] = []

@onready var _title_label: Label = %TitleLabel
@onready var _tiers_heading: Label = %TiersHeading
@onready var _tier_grid: GridContainer = %TierGrid
@onready var _level_hint_label: Label = %LevelHintLabel
@onready var _pity_label: Label = %PityLabel
@onready var _effects_heading: Label = %EffectsHeading
@onready var _effect_list: GridContainer = %EffectList
@onready var _effects_hint_label: Label = %EffectsHintLabel
@onready var _frames_heading: Label = %FramesHeading
@onready var _frame_type_list: GridContainer = %FrameTypeList
@onready var _frames_hint_label: Label = %FramesHintLabel


## Zeigt die Box für diesen Spielstand: Berufslevel, Level des gewählten Rezepts (`NO_RECIPE` =
## keins) und Mitleids-Zähler des Berufs. `effect_pool` sind die Kunstwerk-Effekte der Station (leer
## = die des Juweliers). `frame_types` zeigt darunter die Rahmen-Typen (null = keine).
func show_info(
	game_content: GameContent,
	skill_level: int,
	recipe_level: int,
	pity_counter: int,
	effect_pool: ArtworkEffectPool = null,
	frame_types: FrameTypeConfig = null
) -> void:
	var config := game_content.quality_config
	_effect_list.columns = config.info_effect_columns
	_title_label.text = config.info_title
	_tiers_heading.text = config.info_tiers_heading.to_upper()
	_effects_heading.text = config.info_effects_heading.to_upper()
	_show_tiers(config, skill_level, recipe_level)
	_level_hint_label.text = config.info_level_hint.format({"levels": str(config.levels_to_max)})
	_pity_label.visible = config.pity_enabled
	var crafts_until_pity := QualityRoll.get_crafts_until_pity(config, pity_counter)
	var pity_format := CountText.pick(
		crafts_until_pity, config.info_pity_one_format, config.info_pity_format
	)
	_pity_label.text = (
		pity_format
		. format(
			{
				"quality": config.get_tier_def(ItemQuality.Tier.MASTERWORK).display_name,
				"count": str(crafts_until_pity),
			}
		)
	)
	_effects_hint_label.text = config.info_effects_hint
	if is_compact:
		_effects_hint_label.text += " " + config.info_tooltip_hint
	_show_effects(effect_pool if effect_pool != null else game_content.artwork_effect_pool, config)
	_show_frame_types(frame_types, config)


## Die Zeilen der Tabelle von Normal bis Kunstwerk: Name, Bonus und (mit gewähltem Rezept) Chance.
func get_tier_rows() -> Array[Array]:
	return _tier_rows


## Die Hinweise von oben nach unten, nur die sichtbaren: Level-Hinweis, Mitleid, Effekt-Hinweis.
func get_hint_texts() -> Array[String]:
	var hints: Array[String] = [_level_hint_label.text]
	if _pity_label.visible:
		hints.append(_pity_label.text)
	hints.append(_effects_hint_label.text)
	return hints


## Die Effekte in der Reihenfolge des Pools: Name und Erklärung.
func get_effect_entries() -> Array[Array]:
	return _effect_entries


## Die Rahmen-Typen: Name mit Chance und Wirkung (leer ohne Rahmen-Typen).
func get_frame_type_entries() -> Array[Array]:
	return _frame_type_entries


## Die Regeln unter den Rahmen-Typen (leer ohne Rahmen-Typen).
func get_frame_rules_text() -> String:
	return _frames_hint_label.text if _frames_hint_label.visible else ""


func _show_frame_types(frame_types: FrameTypeConfig, config: QualityConfig) -> void:
	_clear_children(_frame_type_list)
	_frame_type_entries.clear()
	var has_types := frame_types != null and not is_compact
	_frames_heading.visible = has_types
	_frame_type_list.visible = has_types
	_frames_hint_label.visible = has_types
	if not has_types:
		return
	_frames_heading.text = frame_types.info_types_heading.to_upper()
	var hint_lines: Array[String] = [frame_types.info_types_hint]
	hint_lines.append_array(FrameTypeTexts.build_rules(frame_types).slice(2))
	_frames_hint_label.text = " ".join(hint_lines)
	_frame_type_list.columns = config.info_effect_columns
	_frame_type_entries = FrameTypeTexts.build_type_entries(frame_types)
	for index in _frame_type_entries.size():
		var entry := _frame_type_entries[index]
		var type_cell := VBoxContainer.new()
		type_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_label := Label.new()
		name_label.text = entry[0]
		name_label.theme_type_variation = &"AccentLabel"
		name_label.add_theme_color_override(&"font_color", frame_types.types[index].accent_color)
		type_cell.add_child(name_label)
		var bonus_label := Label.new()
		bonus_label.text = entry[1]
		bonus_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		type_cell.add_child(bonus_label)
		_frame_type_list.add_child(type_cell)


func _show_tiers(config: QualityConfig, skill_level: int, recipe_level: int) -> void:
	_clear_children(_tier_grid)
	_tier_rows.clear()
	var has_recipe := recipe_level != NO_RECIPE
	_tier_grid.columns = 3 if has_recipe else 2
	var chances: Dictionary[ItemQuality.Tier, float] = {}
	if has_recipe:
		chances = QualityRoll.get_chances(config, skill_level, recipe_level)
	var remaining_chance := 1.0
	for chance: float in chances.values():
		remaining_chance -= chance
	chances[ItemQuality.Tier.NORMAL] = remaining_chance

	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		var tier_def := config.get_tier_def(tier)
		var bonus_percent := UpgradeStrengthTexts.format_number(tier_def.stat_bonus * 100.0)
		var row: Array = [
			tier_def.display_name, config.info_bonus_format.format({"percent": bonus_percent})
		]
		if has_recipe:
			row.append(QualityRecipeLine.format_chance(chances[tier]))
		_tier_rows.append(row)
		for cell_index in row.size():
			var cell_label := Label.new()
			cell_label.text = row[cell_index]
			if cell_index == 0:
				cell_label.add_theme_color_override(&"font_color", tier_def.color)
			_tier_grid.add_child(cell_label)


func _show_effects(pool: ArtworkEffectPool, config: QualityConfig) -> void:
	_clear_children(_effect_list)
	_effect_entries.clear()
	for entry in pool.entries:
		var effect := entry.effect
		var name_text := (
			config
			. info_effect_chance_format
			. format(
				{
					"name": effect.display_name,
					"chance": QualityRecipeLine.format_chance(pool.get_chance(effect.id)),
				}
			)
		)
		_effect_entries.append([name_text, effect.describe()])
		var effect_cell := VBoxContainer.new()
		effect_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_label := Label.new()
		name_label.text = name_text
		name_label.theme_type_variation = &"AccentLabel"
		effect_cell.add_child(name_label)
		var description_label := Label.new()
		description_label.text = effect.describe()
		description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description_label.visible = not is_compact
		effect_cell.add_child(description_label)
		_effect_list.add_child(effect_cell)


func _clear_children(container: Node) -> void:
	for old_child in container.get_children():
		container.remove_child(old_child)
		old_child.queue_free()
